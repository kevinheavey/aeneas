(** Recover the relations between the lifetimes of a closure's signature.

    Consider:
    {[
      fn first<'a>(x: Option<&'a [u32]>) -> Option<&'a u32> {
        x.and_then(|s| s.first())
      }
    ]}
    When it checks the closure, rustc relates the lifetime of [s] to the one of
    the result, then erases both. Charon gives every erased lifetime of the
    signature of a closure a parameter of its own:
    {[
      fn call_once<'0, '1, '2>(closure<'0, '1, '2>, (&'1 [u32],)) -> Option<&'2 u32>
    ]}
    This signature lacks the predicate ['1 : '2], without which the body doesn't
    borrow-check: the symbolic execution can't end the loans of region ['1],
    because it is not allowed to end region ['2].

    We infer the predicates from the bodies, by following how the values flow
    from the inputs to the output. This is a coarse version of the type check of
    the Rust borrow checker: it ignores the order of the statements and treats
    all the ADTs as covariant. It doesn't have to be exact, because the symbolic
    execution checks the body against the signature we compute here: a missing
    predicate leads to an error, and an unnecessary one only restricts the
    callers.

    See https://github.com/AeneasVerif/charon/issues/1040. *)

open Types
open TypesUtils
open Expressions
open LlbcAst
open Charon.GAstUtils
module Subst = Charon.Substitute

(** The local logger *)
let log = Logging.pre_passes_log

(** The relations known for the closures, as pairs of positions in the region
    parameters of the closure type: the first region outlives the second one. *)
type closure_relations = (int * int) list TypeDeclId.TreeMap.t

let is_closure (crate : crate) (id : TypeDeclId.id) : bool =
  match TypeDecls.find_opt id crate.type_decls with
  | Some { src = ClosureType _; _ } -> true
  | _ -> false

(** If the function is a method of a closure: the type of the closure *)
let closure_receiver (crate : crate) (f : fun_decl) : type_decl_ref option =
  match f.signature.inputs with
  | (TAdt tref | TRef (_, TAdt tref, _)) :: _ when is_closure crate tref.id ->
      Some tref
  | _ -> None

let ty_regions (ty : ty) : RegionSet.t =
  let regions = ref RegionSet.empty in
  let visitor =
    object
      inherit [_] iter_ty
      method! visit_region _ r = regions := RegionSet.add r !regions
    end
  in
  visitor#visit_ty () ty;
  !regions

(** Give an identifier to the regions which are already erased in a body, so
    that we can follow them too. *)
let identify_erased_regions (body : expr_body) : expr_body =
  let next = ref 0 in
  let find_max =
    object
      inherit [_] iter_statement
      method! visit_RBody _ rid = next := max !next (RegionId.to_int rid + 1)
    end
  in
  List.iter
    (fun (l : local) -> find_max#visit_ty () l.local_ty)
    body.locals.locals;
  find_max#visit_block () body.body;
  let identify =
    object
      inherit [_] map_statement

      method! visit_RErased _ =
        let rid = RegionId.of_int !next in
        incr next;
        RBody rid
    end
  in
  let locals =
    List.map
      (fun (l : local) -> { l with local_ty = identify#visit_ty () l.local_ty })
      body.locals.locals
  in
  {
    body with
    locals = { body.locals with locals };
    body = identify#visit_block () body.body;
  }

(** Compute the pairs [(long, short)] of regions of the signature such that a
    borrow of region [long] may flow to a borrow of region [short] in the
    output, or in a place which the function can write to. *)
let infer_outlives (crate : crate) (known : closure_relations) (f : fun_decl)
    (body : expr_body) : (region * region) list =
  let body = identify_erased_regions body in
  let edges = ref RegionMap.empty in
  let successors r =
    Option.value (RegionMap.find_opt r !edges) ~default:RegionSet.empty
  in
  let add_edge ~(long : region) ~(short : region) =
    match (long, short) with
    | (RVar (Free _) | RBody _), (RVar (Free _) | RBody _) when long <> short ->
        edges :=
          RegionMap.add long (RegionSet.add short (successors long)) !edges
    | _ -> ()
  in

  (* A value of type [src] flows to a place of type [dst]. Below a mutable
     borrow ([inv]) the values also flow in the other direction. *)
  let rec flow ~(inv : bool) (src : ty) (dst : ty) =
    let flow_region long short =
      add_edge ~long ~short;
      if inv then add_edge ~long:short ~short:long
    in
    match (src, dst) with
    | TRef (r0, ty0, kind), TRef (r1, ty1, _) ->
        flow_region r0 r1;
        flow ~inv:(inv || kind = RMut) ty0 ty1
    | TAdt a0, TAdt a1 when a0.id = a1.id && a0.builtin = a1.builtin ->
        let g0, g1 = (a0.generics, a1.generics) in
        if List.compare_lengths g0.regions g1.regions = 0 then
          List.iter2 flow_region g0.regions g1.regions;
        if List.compare_lengths g0.types g1.types = 0 then
          List.iter2 (flow ~inv) g0.types g1.types
    | ( (TArray (ty0, _, _) | TSlice (ty0, _)),
        (TArray (ty1, _, _) | TSlice (ty1, _)) ) -> flow ~inv ty0 ty1
    | _ -> ()
  in
  let flow = flow ~inv:false in

  let add_outlives (subst : Subst.subst) (generics : generic_params) =
    List.iter
      (fun (p : outlives_pred region_binder) ->
        match p.binder_value with
        | RLlo ty, short ->
            RegionSet.iter (fun long -> add_edge ~long ~short) (ty_regions ty)
        | long, short -> add_edge ~long ~short)
      (Subst.predicates_substitute subst generics).outlives
  in

  (* Add the relations which make the type well-formed. [outer] is the set of
     regions of the borrows around the type. *)
  let rec well_formed (outer : region list) (ty : ty) =
    let under_outer long =
      List.iter (fun short -> add_edge ~long ~short) outer
    in
    match ty with
    | TRef (r, ty, _) ->
        under_outer r;
        well_formed (r :: outer) ty
    | TAdt { id; generics; builtin } ->
        (match (builtin, TypeDecls.find_opt id crate.type_decls) with
        | None, Some decl ->
            add_outlives
              (Subst.make_subst_from_generics decl.generics generics Self)
              decl.generics
        | _ -> ());
        (match TypeDeclId.TreeMap.find_opt id known with
        | Some pairs ->
            let region = List.nth generics.regions in
            List.iter
              (fun (i, j) -> add_edge ~long:(region i) ~short:(region j))
              pairs
        | None -> ());
        List.iter under_outer generics.regions;
        List.iter (well_formed outer) generics.types
    | TArray (ty, _, _) | TSlice (ty, _) -> well_formed outer ty
    | _ -> ()
  in
  let well_formed = well_formed [] in

  (* The types in the places have lost their regions: recompute them from the
     types of the locals. *)
  let field_tys (tref : type_decl_ref) (variant_id : VariantId.id option) =
    match tref.builtin with
    | Some TTuple -> tref.generics.types
    | Some _ -> []
    | None -> (
        match TypeDecls.find_opt tref.id crate.type_decls with
        | Some ({ kind = Struct _ | Enum _; _ } as decl) ->
            Subst.type_decl_get_instantiated_field_types decl variant_id
              tref.generics
        | _ -> [])
  in
  let rec place_ty (p : place) : ty =
    match p.kind with
    | PlaceLocal id -> (LocalId.nth body.locals.locals id).local_ty
    | PlaceGlobal _ -> p.ty
    | PlaceProjection (sub, elem) -> (
        match (elem, place_ty sub) with
        | Deref, (TRef (_, ty, _) | TRawPtr (ty, _)) -> ty
        | ( Deref,
            TAdt { builtin = Some TBox; generics = { types = ty :: _; _ }; _ } )
          -> ty
        | Field (variant_id, field_id), TAdt tref ->
            let tys = field_tys tref variant_id in
            Option.value (FieldId.nth_opt tys field_id) ~default:p.ty
        | ProjIndex _, (TArray (ty, _, _) | TSlice (ty, _)) -> ty
        | Subslice _, ((TArray _ | TSlice _) as ty) -> ty
        | _ -> p.ty)
  in
  let operand_ty (op : operand) : ty =
    match op with
    | Copy (p, _) | Move p | Read p -> place_ty p
    | Constant c -> c.ty
  in

  (* A borrow of region [short] is created from [p]: it must be outlived by the
     borrows we go through, down to the first shared one (its referent can be
     used as long as this borrow lives, whatever leads to it). *)
  let rec reborrow (p : place) (short : region) =
    match p.kind with
    | PlaceLocal _ | PlaceGlobal _ -> ()
    | PlaceProjection (sub, elem) -> (
        match (elem, place_ty sub) with
        | Deref, TRef (long, _, RShared) -> add_edge ~long ~short
        | Deref, TRef (long, _, RMut) ->
            add_edge ~long ~short;
            reborrow sub short
        | _ -> reborrow sub short)
  in

  let flow_call (call : call) (dest : place) =
    match call.func with
    | FnOpDynamic _ -> ()
    | FnOpRegular func -> (
        let callee =
          match func.kind with
          | Fun id ->
              Option.map
                (fun def -> (bound_fun_sig_of_decl def, func.generics, Self))
                (FunDecls.find_opt id crate.fun_decls)
          | TraitMethod (tr, id) ->
              Option.map
                (fun sg ->
                  ( sg,
                    concat_generic_args tr.trait_decl_ref.generics func.generics,
                    tr.kind ))
                (Subst.lookup_flat_method_sig crate tr.trait_decl_ref.id id)
        in
        match callee with
        | None -> ()
        | Some (sg, generics, tr_self) ->
            let params = sg.item_binder_params in
            let subst =
              Subst.make_subst_from_generics params generics tr_self
            in
            let { inputs; output; _ } : fun_sig = sg.item_binder_value in
            let inputs = List.map (Subst.ty_substitute subst) inputs in
            let output = Subst.ty_substitute subst output in
            add_outlives subst params;
            (* The type arguments may mention closures which don't appear in the
               inputs, for instance if they are inside an adapter *)
            List.iter well_formed (output :: (inputs @ generics.types));
            if List.compare_lengths call.args inputs = 0 then
              List.iter2
                (fun arg ty -> flow (operand_ty arg) ty)
                call.args inputs;
            flow output (place_ty dest))
  in

  let flow_assign (dest : place) (rv : rvalue) =
    let dest_ty = place_ty dest in
    match (rv, dest_ty) with
    | (Use (op, _) | UnaryOp (Cast _, op)), _ -> flow (operand_ty op) dest_ty
    | RvRef (p, _, _), TRef (r, ty, kind) ->
        reborrow p r;
        (* Also relates the regions below the borrow *)
        flow (TRef (r, place_ty p, kind)) (TRef (r, ty, kind))
    | Aggregate (AggregatedAdt (_, variant_id, None), ops), TAdt tref ->
        let tys = field_tys tref variant_id in
        if List.compare_lengths ops tys = 0 then
          List.iter2 (fun op ty -> flow (operand_ty op) ty) ops tys
    | Aggregate (AggregatedArray _, ops), TArray (ty, _, _) ->
        List.iter (fun op -> flow (operand_ty op) ty) ops
    | Repeat (op, _, _, _), TArray (ty, _, _) -> flow (operand_ty op) ty
    | _ -> ()
  in

  let visitor =
    object
      inherit [_] iter_statement as super
      method! visit_Assign _ dest rv = flow_assign dest rv

      method! visit_Call env call dest on_unwind =
        flow_call call dest;
        super#visit_Call env call dest on_unwind
    end
  in

  (* The signature *)
  let params = f.generics in
  let { inputs; output; _ } : fun_sig = f.signature in
  add_outlives Subst.empty_subst params;
  List.iter well_formed (output :: inputs);
  let input_vars = fun_body_get_input_vars body in
  List.iter2 (fun ty (l : local) -> flow ty l.local_ty) inputs input_vars;
  flow (List.hd body.locals.locals).local_ty output;

  (* The body *)
  List.iter (fun (l : local) -> well_formed l.local_ty) body.locals.locals;
  visitor#visit_block () body.body;

  (* Follow the edges from the regions of the inputs *)
  let reachable (r : region) : RegionSet.t =
    let rec visit seen = function
      | [] -> seen
      | r :: todo ->
          let next = RegionSet.diff (successors r) seen in
          visit (RegionSet.union seen next) (RegionSet.elements next @ todo)
    in
    visit RegionSet.empty [ r ]
  in
  let regions tys =
    List.fold_left
      (fun s ty -> RegionSet.union s (ty_regions ty))
      RegionSet.empty tys
  in
  (* The borrows which the caller can see at the end *)
  let written = ref RegionSet.empty in
  let find_written =
    object (self)
      inherit [_] iter_ty as super

      method! visit_TRef env r ty kind =
        if kind = RMut then written := RegionSet.union !written (ty_regions ty);
        super#visit_TRef env r ty kind

      method! visit_TAdt env tref =
        (* Look at the captured values *)
        (match TypeDecls.find_opt tref.id crate.type_decls with
        | Some { src = ClosureType _; _ } ->
            List.iter (self#visit_ty env) (field_tys tref None)
        | _ -> ());
        super#visit_TAdt env tref
    end
  in
  List.iter (find_written#visit_ty ()) inputs;
  let output_regions = RegionSet.union !written (ty_regions output) in
  let pairs =
    List.concat_map
      (fun long ->
        RegionSet.inter output_regions (reachable long)
        |> RegionSet.remove long |> RegionSet.elements
        |> List.map (fun short -> (long, short)))
      (RegionSet.elements (regions inputs))
  in
  (* If a mutable borrow flows to a mutable borrow, give them the same region:
     a single backward function then takes the final value of the output and
     returns the final value of the input. *)
  let mut_regions tys =
    let regions = ref RegionSet.empty in
    let add r = regions := RegionSet.add r !regions in
    let rec visit ty =
      match ty with
      | TRef (r, ty, RMut) ->
          add r;
          visit ty
      | TAdt { id; generics; _ } ->
          (match TypeDecls.find_opt id crate.type_decls with
          | Some decl
            when List.compare_lengths decl.generics.regions generics.regions = 0
            ->
              List.iter2
                (fun (p : region_param) r ->
                  if p.mutability <> LtShared then add r)
                decl.generics.regions generics.regions
          | _ -> ());
          List.iter visit generics.types
      | TArray (ty, _, _) | TSlice (ty, _) -> visit ty
      | _ -> ()
    in
    List.iter visit tys;
    !regions
  in
  let mut_inputs, mut_output = (mut_regions inputs, mut_regions [ output ]) in
  let equal =
    List.filter_map
      (fun (long, short) ->
        if RegionSet.mem long mut_inputs && RegionSet.mem short mut_output then
          Some (short, long)
        else None)
      pairs
  in
  pairs @ List.filter (fun p -> not (List.mem p pairs)) equal

(** Add the missing predicates to the methods of all the closures *)
let relate_closure_regions (crate : crate) : crate =
  let known = ref TypeDeclId.TreeMap.empty in
  let changed = ref false in
  let update (crate : crate) (f : fun_decl) : fun_decl =
    match (closure_receiver crate f, f.body) with
    | Some tref, StructuredBody body ->
        let declared =
          List.map
            (fun (p : outlives_pred region_binder) -> p.binder_value)
            f.generics.outlives
        in
        let inferred =
          infer_outlives crate !known f body
          |> List.filter (fun p -> not (List.mem p declared))
        in
        if inferred = [] then f
        else (
          changed := true;
          let outlives =
            f.generics.outlives
            @ List.map
                (fun binder_value ->
                  { binder_regions = []; outlives = []; binder_value })
                inferred
          in
          (* Every lifetime of the signature is also a parameter of the type of
             the closure, apart from the one of the receiver *)
          let position r =
            List.find_index (fun r' -> r = r') tref.generics.regions
          in
          let pairs =
            List.filter_map
              (fun (long, short) ->
                match (position long, position short) with
                | Some i, Some j -> Some (i, j)
                | _ -> None)
              inferred
          in
          known :=
            TypeDeclId.TreeMap.update tref.id
              (fun old -> Some (pairs @ Option.value old ~default:[]))
              !known;
          { f with generics = { f.generics with outlives } })
    | _ -> f
  in
  (* The methods of a closure call each other, and a closure may create others:
     iterate until we have found all the relations. *)
  let rec iterate (crate : crate) : crate =
    changed := false;
    let crate =
      { crate with fun_decls = FunDecls.map (update crate) crate.fun_decls }
    in
    if !changed then iterate crate else crate
  in
  iterate crate

(** Remove the region parameters of closure types which no field uses.

    The type of a closure has parameters for all the regions of the function
    around it:
    {[
      fn f(x: &mut u32) { let mut g = || *x = 1; .. }
      struct closure<'0, '1> { x: &'1 mut u32 }
    ]}
    Here ['0] is the region of the parameter [x] of [f]. A value of this type
    doesn't borrow anything for ['0], but the interpreter would introduce a
    region abstraction for it, which contains nothing and which it can't join
    with the state at the beginning of a loop. We only need this for closures
    with mutable borrows. *)
let remove_unused_closure_regions (holds_mut_ref : type_decl -> bool)
    (crate : crate) : crate =
  (* For every region parameter: do we keep it? *)
  let kept : bool list TypeDeclId.TreeMap.t =
    TypeDecls.fold
      (fun id (d : type_decl) kept ->
        match (d.src, d.kind) with
        | ClosureType _, Struct fields ->
            let used = ref RegionId.Set.empty in
            let visitor =
              object
                inherit [_] iter_ty

                method! visit_RVar _ var =
                  match var with
                  | Free id -> used := RegionId.Set.add id !used
                  | Bound _ -> ()
              end
            in
            List.iter (fun (f : field) -> visitor#visit_ty () f.field_ty) fields;
            let keep =
              List.map
                (fun (r : region_param) -> RegionId.Set.mem r.index !used)
                d.generics.regions
            in
            if List.for_all Fun.id keep || not (holds_mut_ref d) then kept
            else TypeDeclId.TreeMap.add id keep kept
        | _ -> kept)
      crate.type_decls TypeDeclId.TreeMap.empty
  in
  if TypeDeclId.TreeMap.is_empty kept then crate
  else
    let filter keep regions =
      List.combine keep regions |> List.filter fst |> List.map snd
    in
    let visitor =
      object
        inherit [_] Charon.LlbcAstUtils.map_crate as super

        method! visit_type_decl_ref env tref =
          let tref =
            match TypeDeclId.TreeMap.find_opt tref.id kept with
            | Some keep
              when tref.builtin = None
                   && List.compare_lengths keep tref.generics.regions = 0 ->
                let regions = filter keep tref.generics.regions in
                { tref with generics = { tref.generics with regions } }
            | _ -> tref
          in
          super#visit_type_decl_ref env tref

        method! visit_type_decl env d =
          let d =
            match (TypeDeclId.TreeMap.find_opt d.def_id kept, d.kind) with
            | Some keep, Struct fields ->
                let params = filter keep d.generics.regions in
                let ids = List.map (fun (r : region_param) -> r.index) params in
                let new_id id =
                  Option.map RegionId.of_int
                    (List.find_index (fun id' -> id = id') ids)
                in
                let rename =
                  object
                    inherit [_] map_ty

                    method! visit_RVar _ var =
                      match var with
                      | Free id -> (
                          match new_id id with
                          | Some id -> RVar (Free id)
                          | None -> RVar var)
                      | Bound _ -> RVar var
                  end
                in
                let mentions_removed (pred : outlives_pred region_binder) =
                  let r0, r1 = pred.binder_value in
                  let removed = function
                    | RVar (Free id) -> not (List.mem id ids)
                    | _ -> false
                  in
                  removed r0 || removed r1
                in
                let regions =
                  List.mapi
                    (fun i (r : region_param) ->
                      { r with index = RegionId.of_int i })
                    params
                in
                let generics =
                  {
                    d.generics with
                    regions;
                    outlives =
                      List.filter
                        (fun p -> not (mentions_removed p))
                        d.generics.outlives;
                  }
                in
                let generics = rename#visit_generic_params () generics in
                let fields =
                  List.map
                    (fun (f : field) ->
                      { f with field_ty = rename#visit_ty () f.field_ty })
                    fields
                in
                { d with generics; kind = Struct fields }
            | _ -> d
          in
          super#visit_type_decl env d
      end
    in
    {
      crate with
      type_decls = TypeDecls.map (visitor#visit_type_decl ()) crate.type_decls;
      fun_decls = FunDecls.map (visitor#visit_fun_decl ()) crate.fun_decls;
      trait_impls =
        TraitImpls.map (visitor#visit_trait_impl ()) crate.trait_impls;
    }
