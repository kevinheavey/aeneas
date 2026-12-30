(** This files contains passes we apply on the AST *before* calling the
    (concrete/symbolic) interpreter on it *)

open Types
open TypesUtils
open Expressions
open ExpressionsUtils
open LlbcAst
open Utils
open LlbcAstUtils
open Errors

let log = Logging.pre_passes_log

let statement_to_string (crate : crate) =
  let fmt_env = Print.crate_to_fmt_env crate in
  Print.statement_to_string fmt_env "" "  "

let call_to_string (crate : crate) =
  let fmt_env = Print.crate_to_fmt_env crate in
  Print.call_to_string fmt_env "  "

let fun_decl_ref_to_string (crate : crate) =
  let fmt_env = Print.crate_to_fmt_env crate in
  Print.fun_decl_ref_to_string fmt_env

let generic_args_to_string (crate : crate) (generics : generic_args) =
  let fmt_env = Print.crate_to_fmt_env crate in
  let generics, traits = Print.generic_args_to_strings fmt_env generics in
  "<" ^ String.concat ", " (generics @ traits) ^ ">"

let generic_params_to_string (crate : crate) (generics : generic_params) =
  let fmt_env = Print.crate_to_fmt_env crate in
  let generics, traits = Print.generic_params_to_strings fmt_env generics in
  "<" ^ String.concat ", " (generics @ traits) ^ ">"

(** Replace the calls to the methods found in vtables with calls to the trait
    methods of the [dyn] type. Charon gives us:
    {[
      f = vtable_lookup<method_show>(read x.metadata);
      r = f(move x, ...)
    ]}
    and we generate:
    {[
      r = <dyn Show as Show>::show(move x, ...)
    ]}

    Charon already uses calls to trait methods for the opaque vtables, such as
    those of the closure traits. *)
let resolve_vtable_calls (crate : crate) (f : fun_decl) : fun_decl =
  match f.body with
  | StructuredBody body ->
      (* The locals which hold a method *)
      let methods = ref LocalId.Map.empty in
      let lookup_method (dest : place) (rv : rvalue) : unit =
        match (dest.kind, rv) with
        | ( PlaceLocal lid,
            UnaryOp
              ( VTableLookup (_, VTableMethod (method_id, [])),
                ( Copy ({ kind = PlaceProjection (p, PtrMetadata); _ }, _)
                | Read { kind = PlaceProjection (p, PtrMetadata); _ }
                | Move { kind = PlaceProjection (p, PtrMetadata); _ } ) ) )
          when not (LocalId.Map.mem lid !methods) -> (
            let dyn =
              match p.ty with
              | TRef (_, ty, _) | TRawPtr (ty, _) -> Some ty
              | TAdt
                  { builtin = Some TBox; generics = { types = ty :: _; _ }; _ }
                -> Some ty
              | _ -> None
            in
            match dyn with
            | Some (TDynTrait { binder } as dyn_ty) -> (
                (* Only the first clause can have methods *)
                match binder.binder_params.trait_clauses with
                | clause :: _ ->
                    let bound = ref false in
                    let visitor =
                      object
                        inherit [_] iter_ty

                        method! visit_de_bruijn_var _ _ =
                          function
                          | Bound _ -> bound := true
                          | Free _ -> ()
                      end
                    in
                    let { id; generics } : trait_decl_ref =
                      clause.trait.binder_value
                    in
                    let types =
                      match generics.types with
                      | _ :: types -> types
                      | [] -> []
                    in
                    List.iter (visitor#visit_ty ()) types;
                    (* We do not support updating the value inside of the [dyn] *)
                    let is_shared =
                      match TraitDecls.find_opt id crate.trait_decls with
                      | None -> false
                      | Some decl -> (
                          match
                            TraitMethodId.Map.find_opt method_id decl.methods
                          with
                          | None -> false
                          | Some m -> (
                              match m.binder_value.signature.inputs with
                              | TRef (_, _, RShared) :: _ -> true
                              | _ -> false))
                    in
                    if generics.trait_refs = [] && (not !bound) && is_shared
                    then
                      let trait_decl_ref : trait_decl_ref =
                        {
                          id;
                          generics = { generics with types = dyn_ty :: types };
                        }
                      in
                      let trait_ref : trait_ref =
                        { kind = Dyn; trait_decl_ref }
                      in
                      methods :=
                        LocalId.Map.add lid (trait_ref, method_id) !methods
                | [] -> ())
            | _ -> ())
        | _ -> ()
      in
      let collect =
        object
          inherit [_] iter_statement
          method! visit_Assign _ dest rv = lookup_method dest rv
        end
      in
      collect#visit_block () body.body;
      if LocalId.Map.is_empty !methods then f
      else
        let visitor =
          object
            inherit [_] map_statement as super

            method! visit_Assign env dest rv =
              match (dest.kind, rv) with
              | PlaceLocal lid, UnaryOp (VTableLookup _, _)
                when LocalId.Map.mem lid !methods -> Nop
              | _ -> super#visit_Assign env dest rv

            method! visit_call _ call =
              match call.func with
              | FnOpDynamic
                  ( ( Move { kind = PlaceLocal lid; _ }
                    | Read { kind = PlaceLocal lid; _ }
                    | Copy ({ kind = PlaceLocal lid; _ }, _) ),
                    regions )
                when LocalId.Map.mem lid !methods ->
                  let trait_ref, method_id = LocalId.Map.find lid !methods in
                  let generics =
                    { empty_generic_args with regions = regions.regions }
                  in
                  {
                    call with
                    func =
                      FnOpRegular
                        { kind = TraitMethod (trait_ref, method_id); generics };
                  }
              | _ -> call
          end
        in
        {
          f with
          body =
            StructuredBody { body with body = visitor#visit_block () body.body };
        }
  | _ -> f

(** Erase the useless body regions.

    We erase the body regions which appear in:
    - locals
    - places

    We only keep those used in function calls. *)
let erase_body_regions (crate : crate) (f : fun_decl) : fun_decl =
  let f0 = f in

  let erase_visitor =
    object
      inherit [_] map_statement

      method! visit_fn_operand _ x =
        (* Do not erase the use of body regions inside function operands *)
        x

      method! visit_RBody _ _ = RErased
      method! visit_RVar _ _ = RErased
    end
  in

  (* Map  *)
  let body =
    match f.body with
    | StructuredBody body ->
        let body =
          {
            body with
            locals =
              {
                body.locals with
                locals =
                  List.map Contexts.local_erase_regions body.locals.locals;
              };
          }
        in
        StructuredBody
          { body with body = erase_visitor#visit_block 0 body.body }
    | other -> other
  in

  let f : fun_decl = { f with body } in
  [%ldebug
    let env = Print.crate_to_fmt_env crate in
    "Before/after [erase_body_regions]:\n"
    ^ Print.fun_decl_to_string env "" "  " f0
    ^ "\n\n"
    ^ Print.fun_decl_to_string env "" "  " f];
  f

(** Replace the occurrences of [core::intrinsics::unreachable] with
    [UndefinedBehavior]. This helps with the analyzes and the symbolic
    evaluation (in particular, we stop the evaluation when encountering an
    [UndefinedBehavior] - this can help us avoid merging control-flow after a
    match for instance *)
let remove_unreachable (crate : crate) (f : fun_decl) : fun_decl =
  let impl_pat = NameMatcher.parse_pattern "core::intrinsics::unreachable" in
  let match_name = ExtractName.match_name crate in

  let is_unreachable (st : statement) : bool =
    match st.kind with
    | Call (call, _, _) -> (
        match call.func with
        | FnOpRegular { kind; _ } -> (
            match kind with
            | Fun fid -> (
                (* The declaration is missing if the user excluded it *)
                match FunDecls.find_opt fid crate.fun_decls with
                | Some fun_decl -> match_name impl_pat fun_decl.item_meta.name
                | None -> false)
            | _ -> false)
        | FnOpDynamic _ -> false)
    | _ -> false
  in
  let rec update (stl : statement list) : statement list =
    match stl with
    | [] -> []
    | st :: stl ->
        if is_unreachable st then [ { st with kind = UndefinedBehavior } ]
        else st :: update stl
  in
  let visitor =
    object
      inherit [_] map_statement_base as super

      method! visit_block env b =
        let b = { b with statements = update b.statements } in
        super#visit_block env b
    end
  in
  match f.body with
  | StructuredBody body ->
      let body = { body with body = visitor#visit_block () body.body } in
      { f with body = StructuredBody body }
  | _ -> f

(** The Rust compiler generates a unique implementation of [Default] for arrays
    for every choice of length. For instance, if we write:
    {[
      let a: [u8; 32] = default ();
      let b: [u8; 64] = default ();
      ...
    ]}
    then rustc will introduce two different implementations of [Default]: an
    implementation for [u8; 32] and a different one for [u8; 64].

    For the purpose of the translation, we prefer using a single implementation
    which is generic in the length of the array. This pass thus replaces all the
    implementations of [Default<[T; N]>] with a single implementation.

    Concretely, we spot all the instances of [Default<[T; N]>] where [N] is a
    concrete array. We update the first such implementation so that it becomes
    generic in the length of the array, and replace all the other ones with this
    implementation. We also remove the useless implementations. *)
let update_array_default (crate : crate) : crate =
  let pctx = Print.crate_to_fmt_env crate in
  let impl_pat = NameMatcher.parse_pattern "core::default::Default" in
  let match_name = ExtractName.match_name crate in

  (* Helper: check whether a trait impl matches the [Default<[T; N]>] pattern,
     and if so return its array length [N]. We ignore the case where the length
     is equal to 0, because in this case rustc uses a different impl which
     doesn't require that the type of the elements also has a default
     implementation. *)
  let matches_default_array (impl : trait_impl) : constant_expr option =
    let is_default =
      (* The trait may have been excluded *)
      match TraitDecls.find_opt impl.impl_trait.id crate.trait_decls with
      | None -> false
      | Some decl -> match_name impl_pat decl.item_meta.name
    in
    if not is_default then None
    else
      match impl.impl_trait.generics with
      | {
       regions = [];
       types =
         [
           TArray
             ( TVar (Free _),
               ({ kind = CInteger (UnsignedInteger (Usize, nv)); _ } as n),
               _ );
         ];
       const_generics = [];
       trait_refs = _;
      }
        when Z.to_int nv != 0 -> Some n
      | _ -> None
  in

  (* First pass: collect all the trait impls matching [Default<[T; N]>] and
     their default methods, together with the array length [N]. *)
  let impls = ref TraitImplId.TreeMap.empty in
  let methods = ref FunDeclId.TreeMap.empty in
  TraitImpls.iter
    (fun _ (impl : trait_impl) ->
      match matches_default_array impl with
      | None -> ()
      | Some n ->
          [%ldebug
            "found a matching impl.\n - decl_generics: "
            ^ Print.generic_args_to_string pctx impl.impl_trait.generics];
          impls := TraitImplId.TreeMap.add impl.def_id n !impls;
          [%sanity_check_opt_span] None
            (TraitMethodId.Map.cardinal impl.methods = 1);
          let meth = List.hd (TraitMethodId.Map.values impl.methods) in
          [%sanity_check_opt_span] None
            (meth.binder_params = empty_generic_params);
          let method_id = meth.binder_value.id in
          methods := FunDeclId.TreeMap.add method_id n !methods)
    crate.trait_impls;
  let impls = !impls in
  let methods = !methods in

  (* If we didn't find any matching impl, there is nothing to do. *)
  if TraitImplId.TreeMap.is_empty impls then crate
  else
    (* Pick the impl into which we will merge all the others.  Prefer the smallest id
       among the impls whose def_id appears in the declarations to extract, so that the
       merged impl is actually emitted. If none of the matching impls is in the
       declarations, fall back to the smallest id: the merging is still useful so that
       builtin name mappings (which match the generic pattern [@T; @N]) can resolve
       references at use sites. *)
    let decl_ids = ref TraitImplId.TreeSet.empty in
    let collect_visitor =
      object
        inherit [_] iter_crate

        method! visit_trait_impl_id _ id =
          TraitImplId.TreeSet.add_in_place id decl_ids
      end
    in
    List.iter
      (collect_visitor#visit_declaration_group ())
      (Option.get crate.declarations);
    let impls_in_decls =
      TraitImplId.TreeMap.filter
        (fun id _ -> TraitImplId.TreeSet.mem id !decl_ids)
        impls
    in
    let merged_impl_id, _ =
      if TraitImplId.TreeMap.is_empty impls_in_decls then
        TraitImplId.TreeMap.min_binding impls
      else TraitImplId.TreeMap.min_binding impls_in_decls
    in
    let merged_impl =
      [%silent_unwrap_opt_span] None
        (TraitImpls.find_opt merged_impl_id crate.trait_impls)
    in
    let merged_method =
      let meth = List.hd (TraitMethodId.Map.values merged_impl.methods) in
      meth.binder_value.id
    in

    (* Update the chosen merged_impl in place: make it generic in the
       array length. *)
    let merged_impl =
      let cg_id = ConstGenericVarId.zero in
      let cg : Types.constant_expr =
        { kind = CVar (Free cg_id); ty = TypesUtils.mk_usize_ty }
      in
      let elem_ty =
        match merged_impl.impl_trait.generics.types with
        | [ TArray ((TVar (Free _) as elem_ty), _, _) ] -> elem_ty
        | _ -> [%internal_error] merged_impl.item_meta.span
      in
      let generics =
        {
          merged_impl.impl_trait.generics with
          types = [ TArray (elem_ty, cg, None) ];
        }
      in
      let impl_trait = { merged_impl.impl_trait with generics } in
      let params =
        {
          merged_impl.generics with
          const_generics =
            [ { index = cg_id; name = "N"; ty = TypesUtils.mk_usize_ty } ];
        }
      in
      { merged_impl with impl_trait; generics = params }
    in

    (* The names of the impl and of its method contain a copy of the
       implemented trait: update it as well. *)
    let update_name (name : name) : name =
      List.map
        (fun (e : path_elem) ->
          match e with
          | PeImpl (ImplElemTrait (id, _, is_negative))
            when id = merged_impl.def_id ->
              let header =
                {
                  binder_params = merged_impl.generics;
                  binder_value = merged_impl.impl_trait;
                }
              in
              PeImpl (ImplElemTrait (id, header, is_negative))
          | _ -> e)
        name
    in
    let update_item_meta (meta : item_meta) : item_meta =
      { meta with name = update_name meta.name }
    in
    let merged_impl =
      { merged_impl with item_meta = update_item_meta merged_impl.item_meta }
    in

    (* Replace [merged_impl] in [crate.trait_impls] and filter out the
       other matching impls. *)
    let crate =
      {
        crate with
        trait_impls =
          TraitImpls.filter_map
            (fun id impl ->
              if id = merged_impl.def_id then Some merged_impl
              else if TraitImplId.TreeMap.mem id impls then None
              else Some impl)
            crate.trait_impls;
      }
    in

    (* Filter the functions *)
    let visit_fun id (fdecl : fun_decl) =
      match FunDeclId.TreeMap.find_opt id methods with
      | None -> Some fdecl
      | Some _ ->
          if id = merged_method then (
            (* Update the method *)
            let cg_id = ConstGenericVarId.zero in
            let cg : Types.constant_expr =
              { kind = CVar (Free cg_id); ty = TypesUtils.mk_usize_ty }
            in
            let sg = fdecl.signature in
            [%sanity_check_opt_span] None (sg.inputs = []);
            match sg.output with
            | TArray ((TVar (Free _) as elem_ty), _, _) ->
                let generics =
                  {
                    fdecl.generics with
                    const_generics =
                      [
                        {
                          index = cg_id;
                          name = "N";
                          ty = TypesUtils.mk_usize_ty;
                        };
                      ];
                  }
                in
                let sg = { sg with output = TArray (elem_ty, cg, None) } in
                let fdecl =
                  {
                    fdecl with
                    signature = sg;
                    generics;
                    item_meta = update_item_meta fdecl.item_meta;
                  }
                in
                Some fdecl
            | _ -> [%internal_error] fdecl.item_meta.span)
          else (* Filter *)
            None
    in
    let filter_ids_visitor =
      object
        inherit [_] filter_decl_id

        method! visit_trait_impl_id _ id =
          match TraitImplId.TreeMap.find_opt id impls with
          | None -> Some id
          | Some _ -> if id = merged_impl.def_id then Some id else None

        method! visit_fun_decl_id _ id =
          match FunDeclId.TreeMap.find_opt id methods with
          | None -> Some id
          | Some _ -> if id = merged_method then Some id else None
      end
    in
    let crate =
      {
        crate with
        fun_decls = FunDecls.filter_map visit_fun crate.fun_decls;
        declarations =
          Some
            (filter_ids_visitor#visit_declaration_groups ()
               (Option.get crate.declarations));
      }
    in

    (* Update all the definitions in the crate *)
    let visitor =
      object
        inherit [_] map_crate_with_span as super

        method! visit_TraitImpl env impl_ref =
          match TraitImplId.TreeMap.find_opt impl_ref.id impls with
          | None -> super#visit_TraitImpl env impl_ref
          | Some n ->
              super#visit_TraitImpl env
                {
                  id = merged_impl.def_id;
                  generics = { impl_ref.generics with const_generics = [ n ] };
                }

        method! visit_fn_ptr env fn_ptr =
          match fn_ptr.kind with
          | Fun fid -> begin
              match FunDeclId.TreeMap.find_opt fid methods with
              | None -> super#visit_fn_ptr env fn_ptr
              | Some n ->
                  let fn_ptr =
                    {
                      kind = Fun merged_method;
                      generics = { fn_ptr.generics with const_generics = [ n ] };
                    }
                  in
                  super#visit_fn_ptr env fn_ptr
            end
          | _ -> super#visit_fn_ptr env fn_ptr
      end
    in
    visitor#visit_crate None crate

(* A run of inclusive ranges is a chain of
   [if lo <= x { if x <= hi { ... break } }]. Both failures reach the
   next range. Plugging the full tail into each empty arm doubles the
   continuation at every range. On a size-limit retry, materialize the
   short-circuit test in a fresh bool, so there is only one fallthrough.
   Keep the second comparison and the move of its result inside the
   original guard. *)
let factor_range_guards (body : expr_body) =
  let locals = body.locals in
  let extra = ref [] in
  let _, fresh =
    LocalId.mk_stateful_generator_starting_at_id
      (LocalId.of_int (List.length locals.locals))
  in
  let ordered_if data =
    match Charon.GAstUtils.switch_as_if data with
    | Some (yes, no) -> BranchId.to_int yes = 0 && BranchId.to_int no = 1
    | None -> false
  in
  let transform (outer : statement) =
    match outer.kind with
    | Switch
        ( first,
          [
            ({
               statements =
                 [
                   ({ kind = Assign (_, BinaryOp _); _ } as cmp);
                   ({
                      kind =
                        Switch
                          ( ({ scrutinee = SwitchValue op; _ } as second),
                            ([ _; { statements = []; _ } ] as blocks) );
                      _;
                    } as inner);
                 ];
               _;
             } as yes);
            ({ statements = []; _ } as no);
          ] )
      when ordered_if first && ordered_if second ->
        let ty = TScalar TBool in
        let index = fresh () in
        extra :=
          {
            index;
            local_ty = ty;
            name = None;
            span = inner.span;
            is_mutable = true;
            borrowck_constraints = [];
            drop_flag_for = None;
          }
          :: !extra;
        let temp = { kind = PlaceLocal index; ty } in
        let save op = { inner with kind = Assign (temp, Use (op, NoRetag)) } in
        let yes = { yes with statements = [ cmp; save op ] } in
        let no =
          {
            no with
            statements = [ save (Constant { kind = CBool false; ty }) ];
          }
        in
        let test = { second with scrutinee = SwitchValue (Move temp) } in
        [
          { outer with kind = StorageLive index };
          { outer with kind = Switch (first, [ yes; no ]) };
          { inner with kind = Switch (test, blocks) };
          { inner with kind = StorageDead index };
        ]
    | _ -> [ outer ]
  in
  let rewritten = map_statement transform body.body in
  if !extra = [] then None
  else
    let locals = { locals with locals = locals.locals @ List.rev !extra } in
    Some { body with body = rewritten; locals }

exception Unresolved_label
exception Too_large

(** Return [true] if a [loop] is only used as a label: nothing [continue]s it *)
let is_label (body : block) : bool =
  let visitor =
    object
      inherit [_] iter_statement as super
      method! visit_Loop depth b = super#visit_Loop (depth + 1) b
      method! visit_Continue depth i = if i = depth then raise Found
    end
  in
  try
    visitor#visit_block 0 body;
    true
  with Found -> false

(** Charon's [--no-code-duplication] uses nested [loop]s as labels, even in
    completely acyclic functions. Resolve forward edges from the inside out. A
    switch whose live arms all leave through the same label can join *before*
    that label. Otherwise only append a continuation to arms which actually
    reach it. Never turn an implicit loop backedge or a [continue] into a
    forward jump.

    We do this for the body of a function or of an actual loop. The jumps which
    leave this body end their path. The actual loops in it must have a single
    exit already.

    [Next 0] falls through the current block, [Next d] breaks out of the loop at
    absolute depth d. [Stop] ends this path. *)
type forward =
  | Next of int
  | Stop
  | Fork of statement * switch_data * (block * forward) list

let forward_prepend (ss : statement list) ((b, exit) : block * forward) =
  ({ b with statements = ss @ b.statements }, exit)

let forward_branch st data branches =
  { st with kind = Switch (data, List.map fst branches) }

let forward_join ~(charge : unit -> unit) (st : statement) data
    (branches : (block * forward) list) =
  charge ();
  let merge acc (_b, exit) =
    match (acc, exit) with
    | Some (Next i), Next j when i = j -> acc
    | Some Stop, Next _ -> Some exit
    | _, Stop -> acc
    | _ -> None
  in
  match List.fold_left merge (Some Stop) branches with
  | Some target -> ([ forward_branch st data branches ], target)
  | None -> ([], Fork (st, data, branches))

let rec plug_forward ~(charge : unit -> unit) label k
    ((b, exit) as flow : block * forward) =
  charge ();
  match exit with
  | Stop -> flow
  | Next l when l = label -> forward_prepend b.statements k
  | Next _ -> flow
  | Fork (st, data, bs) ->
      let ss, exit =
        forward_join ~charge st data
          (List.map (plug_forward ~charge label k) bs)
      in
      ({ b with statements = b.statements @ ss }, exit)

let resolve_labels_flow ~(charge : unit -> unit) (block : block) :
    block * forward =
  let prepend = forward_prepend in
  let join = forward_join ~charge in
  let plug = plug_forward ~charge in
  let rec can_fall_through (_b, exit) =
    match exit with
    | Stop -> false
    | Next l -> l = 0
    | Fork (_, _, bs) -> List.exists can_fall_through bs
  in
  (* Inline a terminating epilogue at non-local early exits, so these
     paths can finish before a join. In particular, a return through
     shared drops must not duplicate the rest of the function. *)
  let epilogue ((b, exit) : block * forward) =
    let simple (st : statement) =
      match st.kind with
      | Return | StorageDead _ | Nop | Drop _ -> true
      | _ -> false
    in
    match exit with
    | Stop -> List.for_all simple b.statements
    | _ -> false
  in
  let rec lower targets depth (b : block) =
    let build statements exit = ({ b with statements }, exit) in
    let rec go (ss : statement list) =
      match ss with
      | [] -> build [] (Next 0)
      | st :: rest -> (
          let resume (cleanup : block) =
            (* The interpreter propagates failure directly and ignores unwind
             bodies. Do not retain references to labels being removed. *)
            { cleanup with statements = [ { st with kind = UnwindResume } ] }
          in
          let keep kind = prepend [ { st with kind } ] (go rest) in
          match st.kind with
          | InlineAsm _ -> raise Unresolved_label
          | Continue i ->
              if i < depth then raise Unresolved_label;
              build [ { st with kind = Continue (i - depth) } ] Stop
          | Break i when i >= depth ->
              build [ { st with kind = Break (i - depth) } ] Stop
          | Break i ->
              let k = List.nth targets i in
              if epilogue k then k else build [] (Next (depth - i))
          | Loop body when not (is_label body) -> keep (Loop body)
          | Loop body ->
              let k = go rest in
              let flow = lower (k :: targets) (depth + 1) body in
              if can_fall_through flow then raise Unresolved_label;
              plug (depth + 1) k flow
          | Switch (data, bs) ->
              let ss, exit = join st data (List.map (lower targets depth) bs) in
              plug 0 (go rest) (build ss exit)
          | Panic (call, u) ->
              build [ { st with kind = Panic (call, resume u) } ] Stop
          | Return | UnwindResume | UnwindTerminate _ | UndefinedBehavior ->
              build [ st ] Stop
          | Drop (p, g, k, u) -> keep (Drop (p, g, k, resume u))
          | DropEmptyBox (p, u) -> keep (DropEmptyBox (p, resume u))
          | Assert (a, e, u) -> keep (Assert (a, e, resume u))
          | Call (c, p, u) -> keep (Call (c, p, resume u))
          | Assign _
          | SetDiscriminant _
          | StorageLive _
          | StorageDead _
          | PlaceMention _
          | Borrowck _
          | Nop -> prepend [ st ] (go rest))
    in
    go b.statements
  in
  lower [] 0 block

let resolve_labels ~(charge : unit -> unit) ~(is_loop_body : bool)
    (block : block) : block =
  let flow = resolve_labels_flow ~charge block in
  let flow =
    if is_loop_body then
      (* Make the backedge explicit *)
      let continue : statement =
        {
          span = block.span;
          statement_id = StatementId.zero;
          kind = Continue 0;
          comments_before = [];
        }
      in
      plug_forward ~charge 0
        ({ block with statements = [ continue ] }, Stop)
        flow
    else flow
  in
  match flow with
  | b, Stop -> b
  | _ -> raise Unresolved_label

exception FoundStatement of statement

(** Charon can place a scalar tail loop inside the exit branch of a vector loop.
    An early return in the tail then becomes [break 1]. When both continuations
    are straight-line code ending in [return], move each continuation to the
    corresponding break, then return after the inner loop. The normal
    early-return pass handles that final return. *)
let normalize_tail_breaks (outer : block) (after : statement list) =
  let rec continuation acc (stmts : statement list) =
    match stmts with
    | [ ({ kind = Return; _ } as ret) ] ->
        Some (List.rev ({ ret with kind = Break 0 } :: acc), ret)
    | ({ kind = StorageDead _ | StorageLive _ | Assign _ | Call _ | Nop; _ } as
       st)
      :: rest -> continuation (st :: acc) rest
    | _ -> None
  in
  match continuation [] after with
  | None -> outer
  | Some (outer_exit, _) ->
      let normalize inner inner_exit =
        let changed = ref false in
        let visitor =
          object (self)
            inherit [_] map_statement_base
            method! visit_Loop _ b = Loop b

            method! visit_block () b =
              let replace (st : statement) =
                match st.kind with
                | Break 0 -> inner_exit
                | Break 1 ->
                    changed := true;
                    outer_exit
                | _ -> [ self#visit_statement () st ]
              in
              { b with statements = List.concat_map replace b.statements }
          end
        in
        let inner = visitor#visit_block () inner in
        if !changed then Some inner else None
      in
      let visitor =
        object (self)
          inherit [_] map_statement_base
          method! visit_Loop _ b = Loop b

          method! visit_block () b =
            let rec rewrite (stmts : statement list) =
              match stmts with
              | [] -> []
              | ({ kind = Loop inner; _ } as st) :: rest -> (
                  match continuation [] rest with
                  | Some (inner_exit, ret) -> (
                      match normalize inner inner_exit with
                      | Some inner -> [ { st with kind = Loop inner }; ret ]
                      | None -> stmts)
                  | None -> st :: rewrite rest)
              | st :: rest -> self#visit_statement () st :: rewrite rest
            in
            { b with statements = rewrite b.statements }
        end
      in
      visitor#visit_block () outer

(** Lower the jumps which leave several loops at once.

    The interpreter only supports loops with a single exit: a loop can only
    [break] out of itself and [continue] itself. We rewrite the other jumps,
    that is [break] and [continue] to an enclosing loop and [return], by leaving
    the inner loop then branching on the reason why we left it:
    {[
      loop {                       loop {
        loop {                       loop {
          if a {                       if a {
            break;                       exit = 0; break;
          } else if b {                } else if b {
            i = 0;               ~~>
            continue 1;                  exit = 1; break;
          } else if c {                } else if c {
            _0 = f(j);                   _0 = f(j);
            return;                      payload = Some(move _0); break;
          }                            }
        }                            }
        ...                          match payload {
      }                                Some(v) => { _0 = v; return }
                                       None => switch exit {
                                         1 => { i = 0; continue 0 }
                                         _ => { }
                                       }
                                     }
                                     ...
                                   }
    ]}
    ([exit] is a boolean if it can only take two values, and we omit [payload]
    and [exit] if they are not needed.)

    The interpreter has to join the environments at the exit of the inner loop.
    This is why:
    - if a path initializes the return value while others don't, we store it in
      an option. We do the same for the result of a loop further out, as in
      [r = 'a: loop { loop { .. break 'a Err(j) .. } .. }]
    - we move the end of the path after the loop if it consumes values which are
      still live in the other paths (e.g., it returns a vector which we
      otherwise keep updating), whenever this is possible. We also do so to
      avoid introducing the option above (e.g., if we return a constant).

    We work from the inside out. We only transform the outermost loops if
    [outermost] is true.

    If [resolve] is provided, some of the [loop]s are only labels (see
    [resolve_labels]): we use it to resolve them, and we only lower the jumps
    which cross an actual loop to reach another [loop]. We do both at the same
    time because the jumps to lower can be nested in a label, while the ones we
    introduce after a loop can target a label. *)
let lower_outer_jumps ?(resolve : (is_loop_body:bool -> block -> block) option)
    ~(outermost : bool) (crate : crate) (f : fun_decl) : fun_decl =
  let lower_body (body : expr_body) : expr_body =
    let extra = ref [] in
    let _, fresh_id =
      LocalId.mk_stateful_generator_starting_at_id
        (LocalId.of_int (List.length body.locals.locals))
    in
    let fresh (local_ty : ty) : place =
      let index = fresh_id () in
      extra :=
        {
          index;
          local_ty;
          name = None;
          span = f.item_meta.span;
          is_mutable = true;
          borrowck_constraints = [];
          drop_flag_for = None;
        }
        :: !extra;
      { kind = PlaceLocal index; ty = local_ty }
    in
    let ret_place : place =
      let ret = List.hd body.locals.locals in
      { kind = PlaceLocal ret.index; ty = ret.local_ty }
    in

    (* The interpreter propagates failure directly and ignores the unwind
       bodies: simplify them, so that we do not have to take into account the
       locals they mention *)
    let strip_unwind (st : statement) : statement =
      let strip (b : block) =
        { b with statements = [ { st with kind = UnwindResume } ] }
      in
      let kind =
        match st.kind with
        | Call (c, p, u) -> Call (c, p, strip u)
        | Assert (a, e, u) -> Assert (a, e, strip u)
        | Drop (p, g, k, u) -> Drop (p, g, k, strip u)
        | DropEmptyBox (p, u) -> DropEmptyBox (p, strip u)
        | Panic (c, u) -> Panic (c, strip u)
        | k -> k
      in
      { st with kind }
    in
    let body_block = map_statement (fun st -> [ strip_unwind st ]) body.body in

    (* The number of times locals are mentioned, ignoring the storage
       statements *)
    let mentions (ss : statement list) : int LocalId.Map.t =
      let m = ref LocalId.Map.empty in
      let visitor =
        object
          inherit [_] iter_statement
          method! visit_StorageLive _ _ = ()
          method! visit_StorageDead _ _ = ()

          method! visit_local_id _ id =
            m :=
              LocalId.Map.update id
                (fun n -> Some (Option.value n ~default:0 + 1))
                !m
        end
      in
      List.iter (visitor#visit_statement ()) ss;
      !m
    in
    let place_locals (p : place) : LocalId.Set.t =
      let s = ref LocalId.Set.empty in
      let visitor =
        object
          inherit [_] iter_statement
          method! visit_local_id _ id = s := LocalId.Set.add id !s
        end
      in
      visitor#visit_place () p;
      !s
    in
    let mentioned (ss : statement list) : LocalId.Set.t =
      LocalId.Set.of_list (List.map fst (LocalId.Map.bindings (mentions ss)))
    in
    let total = mentions body_block.statements in
    let is_input (id : local_id) = LocalId.to_int id <= body.locals.arg_count in
    (* The local which is (completely) initialized by a statement, if any *)
    let initializes (st : statement) : local_id option =
      match st.kind with
      | Assign ({ kind = PlaceLocal id; _ }, _)
      | Call (_, { kind = PlaceLocal id; _ }, _) -> Some id
      | _ -> None
    in
    (* The local that some exits of the current loop initialize while others
       don't: this is the return value, or the result of an enclosing loop (see
       [choose_carried]) *)
    let carried = ref ret_place in
    let initializes_carried st =
      match (initializes st, !carried.kind) with
      | Some id, PlaceLocal id' -> id = id'
      | _ -> false
    in
    (* Mentioned by a statement, not counting the initialized local *)
    let reads (st : statement) : LocalId.Set.t =
      let m = mentions [ st ] in
      let m =
        match initializes st with
        | None -> m
        | Some id ->
            LocalId.Map.update id
              (function
                | Some n when n > 1 -> Some (n - 1)
                | _ -> None)
              m
      in
      LocalId.Set.of_list (List.map fst (LocalId.Map.bindings m))
    in

    let mk (span : Meta.span) kind : statement =
      {
        span;
        statement_id = StatementId.zero (* we'll refresh this later *);
        kind;
        comments_before = [];
      }
    in
    let mk_block (span : Meta.span) statements : block =
      { span; block_id = BlockId.zero; statements }
    in

    (* The locals which a loop only shares by name with the code outside of it:
       this code always starts their lifetime before it mentions them, and does
       not start it before the loop. This happens when Charon duplicates the
       code after a loop into one of its exits:
       {[
         if a {} else { loop { if b { t = &mut v; push(t, x); continue 1 } .. } }
         t = &mut v; push(t, x); continue 0
       ]}
       Consuming [t] in the loop takes nothing from the other exits. *)
    let own_locals (original : block) : LocalId.Set.t =
      let shared = ref LocalId.Set.empty in
      let found = ref false in
      let share ids = shared := LocalId.Set.union ids !shared in
      let rec visit_block live (b : block) =
        ignore (List.fold_left visit_statement live b.statements)
      and visit_statement live (st : statement) =
        match st.kind with
        | StorageLive id -> LocalId.Set.add id live
        | StorageDead id -> LocalId.Set.remove id live
        | Loop b when b == original ->
            found := true;
            share live;
            live
        | Loop b ->
            visit_block live b;
            live
        | Switch (data, bs) ->
            let read = mentioned [ { st with kind = Switch (data, []) } ] in
            share (LocalId.Set.diff read live);
            List.iter (visit_block live) bs;
            live
        | _ ->
            share (LocalId.Set.diff (mentioned [ st ]) live);
            live
      in
      visit_block LocalId.Set.empty body_block;
      if !found then
        LocalId.Set.filter
          (fun id ->
            (not (LocalId.Set.mem id !shared))
            && (not (is_input id))
            && id <> LocalId.zero)
          (mentioned original.statements)
      else LocalId.Set.empty
    in

    (* Split the statements before a jump.

       - [move_ret]: should we attempt to initialize the return value after the
         loop?
       - [outside]: the locals mentioned outside of the loop we exit
       - [own]: the ones among them that the loop only shares by name (see
         [own_locals]). The other exits don't have a value for them: if a
         statement that we would move needs one, we look for another split,
         which treats them as locals of the loop.
       - [dead]: the locals which are deallocated on all the exits

       Return the statements which stay in the loop, and those which we move
       after the loop. *)
    let reads_variant (st : statement) : LocalId.Set.t =
      let ids = ref LocalId.Set.empty in
      let visitor =
        object
          inherit [_] iter_statement as super

          method! visit_place env p =
            (match p.kind with
            | PlaceProjection (p, Field (Some _, _)) ->
                ids := LocalId.Set.union (place_locals p) !ids
            | _ -> ());
            super#visit_place env p
        end
      in
      visitor#visit_statement () st;
      !ids
    in
    let try_split_exit ~(move_ret : bool) ~(own : LocalId.Set.t)
        (outside : LocalId.Set.t) (dead : LocalId.Set.t) (path : statement list)
        : bool * (statement list * statement list) =
      let outside = LocalId.Set.diff outside own in
      let is_outer id = LocalId.Set.mem id outside in
      let consumes (st : statement) =
        let exception Consumes in
        let visitor =
          object
            inherit [_] iter_statement

            method! visit_Drop _ p _ _ _ =
              if not (LocalId.Set.subset (place_locals p) own) then
                raise Consumes

            method! visit_DropEmptyBox _ p _ =
              if not (LocalId.Set.subset (place_locals p) own) then
                raise Consumes

            method! visit_Move _ p =
              if not (LocalId.Set.disjoint (place_locals p) outside) then
                raise Consumes

            method! visit_StorageDead _ id =
              if is_outer id && not (LocalId.Set.mem id dead) then
                raise Consumes
          end
        in
        try
          visitor#visit_statement () st;
          false
        with Consumes -> true
      in
      (* Can we move those statements after the loop? *)
      let rec closed init (ss : statement list) =
        match ss with
        | [] -> true
        | st :: ss ->
            LocalId.Set.for_all
              (fun id -> is_outer id || LocalId.Set.mem id init)
              (reads st)
            (* After the loop, we would not know the variant anymore *)
            && LocalId.Set.subset (reads_variant st) init
            &&
            let init =
              match initializes st with
              | None -> init
              | Some id -> LocalId.Set.add id init
            in
            closed init ss
      in
      let needed st = consumes st || (move_ret && initializes_carried st) in
      let rec suffixes before (ss : statement list) =
        (before, ss)
        ::
        (match ss with
        | [] -> []
        | st :: ss -> suffixes (st :: before) ss)
      in
      let candidates =
        List.filter
          (fun (_, after) -> closed LocalId.Set.empty after)
          (suffixes [] path)
      in
      (* Move as few statements as possible: take the last candidate which does
         not leave a statement to move in the loop. If there are none, take the
         first candidate. The last candidate (we move nothing) is always valid. *)
      let good =
        List.filter
          (fun (before, _) -> not (List.exists needed before))
          candidates
      in
      let before, after =
        match List.rev good with
        | x :: _ -> x
        | [] -> List.hd candidates
      in
      (* Do not move the storage statements for the locals which only make
         sense inside the loop *)
      let init = LocalId.Set.of_list (List.filter_map initializes after) in
      let used = mentioned after in
      let stays (st : statement) =
        match st.kind with
        | StorageLive id | StorageDead id ->
            (not (LocalId.Set.mem id used))
            && ((not (is_outer id)) || LocalId.Set.mem id dead)
            && not (LocalId.Set.mem id init)
        | _ -> false
      in
      let stay, after = List.partition stays after in
      (good <> [], (List.rev_append before stay, after))
    in
    let split_exit ~move_ret ~own outside dead path =
      let split ~move_ret own =
        try_split_exit ~move_ret ~own outside dead path
      in
      let _, default = split ~move_ret LocalId.Set.empty in
      let rec needs_own init (ss : statement list) =
        match ss with
        | [] -> false
        | st :: ss ->
            (not (LocalId.Set.subset (LocalId.Set.inter (reads st) own) init))
            ||
            let init =
              match initializes st with
              | None -> init
              | Some id -> LocalId.Set.add id init
            in
            needs_own init ss
      in
      if not (needs_own LocalId.Set.empty (snd default)) then default
      else
        (* Rather keep the return value in the loop than move a statement which
           needs a local that the other exits don't have *)
        match (split ~move_ret own, lazy (split ~move_ret:false own)) with
        | (true, res), _ -> res
        | _, (lazy (true, res)) -> res
        | _ -> default
    in

    (* The locals which some statements read or write, instead of only starting or
       ending their lifetime *)
    let used_by (ss : statement list) : LocalId.Set.t =
      mentioned
        (List.filter
           (fun (st : statement) ->
             match st.kind with
             | StorageLive _ | StorageDead _ -> false
             | _ -> true)
           ss)
    in

    (* We use the exits as keys: ignore the meta information *)
    let same_exit (path0, jump0) (path1, jump1) =
      let normalize (st : statement) =
        let visitor =
          object
            inherit [_] map_statement
            method! visit_span _ _ = f.item_meta.span
            method! visit_statement_id _ _ = StatementId.zero
          end
        in
        { (visitor#visit_statement () st) with comments_before = [] }
      in
      jump0 = jump1
      && List.length path0 = List.length path1
      && List.for_all2 (fun s0 s1 -> normalize s0 = normalize s1) path0 path1
    in

    (* A [break] can leave several loops and give a value to a variable which we
       only use after them:
       {[
         r = 'a: loop { loop { .. break 'a Err(j); .. } .. }
       ]}
       Then the other exits of the inner loop don't have a value for [r], as for
       the return value. Find [r]:
       - a path which leaves several loops initializes it
       - the function only initializes it in the loop around this one
       - this loop does not read it: after the inner loop, only those paths need
         its value

       We don't look for another local if a path returns. *)
    let choose_carried ~(original : block) (loop : block) : place =
      let exception Found of block in
      let enclosing =
        let rec visit_block parent (b : block) =
          List.iter
            (fun (st : statement) ->
              match st.kind with
              | Loop b when b == original -> (
                  match parent with
                  | Some b -> raise (Found b)
                  | None -> ())
              | Loop b -> visit_block (Some b) b
              | Switch (_, bs) -> List.iter (visit_block parent) bs
              | _ -> ())
            b.statements
        in
        try
          visit_block None body_block;
          None
        with Found b -> Some b
      in
      let returns = ref false in
      let candidates = ref LocalId.Set.empty in
      (* [init]: the locals which a path initializes and keeps in this block
         [ret]: did it initialize the return value, here or before? *)
      let rec visit_block depth ret (b : block) =
        ignore
          (List.fold_left
             (fun (init, ret) (st : statement) ->
               match st.kind with
               | Return ->
                   returns := true;
                   (init, ret)
               | Break i when i > depth ->
                   (* With labels, a path can return this way *)
                   if ret then returns := true;
                   candidates := LocalId.Set.union init !candidates;
                   (init, ret)
               | StorageDead id -> (LocalId.Set.remove id init, ret)
               | Loop b ->
                   visit_block (depth + 1) ret b;
                   (init, ret)
               | Switch (_, bs) ->
                   List.iter (visit_block depth ret) bs;
                   (init, ret)
               | _ -> (
                   match initializes st with
                   | Some id ->
                       (LocalId.Set.add id init, ret || id = LocalId.zero)
                   | None -> (init, ret)))
             (LocalId.Set.empty, ret) b.statements)
      in
      visit_block 0 false loop;
      match enclosing with
      | Some enclosing when not !returns -> (
          let count_init (b : block) id =
            let n = ref 0 in
            let visitor =
              object
                inherit [_] iter_statement as super

                method! visit_statement env st =
                  if initializes st = Some id then incr n;
                  super#visit_statement env st
              end
            in
            visitor#visit_block () b;
            !n
          in
          let count m id =
            Option.value (LocalId.Map.find_opt id m) ~default:0
          in
          let inside = mentions enclosing.statements in
          let is_candidate id =
            id <> LocalId.zero
            && (not (is_input id))
            && count total id > count inside id
            && count_init enclosing id = count inside id
            && count_init body_block id = count inside id
          in
          let has_option =
            List.exists
              (fun (d : type_decl) ->
                ExtractName.match_name crate
                  (NameMatcher.parse_pattern "core::option::Option")
                  d.item_meta.name)
              (TypeDecls.values crate.type_decls)
          in
          match
            LocalId.Set.elements (LocalId.Set.filter is_candidate !candidates)
          with
          | [ id ] when has_option ->
              let l =
                List.find
                  (fun (l : local) -> l.index = id)
                  (body.locals.locals @ !extra)
              in
              { kind = PlaceLocal id; ty = l.local_ty }
          | _ -> ret_place)
      | _ -> ret_place
    in

    (* Lower a loop.

       - [original]: the body of the loop, before lowering the inner loops
       - [loop]: the current body of the loop
       - [after]: the statements after the loop, in the same block *)
    let lower_loop ~(original : block) (st : statement) (loop : block)
        (after : statement list) : statement list =
      let span = st.span in
      carried := choose_carried ~original loop;
      (* Apply a function to the jumps which exit the loop. We also give it
         the statements before the jump, in the same block (we stop at the first
         branching or inner loop), and a boolean indicating whether the return
         value was initialized inside the loop, before those statements. *)
      let map_exits
          (f : ret_set:bool -> statement list -> statement -> statement list)
          (b : block) : block =
        (* We also return a boolean indicating whether the return value is
           initialized if we reach the end of the block, and [None] if we can't
           reach it. After a branching, it is only initialized if this is the
           case for all the branches: some may instead have set a variable that
           we test later (see {!guard_label_exits}). *)
        let rec map_block ret_set (b : block) : bool option * block =
          let set_by ret_set before =
            ret_set || List.exists initializes_carried before
          in
          let rec go ret_set before (ss : statement list) =
            match ss with
            | [] -> (Some (set_by ret_set before), List.rev before)
            | ({ kind = Break _ | Return; _ } as jump) :: _ ->
                (None, f ~ret_set (List.rev before) jump)
            | ({ kind = Continue i; _ } as jump) :: _ when i > 0 ->
                (None, f ~ret_set (List.rev before) jump)
            | ({ kind = Continue _; _ } as st) :: _ ->
                (None, List.rev (st :: before))
            | ({ kind = Switch (data, bs); _ } as st) :: ss ->
                let ret_set = set_by ret_set before in
                let sets, bs = List.split (List.map (map_block ret_set) bs) in
                let sets = List.filter_map Fun.id sets in
                let st = { st with kind = Switch (data, bs) } in
                let end_set, ss = go (List.for_all Fun.id sets) [] ss in
                (* If no branch falls through, we can't reach the rest *)
                ( (if sets = [] then None else end_set),
                  List.rev_append before (st :: ss) )
            | ({ kind = Loop _; _ } as st) :: ss ->
                let ret_set, ss = go (set_by ret_set before) [] ss in
                (ret_set, List.rev_append before (st :: ss))
            | st :: ss -> go ret_set (st :: before) ss
          in
          let ret_set, statements = go ret_set [] b.statements in
          (ret_set, { b with statements })
        in
        snd (map_block false b)
      in
      let is_regular_jump (st : statement) = st.kind = Break 0 in
      let has_other_exits =
        let found = ref false in
        let _ =
          map_exits
            (fun ~ret_set:_ _ jump ->
              if not (is_regular_jump jump) then found := true;
              [])
            loop
        in
        !found
      in
      if not has_other_exits then { st with kind = Loop loop } :: after
      else
        let rec leading_dead acc (ss : statement list) =
          match ss with
          | ({ kind = StorageDead id; _ } as st) :: ss ->
              leading_dead ((id, st) :: acc) ss
          | _ -> (List.rev acc, ss)
        in
        let dead, after_dead = leading_dead [] after in
        (* Deallocate those locals before leaving the loop if all the exits do so.
         In particular, an iterator can still carry a mutable reborrow (see
         [distribute_loop_cleanup]). *)
        let dead, still_live =
          let common = ref (LocalId.Set.of_list (List.map fst dead)) in
          let _ =
            map_exits
              (fun ~ret_set:_ path jump ->
                if not (is_regular_jump jump) then
                  common :=
                    LocalId.Set.filter
                      (fun id ->
                        List.exists
                          (fun (st : statement) -> st.kind = StorageDead id)
                          path)
                      !common;
                [])
              loop
          in
          List.partition (fun (id, _) -> LocalId.Set.mem id !common) dead
        in
        let outside =
          let inner = mentions original.statements in
          LocalId.Map.fold
            (fun id n s ->
              let n' =
                Option.value (LocalId.Map.find_opt id inner) ~default:0
              in
              if n > n' || is_input id then LocalId.Set.add id s else s)
            total
            (LocalId.Set.singleton LocalId.zero)
        in

        let own = own_locals original in

        let split ~move_ret ~dead_ids ~ret_set path (jump : statement) =
          let move_ret =
            move_ret
            &&
            if !carried = ret_place then jump.kind = Return
            else not (is_regular_jump jump)
          in
          let before, moved = split_exit ~move_ret ~own outside dead_ids path in
          (before, moved, ret_set || List.exists initializes_carried before)
        in

        (* Keep those which one of the exits still uses in a statement that we
           move after the loop: the exits must agree on the locals which have a
           value. *)
        let rec keep_used ~move_ret (dead, still_live) =
          let ids = LocalId.Set.of_list (List.map fst dead) in
          let used = ref LocalId.Set.empty in
          let _ =
            map_exits
              (fun ~ret_set path jump ->
                let _, moved, _ =
                  split ~move_ret ~dead_ids:ids ~ret_set path jump
                in
                used := LocalId.Set.union (used_by moved) !used;
                [])
              loop
          in
          let kept, dead =
            List.partition (fun (id, _) -> LocalId.Set.mem id !used) dead
          in
          if kept = [] then (dead, still_live)
          else keep_used ~move_ret (dead, kept @ still_live)
        in

        (* Analyze the exits *)
        let find exits (moved, (jump : statement), has_ret) =
          List.find_index
            (fun (moved', (jump' : statement), has_ret') ->
              has_ret = has_ret'
              && same_exit (moved, jump.kind) (moved', jump'.kind))
            exits
        in
        let compute_exits ~move_ret =
          let dead, still_live = keep_used ~move_ret (dead, still_live) in
          let dead_ids = LocalId.Set.of_list (List.map fst dead) in
          let exits = ref [] in
          let _ =
            map_exits
              (fun ~ret_set path jump ->
                let _, moved, has_ret =
                  split ~move_ret ~dead_ids ~ret_set path jump
                in
                let exit = (moved, jump, has_ret) in
                if find !exits exit = None then exits := !exits @ [ exit ];
                [])
              loop
          in
          (dead, still_live, !exits)
        in
        (* If we need to save the return value on one of the paths, we might as
         well do it on all of them *)
        let move_ret, (dead, still_live, exits) =
          let ((_, _, exits) as res) = compute_exits ~move_ret:true in
          if List.exists (fun (_, _, has_ret) -> has_ret) exits then
            (false, compute_exits ~move_ret:false)
          else (true, res)
        in
        let dead_ids = LocalId.Set.of_list (List.map fst dead) in
        let after_dead = List.map snd still_live @ after_dead in
        let is_regular ((_, jump, _) : _ * statement * _) =
          is_regular_jump jump
        in
        (* Do we need to save the return value? *)
        let ret_is_unit = !carried.ty = mk_unit_ty in
        let with_payload =
          (not ret_is_unit)
          && List.exists (fun (_, _, has_ret) -> has_ret) exits
          && List.exists (fun (_, _, has_ret) -> not has_ret) exits
        in
        let payload =
          if not with_payload then None
          else
            let option_decl =
              List.find_opt
                (fun (d : type_decl) ->
                  ExtractName.match_name crate
                    (NameMatcher.parse_pattern "core::option::Option")
                    d.item_meta.name)
                (TypeDecls.values crate.type_decls)
            in
            match option_decl with
            | Some ({ kind = Enum variants; _ } as d)
              when d.generics.trait_clauses = [] ->
                let variant name =
                  VariantId.of_int
                    (Option.get
                       (List.find_index
                          (fun (v : variant) -> v.variant_name = name)
                          variants))
                in
                let tref =
                  {
                    id = d.def_id;
                    generics =
                      { empty_generic_args with types = [ !carried.ty ] };
                    builtin = None;
                  }
                in
                Some (fresh (TAdt tref), tref, variant "None", variant "Some")
            | _ ->
                [%craise] span
                  "Returns inside of nested loops are not supported yet if the \
                   crate does not use core::option::Option"
        in
        (* The exits are split in two classes, depending on whether they use
           the payload. We number the exits of each class. *)
        let in_payload (_, _, has_ret) = payload <> None && has_ret in
        let with_ret, without_ret = List.partition in_payload exits in
        (* The regular exits come last: the last exit is the default case *)
        let regular_last exits =
          let regular, others = List.partition is_regular exits in
          others @ regular
        in
        let with_ret = regular_last with_ret in
        let without_ret = regular_last without_ret in
        let num = max (List.length with_ret) (List.length without_ret) in
        let flag =
          if num <= 1 then None
          else if num = 2 then Some (fresh (TScalar TBool))
          else Some (fresh (TScalar (TInteger (Unsigned U32))))
        in
        let flag_value (flag : place) (i : int) : constant_expr =
          let kind =
            match flag.ty with
            | TScalar TBool -> CBool (i = 0)
            | _ -> CInteger (UnsignedInteger (U32, Z.of_int i))
          in
          { kind; ty = flag.ty }
        in
        let index_of exits exit =
          Option.get (List.find_index (fun e -> e == exit) exits)
        in

        (* Update the exits *)
        let loop =
          map_exits
            (fun ~ret_set path jump ->
              let before, moved, has_ret =
                split ~move_ret ~dead_ids ~ret_set path jump
              in
              let exit =
                List.nth exits (Option.get (find exits (moved, jump, has_ret)))
              in
              let mk = mk jump.span in
              let save_payload =
                match payload with
                | None -> []
                | Some (p, tref, none, some) ->
                    let variant, args =
                      if in_payload exit then (some, [ Move !carried ])
                      else (none, [])
                    in
                    [
                      mk
                        (Assign
                           ( p,
                             Aggregate
                               (AggregatedAdt (tref, Some variant, None), args)
                           ));
                    ]
              in
              let save_flag =
                match flag with
                | None -> []
                | Some flag ->
                    let i =
                      index_of
                        (if in_payload exit then with_ret else without_ret)
                        exit
                    in
                    [
                      mk
                        (Assign
                           (flag, Use (Constant (flag_value flag i), NoRetag)));
                    ]
              in
              (* All the paths need to deallocate the same locals *)
              let kill =
                List.filter_map
                  (fun (id, (st : statement)) ->
                    if LocalId.Set.mem id (mentioned moved) then None
                    else Some st)
                  dead
              in
              before @ kill @ save_payload @ save_flag
              @ [ { jump with kind = Break 0 } ])
            loop
        in

        (* Introduce the branchings after the loop *)
        let place_id (p : place) =
          match p.kind with
          | PlaceLocal id -> id
          | _ -> [%internal_error] span
        in
        let kill_flag =
          match flag with
          | None -> []
          | Some flag -> [ mk span (StorageDead (place_id flag)) ]
        in
        let continuation ((moved, jump, has_ret) : _ * statement * bool) =
          let kind =
            match jump.kind with
            | Break i when i > 0 -> Some (Break (i - 1))
            | Continue i -> Some (Continue (i - 1))
            | Return -> Some Return
            | _ -> None
          in
          let set_unit =
            if has_ret && ret_is_unit then
              [
                mk span
                  (Assign (!carried, Use (Constant mk_unit_const, NoRetag)));
              ]
            else []
          in
          let jump =
            match kind with
            | None -> []
            | Some kind -> [ { jump with kind } ]
          in
          set_unit @ moved @ jump
        in
        let dispatch exits : statement list =
          match exits with
          | [] -> []
          | [ exit ] -> kill_flag @ continuation exit
          | _ ->
              let flag = Option.get flag in
              let bs =
                List.map
                  (fun e -> mk_block span (kill_flag @ continuation e))
                  exits
              in
              let n = List.length exits in
              let is_bool = flag.ty = TScalar TBool in
              let branches =
                List.init
                  (if is_bool then n else n - 1)
                  (fun i -> (flag_value flag i, BranchId.of_int i))
              in
              let fallback =
                if is_bool then None else Some (BranchId.of_int (n - 1))
              in
              let scrutinee = SwitchValue (Move flag) in
              [ mk span (Switch ({ scrutinee; branches; fallback }, bs)) ]
        in
        let dispatched =
          match payload with
          | None -> dispatch without_ret
          | Some (p, tref, none, some) ->
              let kill = mk span (StorageDead (place_id p)) in
              let value =
                {
                  kind = PlaceProjection (p, Field (Some some, FieldId.zero));
                  ty = !carried.ty;
                }
              in
              let restore =
                mk span (Assign (!carried, Use (Move value, NoRetag)))
              in
              let case v =
                ({ kind = CDiscriminant (tref, v); ty = p.ty } : constant_expr)
              in
              [
                mk span
                  (Switch
                     ( {
                         scrutinee = SwitchDiscriminant p;
                         branches =
                           [
                             (case none, BranchId.of_int 0);
                             (case some, BranchId.of_int 1);
                           ];
                         fallback = None;
                       },
                       [
                         mk_block span (kill :: dispatch without_ret);
                         mk_block span (restore :: kill :: dispatch with_ret);
                       ] ));
              ]
        in
        let after = if List.exists is_regular exits then after_dead else [] in
        ({ st with kind = Loop loop } :: dispatched) @ after
    in

    let rec lower_block ~(inside : bool) (b : block) : block =
      let rec go (ss : statement list) =
        match ss with
        | [] -> []
        | ({ kind = Loop loop; _ } as st) :: ss ->
            let original = loop in
            let loop = lower_block ~inside:true loop in
            let ss = go ss in
            if inside || outermost then lower_loop ~original st loop ss
            else { st with kind = Loop loop } :: ss
        | ({ kind = Switch (data, bs); _ } as st) :: ss ->
            let bs = List.map (lower_block ~inside) bs in
            { st with kind = Switch (data, bs) } :: go ss
        | st :: ss -> st :: go ss
      in
      { b with statements = go b.statements }
    in
    let jumps_out (b : block) : bool =
      let visitor =
        object
          inherit [_] iter_statement as super
          method! visit_Loop depth b = super#visit_Loop (depth + 1) b
          method! visit_Break depth i = if i > depth then raise Found
          method! visit_Continue depth i = if i > depth then raise Found
        end
      in
      try
        visitor#visit_block 0 b;
        false
      with Found -> true
    in
    (* Lower the actual loops which are not nested in other actual loops *)
    let rec lower_loops resolve (b : block) : block =
      let rec go (ss : statement list) =
        match ss with
        | [] -> []
        | ({ kind = Loop loop; _ } as st) :: ss ->
            let ss = go ss in
            if is_label loop then
              { st with kind = Loop (lower_loops resolve loop) } :: ss
            else
              let original = loop in
              let loop =
                resolve ~is_loop_body:true (lower_loops resolve loop)
              in
              if jumps_out loop then lower_loop ~original st loop ss
              else { st with kind = Loop loop } :: ss
        | ({ kind = Switch (data, bs); _ } as st) :: ss ->
            let bs = List.map (lower_loops resolve) bs in
            { st with kind = Switch (data, bs) } :: go ss
        | st :: ss -> st :: go ss
      in
      { b with statements = go b.statements }
    in
    let body_block =
      match resolve with
      | None -> lower_block ~inside:false body_block
      | Some resolve ->
          resolve ~is_loop_body:false (lower_loops resolve body_block)
    in
    let locals =
      { body.locals with locals = body.locals.locals @ List.rev !extra }
    in
    { body with body = body_block; locals }
  in
  match f.body with
  | StructuredBody body -> { f with body = StructuredBody (lower_body body) }
  | _ -> f

(** The budget to resolve labels: see {!resolve_labels} *)
let new_label_charge () =
  let budget = ref 50000 in
  fun () ->
    decr budget;
    if !budget < 0 then raise Too_large

(** Remove the content of the cleanup blocks: the interpreter does not use them,
    but they contain jumps to the enclosing labels. *)
let remove_cleanups (body : block) : block =
  let visitor =
    object
      inherit [_] map_statement as super

      method! visit_statement () (st : statement) =
        let resume (cleanup : block) =
          { cleanup with statements = [ { st with kind = UnwindResume } ] }
        in
        match st.kind with
        | Panic (call, u) -> { st with kind = Panic (call, resume u) }
        | Drop (p, g, k, u) -> { st with kind = Drop (p, g, k, resume u) }
        | DropEmptyBox (p, u) -> { st with kind = DropEmptyBox (p, resume u) }
        | Assert (a, e, u) -> { st with kind = Assert (a, e, resume u) }
        | Call (c, p, u) -> { st with kind = Call (c, p, resume u) }
        | _ -> super#visit_statement () st
    end
  in
  visitor#visit_block () body

let block_size (b : block) : int =
  let size = ref 0 in
  let visitor =
    object
      inherit [_] iter_statement as super

      method! visit_statement () st =
        incr size;
        super#visit_statement () st
    end
  in
  visitor#visit_block () b;
  !size

(** The number of statements that resolving a local label can add. We want to
    duplicate small continuations (such as assigning a boolean) but not big
    ones, as those may contain labels as well. *)
let max_local_growth = 30

(** By how much we can multiply the size of a function by resolving all its
    labels at once. The conditions with many [&&] and [||] are exponential:
    beyond this, we use {!guard_label_exits}. *)
let max_label_growth = 3

(** An estimate of the time to evaluate the loops of a block. We evaluate the body
    of a loop several times to compute its fixed point, and do so again for every
    evaluation of the enclosing loops. *)
let loops_cost (b : block) : int =
  let cost = ref 0 in
  let visitor =
    object
      inherit [_] iter_statement as super

      method! visit_Loop n b =
        if is_label b then super#visit_Loop n b
        else (
          cost := !cost + n;
          super#visit_Loop (min (3 * n) 100000) b)
    end
  in
  visitor#visit_block 1 b;
  !cost

(** An estimate of the time to evaluate a function without labels, in number of
    statements. The interpreter doesn't join the branches of a switch if one of
    them returns or leaves a loop: if several others reach its end, it evaluates
    what follows once for each of them. For instance, this doubles the time (and
    the size of the output):
    {[
      match opt { Some(x) => match f(x) { Err(e) => return .., Ok => () }, None => () }
    ]} *)
let evaluation_cost (b : block) : float =
  let cost = ref 0. in
  (* [n]: how many times we evaluate the block. Return how many times we evaluate
     what follows. *)
  let rec visit (n : float) (b : block) : float =
    List.fold_left
      (fun n (st : statement) ->
        cost := !cost +. n;
        match st.kind with
        | Break _ | Continue _ | Return | Panic _ | UndefinedBehavior
        | UnwindResume | UnwindTerminate _ -> 0.
        | Loop b ->
            ignore (visit (3. *. n) b);
            n
        | Switch (_, bs) ->
            let ends = List.map (visit n) bs in
            if List.exists block_has_break_continue_return bs then List.fold_left ( +. ) 0. ends
            else if List.for_all (fun n -> n = 0.) ends then 0.
            else n
        | _ -> n)
      n b.statements
  in
  ignore (visit 1. b);
  !cost

(** We don't resolve all the labels of a function at once if {!evaluation_cost}
    is larger than this. With half of it, the translation takes about 20 seconds.
*)
let max_evaluation_cost = 100000.

(** We don't resolve all the labels of a function at once if this increases
    {!loops_cost} beyond this. When a loop can return, the statements after it
    can end up inside of it, with other loops. *)
let max_loops_cost = 30

(** We do not take {!max_label_growth} into account below this size. This is
    because {!guard_label_exits} is less precise: it joins the environments more
    often. *)
let max_resolved_size = 2000

(** Resolve the labels which only control the statements inside of them, when
    all the paths which leave them meet right after. For instance (this is an
    [||]):
    {[
      loop {
        loop {
          if e { break 0 } else {}
          b = true;
          break 1
        }
        b = false;
        break 0
      }
    ]}
    becomes:
    {[
      if e { b = false } else { b = true }
    ]}

    We do this before resolving the other labels: this is much cheaper than
    propagating their continuations, and this way it does not depend on the size
    of the function. *)
let resolve_local_labels ~(new_charge : unit -> unit -> unit) (body : block) :
    block =
  (* Check that there are no jumps to the outside of the statement *)
  let is_closed (body : block) =
    let check depth i = if i > depth then raise Found in
    let visitor =
      object
        inherit [_] iter_statement as super
        method! visit_Loop depth b = super#visit_Loop (depth + 1) b
        method! visit_Break = check
        method! visit_Continue = check
      end
    in
    try
      visitor#visit_block 0 body;
      true
    with Found -> false
  in
  (* We can not remove a label if an actual loop jumps to it: see
     {!lower_outer_jumps} *)
  let loops_are_closed (body : block) =
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Loop () b =
          if (not (is_label b)) && not (is_closed b) then raise Found;
          super#visit_Loop () b
      end
    in
    try
      visitor#visit_block () body;
      true
    with Found -> false
  in
  let rec visit_block (b : block) : block =
    { b with statements = List.concat_map visit_statement b.statements }
  and visit_statement (st : statement) : statement list =
    (* Start with the inner statements: in particular, resolving a label leaves
       the actual loops inside of it unchanged *)
    match st.kind with
    | Loop body when is_label body && is_closed body && loops_are_closed body
      -> (
        let body = visit_block body in
        let st = { st with kind = Loop body } in
        try
          match
            resolve_labels_flow ~charge:(new_charge ())
              { body with statements = [ st ] }
          with
          | b, (Next 0 | Stop)
            when block_size b <= block_size body + max_local_growth ->
              b.statements
          | _ -> raise Unresolved_label
        with Unresolved_label | Too_large -> [ st ])
    | Loop body -> [ { st with kind = Loop (visit_block body) } ]
    | Switch (data, bs) ->
        [ { st with kind = Switch (data, List.map visit_block bs) } ]
    | _ -> [ st ]
  in
  visit_block body

(** Count the uses of the locals in a block (we ignore the storage statements)
*)
let count_uses (b : block) : int LocalId.Map.t =
  let counts = ref LocalId.Map.empty in
  let visitor =
    object
      inherit [_] iter_statement as super

      method! visit_place env p =
        (match p.kind with
        | PlaceLocal id ->
            counts :=
              LocalId.Map.update id
                (fun n -> Some (Option.value n ~default:0 + 1))
                !counts
        | _ -> ());
        super#visit_place env p
    end
  in
  visitor#visit_block () b;
  !counts

(** The number of uses of a single local: see {!count_uses} *)
let count_uses_of (id : local_id) (ss : statement list) : int =
  let count = ref 0 in
  let visitor =
    object
      inherit [_] iter_statement as super

      method! visit_place env p =
        match p.kind with
        | PlaceLocal id' -> if id = id' then incr count
        | _ -> super#visit_place env p

      method! visit_ty _ _ = ()
    end
  in
  List.iter (visitor#visit_statement ()) ss;
  !count

let has_use_of (id : local_id) (st : statement) : bool =
  let visitor =
    object
      inherit [_] iter_statement as super

      method! visit_place env p =
        match p.kind with
        | PlaceLocal id' -> if id = id' then raise Found
        | _ -> super#visit_place env p

      method! visit_ty _ _ = ()
    end
  in
  try
    visitor#visit_statement () st;
    false
  with Found -> true

(** Return [true] if a block assigns a local before all its other uses *)
let rec assigned_first (id : local_id) (b : block) : bool =
  let is_local (p : place) = p.kind = PlaceLocal id in
  let uses = has_use_of id in
  match List.find_opt uses b.statements with
  | None -> true
  | Some st -> (
      match st.kind with
      | Assign (p, _) | Call (_, p, _) ->
          is_local p && count_uses_of id [ st ] = 1
      | Switch (_, bs) ->
          (* All the uses must be in the branches *)
          let count (b : block) = count_uses_of id b.statements in
          count b = List.fold_left (fun n b -> n + count b) 0 bs
          && List.for_all (assigned_first id) bs
      | Loop body -> assigned_first id body
      | _ -> false)

(** End the lifetimes of some variables after the last statement which uses
    them, in the innermost block which contains all their uses. All the paths
    which join after this block then agree on those variables.

    We only enter a loop if every iteration assigns the variable before reading
    it.

    If the last use of a variable of [matched] is a switch, every branch ends
    it, so that the branches agree on it when they join. *)
let rec end_after_last_use ?(matched = LocalId.Set.empty) (dead : LocalId.Set.t)
    (b : block) : block =
  if LocalId.Set.is_empty dead then b
  else
    let rec go dead ended (ss : statement list) : statement list =
      (* We explore the statements starting from the end *)
      match ss with
      | [] -> []
      | ({ kind = StorageDead id; _ } as st) :: before ->
          go dead (LocalId.Set.add id ended) before @ [ st ]
      | st :: before ->
          let uses = count_uses { b with statements = [ st ] } in
          let here =
            LocalId.Set.filter (fun id -> LocalId.Map.mem id uses) dead
          in
          let others = lazy (count_uses { b with statements = before }) in
          let st, after =
            match st.kind with
            | Switch (data, bs) ->
                let visit_branch (after, bs) (b : block) =
                  let uses_b = count_uses b in
                  let inside =
                    LocalId.Set.filter
                      (fun id ->
                        (not (LocalId.Map.mem id (Lazy.force others)))
                        && LocalId.Map.find_opt id uses_b
                           = LocalId.Map.find_opt id uses)
                      here
                  in
                  ( LocalId.Set.diff after inside,
                    end_after_last_use ~matched inside b :: bs )
                in
                let after, bs = List.fold_left visit_branch (here, []) bs in
                let split = LocalId.Set.inter after matched in
                let end_in (b : block) =
                  let uses_b = count_uses b in
                  let used, unused =
                    LocalId.Set.partition
                      (fun id -> LocalId.Map.mem id uses_b)
                      split
                  in
                  let b = end_after_last_use ~matched used b in
                  let ends =
                    List.map
                      (fun id -> { st with kind = StorageDead id })
                      (LocalId.Set.elements unused)
                  in
                  { b with statements = ends @ b.statements }
                in
                ( { st with kind = Switch (data, List.rev_map end_in bs) },
                  LocalId.Set.diff after split )
            | Loop body ->
                let inside =
                  LocalId.Set.filter
                    (fun id ->
                      (not (LocalId.Map.mem id (Lazy.force others)))
                      && assigned_first id body)
                    here
                in
                let body = end_after_last_use ~matched inside body in
                ({ st with kind = Loop body }, LocalId.Set.diff here inside)
            | Return | Break _ | Continue _ | Panic _ -> (st, LocalId.Set.empty)
            | _ -> (st, here)
          in
          let ends =
            List.map
              (fun id -> { st with kind = StorageDead id })
              (LocalId.Set.elements (LocalId.Set.diff after ended))
          in
          go (LocalId.Set.diff dead here) ended before @ (st :: ends)
    in
    { b with statements = go dead LocalId.Set.empty (List.rev b.statements) }

(** Raised by {!split_by_block} if a block reads a variable that another block
    assigned *)
exception Shared_between_blocks

(** Give a variable a different name in each of the blocks which use it on their
    own, that is, which assign it before any other use. Charon and our passes
    copy code, so several independent blocks can use the same variable.

    We return the new names. We raise {!Shared_between_blocks} if a use is not
    in such a block, or if the only one is the body of the function: there is
    nothing to split then. *)
let split_by_block (fresh : unit -> local_id) (id : local_id) (body : block) :
    block * local_id list =
  let names = ref [] in
  let rec visit ~(top : bool) (b : block) : block =
    let uses_st = has_use_of id in
    match List.find_opt uses_st b.statements with
    | None -> b
    | Some { kind = Assign (p, _) | Call (_, p, _); _ }
      when p.kind = PlaceLocal id ->
        if top || not (assigned_first id b) then raise Shared_between_blocks;
        let name = if !names = [] then id else fresh () in
        names := name :: !names;
        if name = id then b
        else
          let visitor =
            object
              inherit [_] map_statement
              method! visit_local_id _ id' = if id' = id then name else id'
            end
          in
          visitor#visit_block () b
    | Some _ ->
        let visit_statement (st : statement) : statement =
          if not (uses_st st) then st
          else
            match st.kind with
            | Switch (data, bs) ->
                let count = count_uses_of id in
                (* The scrutinee must not use it *)
                if
                  count [ st ]
                  <> List.fold_left (fun n b -> n + count b.statements) 0 bs
                then raise Shared_between_blocks;
                { st with kind = Switch (data, List.map (visit ~top:false) bs) }
            | Loop body -> { st with kind = Loop (visit ~top:false body) }
            | _ -> raise Shared_between_blocks
        in
        { b with statements = List.map visit_statement b.statements }
  in
  let body = visit ~top:true body in
  (body, !names)

(** Charon introduces temporaries, for instance to turn indexing operations into
    function calls, and only ends their lifetimes at the end of the function. In
    a loop, we have to join them with those of the previous iterations. This is
    not possible for the references to values which contain borrows (for
    instance, with [x[i]] if [x] has type [&[&T]]): end their lifetimes after
    their last use.

    We leave the other temporaries, unless each block which uses them assigns
    them first: if only some of the branches of an [if then else] end them, we
    may not be able to join. If there are several such blocks, their uses are
    independent, and we split the variable (see {!split_by_block}).

    The same goes for a temporary such as an [Option<&&T>], on which a [match]
    branches: its variants can't be joined, so every branch ends it. *)
let end_temporaries (_ : crate) (f : fun_decl) : fun_decl =
  match f.body with
  | StructuredBody body ->
      (* The uses of a borrowed variable are not all visible. This is the case
         in the promoted constants. *)
      let borrowed = ref LocalId.Set.empty in
      let visitor =
        object
          inherit [_] iter_statement as super

          method! visit_rvalue () rv =
            (match rv with
            | RvRef ({ kind = PlaceLocal id; _ }, _, _)
            | RawPtr ({ kind = PlaceLocal id; _ }, _, _) ->
                borrowed := LocalId.Set.add id !borrowed
            | _ -> ());
            super#visit_rvalue () rv
        end
      in
      visitor#visit_block () body.body;
      let has_borrows (ty : ty) =
        let visitor =
          object
            inherit [_] iter_statement
            method! visit_region _ _ = raise Found
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      let in_loop = ref LocalId.Set.empty in
      let visitor =
        object
          inherit [_] iter_statement

          method! visit_Loop () body =
            LocalId.Map.iter
              (fun id _ -> in_loop := LocalId.Set.add id !in_loop)
              (count_uses body)
        end
      in
      visitor#visit_block () body.body;
      let only_shared (ty : ty) =
        let visitor =
          object
            inherit [_] iter_statement as super

            method! visit_ty () ty =
              (match ty with
              | TRef (_, _, RMut) -> raise Found
              | _ -> ());
              super#visit_ty () ty
          end
        in
        try
          visitor#visit_ty () ty;
          true
        with Found -> false
      in
      let extra = ref [] in
      let _, fresh_id =
        LocalId.mk_stateful_generator_starting_at_id
          (LocalId.of_int (List.length body.locals.locals))
      in
      let block, temporaries =
        List.fold_left
          (fun (block, temporaries) (var : local) ->
            match var.local_ty with
            | TRef (_, ty, RShared)
              when var.name = None && has_borrows ty
                   && LocalId.to_int var.index > body.locals.arg_count
                   && not (LocalId.Set.mem var.index !borrowed) -> (
                let fresh () =
                  let index = fresh_id () in
                  extra := { var with index } :: !extra;
                  index
                in
                try
                  (* The joins depend on the borrows of the mutable references
                     behind this one *)
                  if not (only_shared ty) then raise Shared_between_blocks;
                  let block, names = split_by_block fresh var.index block in
                  (block, names @ temporaries)
                with Shared_between_blocks ->
                  ( block,
                    if LocalId.Set.mem var.index !in_loop then
                      var.index :: temporaries
                    else temporaries ))
            | _ -> (block, temporaries))
          (body.body, []) body.locals.locals
      in
      let body =
        {
          body with
          body = block;
          locals =
            { body.locals with locals = body.locals.locals @ List.rev !extra };
        }
      in
      (* A shared reference to a value with borrows, at any depth *)
      let has_nested (ty : ty) =
        let visitor =
          object
            inherit [_] iter_statement as super

            method! visit_ty () ty =
              (match ty with
              | TRef (_, ty, RShared) when has_borrows ty -> raise Found
              | _ -> ());
              super#visit_ty () ty
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      let matched =
        List.filter_map
          (fun (var : local) ->
            match var.local_ty with
            | TAdt { generics = { regions = []; types; _ }; _ }
              when var.name = None
                   && List.exists has_nested types
                   && only_shared var.local_ty
                   && LocalId.to_int var.index > body.locals.arg_count
                   && not (LocalId.Set.mem var.index !borrowed) ->
                Some var.index
            | _ -> None)
          body.locals.locals
        |> LocalId.Set.of_list
      in
      let dead = LocalId.Set.union (LocalId.Set.of_list temporaries) matched in
      let block = end_after_last_use ~matched dead body.body in
      { f with body = StructuredBody { body with body = block } }
  | _ -> f

(** End the borrows that nothing uses anymore before every loop:
    {[
      let mut it = a.iter_mut();
      for x in b { let Some(y) = it.next() else { break }; ... }
      // [it] is still alive, but nothing uses it
      for i in 0..2 { a[i] = 0; }
    ]}

    The last loop can only write to [a] once we ended the borrow in [it]. If we
    do so when it needs it, that is, inside of the loop, then the environments
    before and after an iteration disagree about [it], and we can't join them.

    We only do this for types which do nothing when they are dropped, so it has
    no effect at runtime. It can't make us accept a wrong program either: we
    could not use the variables afterwards. For the same reason, we don't end a
    variable if another one can hold a borrow of it, and is still used. *)
let end_before_loops (crate : crate) (f : fun_decl) : fun_decl =
  let has_loops (b : block) =
    let visitor =
      object
        inherit [_] iter_statement
        method! visit_Loop _ _ = raise Found
      end
    in
    try
      visitor#visit_block () b;
      false
    with Found -> true
  in
  match f.body with
  | StructuredBody body when has_loops body.body ->
      let type_ids names =
        let patterns = List.map NameMatcher.parse_pattern names in
        TypeDecls.values crate.type_decls
        |> List.filter_map (fun (d : type_decl) ->
               if
                 List.exists
                   (fun p -> ExtractName.match_name crate p d.item_meta.name)
                   patterns
               then Some d.def_id
               else None)
        |> TypeDeclId.Set.of_list
      in
      let options = type_ids [ "core::option::Option" ] in
      let iterators =
        type_ids
          [
            "core::slice::iter::Iter";
            "core::slice::iter::IterMut";
            "core::slice::iter::Chunks";
            "core::slice::iter::ChunksMut";
            "core::slice::iter::ChunksExact";
            "core::slice::iter::ChunksExactMut";
          ]
      in
      let is_iterator id = TypeDeclId.Set.mem id iterators in
      let has_regions (ty : ty) =
        let visitor =
          object
            inherit [_] iter_ty
            method! visit_region _ _ = raise Found
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      (* Does nothing happen when we drop a value of this type? *)
      let rec no_drop (ty : ty) =
        match ty with
        | TRef _ | TScalar _ -> true
        | TAdt { builtin = Some TTuple; generics; _ } ->
            List.for_all no_drop generics.types
        | TAdt { id; builtin = None; generics } ->
            is_iterator id
            || TypeDeclId.Set.mem id options
               && List.for_all no_drop generics.types
        | _ -> false
      in
      let rec holds_mut_borrow (ty : ty) =
        match ty with
        | TRef (_, ty, kind) -> kind = RMut || holds_mut_borrow ty
        | TAdt { id; builtin; generics } ->
            (builtin = None && is_iterator id)
            || List.exists holds_mut_borrow generics.types
        | _ -> false
      in
      let locals_of visit =
        let ids = ref LocalId.Set.empty in
        let visitor =
          object
            inherit [_] iter_statement
            method! visit_local_id _ id = ids := LocalId.Set.add id !ids
          end
        in
        visit visitor;
        !ids
      in
      let candidates =
        List.filter_map
          (fun (var : local) ->
            if
              LocalId.to_int var.index > body.locals.arg_count
              && no_drop var.local_ty
              && holds_mut_borrow var.local_ty
            then Some var.index
            else None)
          body.locals.locals
        |> LocalId.Set.of_list
      in
      let tys =
        List.fold_left
          (fun m (var : local) -> LocalId.Map.add var.index var.local_ty m)
          LocalId.Map.empty body.locals.locals
      in
      let ty_of id = LocalId.Map.find id tys in
      let rec base (p : place) =
        match p.kind with
        | PlaceLocal id -> Some id
        | PlaceProjection (p, _) -> base p
        | _ -> None
      in
      (* The variables which may hold a borrow taken from another one *)
      let holders = ref LocalId.Map.empty in
      let holders_of id =
        Option.value
          (LocalId.Map.find_opt id !holders)
          ~default:LocalId.Set.empty
      in
      let add_holder x y =
        if x <> y && has_regions (ty_of y) then
          holders :=
            LocalId.Map.add x (LocalId.Set.add y (holders_of x)) !holders
      in
      (* Can a function store a borrow behind this argument? *)
      let can_store (ty : ty) =
        match ty with
        | TRef (_, ty, _) -> has_regions ty
        | TAdt { id; builtin = None; generics } when is_iterator id ->
            List.exists has_regions generics.types
        | _ -> has_regions ty
      in
      let visitor =
        object
          inherit [_] iter_statement as super

          method! visit_Assign env p rv =
            Option.iter
              (fun y ->
                LocalId.Set.iter
                  (fun x -> add_holder x y)
                  (locals_of (fun v -> v#visit_rvalue () rv));
                match rv with
                | RvRef (q, _, _) when has_regions q.ty ->
                    Option.iter (fun x -> add_holder y x) (base q)
                | _ -> ())
              (base p);
            super#visit_Assign env p rv

          method! visit_Call env call dest u =
            let args = locals_of (fun v -> v#visit_call () call) in
            LocalId.Set.iter
              (fun x ->
                Option.iter (add_holder x) (base dest);
                LocalId.Set.iter
                  (fun y -> if can_store (ty_of y) then add_holder x y)
                  args)
              args;
            super#visit_Call env call dest u
        end
      in
      visitor#visit_block () body.body;
      let rec reach id seen =
        if LocalId.Set.mem id seen then seen
        else LocalId.Set.fold reach (holders_of id) (LocalId.Set.add id seen)
      in
      let reachable =
        LocalId.Set.fold
          (fun id m -> LocalId.Map.add id (reach id LocalId.Set.empty) m)
          candidates LocalId.Map.empty
      in
      (* The branches in a loop also have to agree on those which contain borrows
         without being references: we can't join an option which only one of the
         branches changed. Joining the references gives shorter code. *)
      let compound =
        LocalId.Set.filter
          (fun id ->
            match ty_of id with
            | TRef _ -> false
            | _ -> true)
          candidates
      in
      (* Update the statements, and compute the variables which are alive before
         them, given those alive after them, after each loop around them, and at
         the beginning of each loop around them. *)
      let union = LocalId.Set.union in
      let assigned (p : place) reads live =
        match p.kind with
        | PlaceLocal id -> union reads (LocalId.Set.remove id live)
        | _ ->
            union (union reads live) (locals_of (fun v -> v#visit_place () p))
      in
      (* End the variables which are dead before [st] *)
      let ends_before ?(among = candidates) (st : statement) live =
        LocalId.Set.filter
          (fun id -> LocalId.Set.disjoint live (LocalId.Map.find id reachable))
          among
        |> LocalId.Set.elements
        |> List.map (fun id -> { st with kind = StorageDead id })
      in
      let falls_through (b : block) =
        match List.rev b.statements with
        | { kind = Break _ | Continue _ | Return | Panic _; _ } :: _ -> false
        | _ -> true
      in
      let rec visit_block (b : block) live breaks continues =
        let live, statements =
          List.fold_right
            (fun st (live, sts) ->
              let live, st = visit_statement st live breaks continues in
              (live, st @ sts))
            b.statements (live, [])
        in
        (live, { b with statements })
      and visit_statement (st : statement) live breaks continues =
        match st.kind with
        | StorageLive id | StorageDead id -> (LocalId.Set.remove id live, [ st ])
        | Borrowck _ -> (live, [ st ])
        | Assign (p, rv) ->
            let reads = locals_of (fun v -> v#visit_rvalue () rv) in
            (assigned p reads live, [ st ])
        | Call (call, p, _) ->
            let reads = locals_of (fun v -> v#visit_call () call) in
            (assigned p reads live, [ st ])
        | Break i -> (List.nth breaks i, [ st ])
        | Continue i -> (List.nth continues i, [ st ])
        | Return -> (LocalId.Set.singleton LocalId.zero, [ st ])
        | Panic _ -> (LocalId.Set.empty, [ st ])
        | Switch (data, bs) ->
            let reads =
              locals_of (fun v ->
                  v#visit_statement () { st with kind = Switch (data, []) })
            in
            let ends =
              if breaks = [] then [] else ends_before ~among:compound st live
            in
            let live, bs =
              List.fold_left_map
                (fun acc b ->
                  let live, b = visit_block b live breaks continues in
                  let b =
                    if falls_through b then
                      { b with statements = b.statements @ ends }
                    else b
                  in
                  (union acc live, b))
                reads bs
            in
            (live, [ { st with kind = Switch (data, bs) } ])
        | Loop b ->
            let rec fixed_point start =
              let start', b' =
                visit_block b start (live :: breaks) (start :: continues)
              in
              if LocalId.Set.subset start' start then (start, b')
              else fixed_point (union start start')
            in
            let live, b = fixed_point LocalId.Set.empty in
            (live, ends_before st live @ [ { st with kind = Loop b } ])
        | _ ->
            (union live (locals_of (fun v -> v#visit_statement () st)), [ st ])
      in
      if LocalId.Set.is_empty candidates then f
      else
        let _, block = visit_block body.body LocalId.Set.empty [] [] in
        { f with body = StructuredBody { body with body = block } }
  | _ -> f

(** If all the exits of a loop end a mutable reference which comes from outside
    of the loop, end it after the loop instead:
    {[
      loop {
        if a { StorageDead(x); break 0 }            loop {
        if b { StorageDead(x); break 0 }              if a { break 0 }
        *x = 7                              ~~>       if b { break 0 }
      }                                               *x = 7
                                                    }
                                                    StorageDead(x)
    ]}

    The value behind the reference is then an output of the loop. If we end the
    reference inside, this value goes to the abstraction which contains the
    loan, and what follows the loop doesn't know the values introduced in it.

    This has no effect at runtime. We only do so if the exits don't use the
    reference afterwards, and if the value behind it contains no borrows. *)
let end_references_after_loops (_ : crate) (f : fun_decl) : fun_decl =
  match f.body with
  | StructuredBody body ->
      let has_regions (ty : ty) =
        let visitor =
          object
            inherit [_] iter_ty
            method! visit_region _ _ = raise Found
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      let references =
        List.filter_map
          (fun (var : local) ->
            match var.local_ty with
            | TRef (_, ty, RMut) when not (has_regions ty) -> Some var.index
            | _ -> None)
          body.locals.locals
        |> LocalId.Set.of_list
      in
      (* The locals that the statements at the end of a block end *)
      let rec trailing acc (ss : statement list) =
        match ss with
        | { kind = StorageDead id; _ } :: ss ->
            trailing (LocalId.Set.add id acc) ss
        | _ -> acc
      in
      (* Apply a function to the statements before each exit, in reverse order *)
      let map_exits update (b : block) =
        let visitor =
          object
            inherit [_] map_statement as super
            method! visit_Loop _ b = Loop b

            method! visit_block env b =
              let b = super#visit_block env b in
              match List.rev b.statements with
              | ({ kind = Break 0; _ } as jump) :: before ->
                  { b with statements = List.rev (jump :: update before) }
              | _ -> b
          end
        in
        visitor#visit_block () b
      in
      (* Does the loop assign one of those references itself? *)
      let assigned (b : block) =
        let ids = ref LocalId.Set.empty in
        let add (p : place) =
          match p.kind with
          | PlaceLocal id -> ids := LocalId.Set.add id !ids
          | _ -> ()
        in
        let visitor =
          object
            inherit [_] iter_statement as super

            method! visit_Assign env p rv =
              add p;
              super#visit_Assign env p rv

            method! visit_Call env call p u =
              add p;
              super#visit_Call env call p u
          end
        in
        visitor#visit_block () b;
        !ids
      in
      let update_loop (b : block) : LocalId.Set.t * block =
        let exits = ref [] in
        let _ =
          map_exits
            (fun before ->
              exits := trailing LocalId.Set.empty before :: !exits;
              before)
            b
        in
        match !exits with
        | first :: (_ :: _ as others) ->
            let common = List.fold_left LocalId.Set.inter first others in
            let uses = count_uses b in
            let moved =
              LocalId.Set.filter
                (fun id -> LocalId.Map.mem id uses)
                (LocalId.Set.inter common references)
            in
            let moved =
              if LocalId.Set.is_empty moved then moved
              else LocalId.Set.diff moved (assigned b)
            in
            let rec remove (ss : statement list) =
              match ss with
              | { kind = StorageDead id; _ } :: ss when LocalId.Set.mem id moved
                -> remove ss
              | ({ kind = StorageDead _; _ } as st) :: ss -> st :: remove ss
              | _ -> ss
            in
            if LocalId.Set.is_empty moved then (moved, b)
            else (moved, map_exits remove b)
        | _ -> (LocalId.Set.empty, b)
      in
      let visitor =
        object
          inherit [_] map_statement as super

          method! visit_block env b =
            let b = super#visit_block env b in
            let update (st : statement) =
              match st.kind with
              | Loop b ->
                  let moved, b = update_loop b in
                  { st with kind = Loop b }
                  :: List.map
                       (fun id -> { st with kind = StorageDead id })
                       (LocalId.Set.elements moved)
              | _ -> [ st ]
            in
            { b with statements = List.concat_map update b.statements }
        end
      in
      let block = visitor#visit_block () body.body in
      { f with body = StructuredBody { body with body = block } }
  | _ -> f

(** Split a structure or a tuple into a variable for each field, if only some of
    the branches of a switch move a field out of it, and if other fields are
    used afterwards:
    {[
      w = result?;                            w = result?;
      if a { v = move w.0 }                   w0 = move w.0; w1 = move w.1;
      n = move w.1                    ~~>     if a { v = move w0 }
                                              n = move w1
    ]}

    When we join the branches, we would otherwise lose the whole value: one
    branch knows all of it, and the other one only a part.

    Moving a value has no effect at runtime. We only do this for variables that
    nothing uses as a whole after we assigned them. Their type can't implement
    [Drop], because Rust doesn't allow to move a field out of such a value. *)
let split_moved_structures (crate : crate) (f : fun_decl) : fun_decl =
  match f.body with
  | StructuredBody body ->
      (* What a statement moves out of the field of a local *)
      let moved_fields (st : statement) : LocalId.Set.t =
        let ids = ref LocalId.Set.empty in
        let rec base (p : place) =
          match p.kind with
          | PlaceProjection ({ kind = PlaceLocal id; _ }, Field (None, _)) ->
              ids := LocalId.Set.add id !ids
          | PlaceProjection (p, Field (None, _)) -> base p
          | _ -> ()
        in
        let visitor =
          object
            inherit [_] iter_statement as super

            method! visit_Move env p =
              base p;
              super#visit_Move env p
          end
        in
        visitor#visit_statement () st;
        !ids
      in
      let uses (st : statement) : LocalId.Set.t =
        let ids = ref LocalId.Set.empty in
        let visitor =
          object
            inherit [_] iter_statement
            method! visit_StorageLive _ _ = ()
            method! visit_StorageDead _ _ = ()
            method! visit_Borrowck _ _ = ()
            method! visit_Drop _ _ _ _ _ = ()
            method! visit_local_id _ id = ids := LocalId.Set.add id !ids
          end
        in
        visitor#visit_statement () st;
        !ids
      in
      let found = ref LocalId.Set.empty in
      let rec find (after : LocalId.Set.t) (b : block) : unit =
        ignore
          (List.fold_right
             (fun (st : statement) after ->
               (match st.kind with
               | Switch (_, bs) ->
                   found :=
                     LocalId.Set.union !found
                       (LocalId.Set.inter (moved_fields st) after);
                   List.iter (find after) bs
               | Loop b -> find after b
               | _ -> ());
               LocalId.Set.union after (uses st))
             b.statements after)
      in
      find LocalId.Set.empty body.body;
      (* The types of the fields *)
      let fields_of (ty : ty) : ty list option =
        match ty with
        | TAdt { builtin = Some TTuple; generics; _ } -> Some generics.types
        | TAdt ({ builtin = None; _ } as r) -> (
            match TypeDecls.find_opt r.id crate.type_decls with
            | Some ({ kind = Struct fields; _ } as d) ->
                let subst =
                  Charon.Substitute.make_subst_from_generics d.generics
                    r.generics Self
                in
                Some
                  (List.map
                     (fun (f : field) ->
                       Charon.Substitute.ty_substitute subst f.field_ty)
                     fields)
            | _ -> None)
        | _ -> None
      in
      (* Remove the locals that something uses as a whole *)
      let used_whole = ref LocalId.Set.empty in
      let visitor =
        object (self)
          inherit [_] iter_statement as super
          method! visit_StorageLive _ _ = ()
          method! visit_StorageDead _ _ = ()
          method! visit_Borrowck _ _ = ()

          method! visit_Drop env p f k u =
            match p.kind with
            | PlaceLocal _ -> self#visit_block env u
            | _ -> super#visit_Drop env p f k u

          method! visit_Assign env p rv =
            (match p.kind with
            | PlaceLocal _ -> ()
            | _ -> self#visit_place env p);
            self#visit_rvalue env rv

          method! visit_Call env call p u =
            self#visit_call env call;
            (match p.kind with
            | PlaceLocal _ -> ()
            | _ -> self#visit_place env p);
            self#visit_block env u

          method! visit_place env p =
            match p.kind with
            | PlaceProjection ({ kind = PlaceLocal _; _ }, Field (None, _)) ->
                ()
            | _ -> super#visit_place env p

          method! visit_local_id _ id =
            used_whole := LocalId.Set.add id !used_whole
        end
      in
      if LocalId.Set.is_empty !found then f
      else (
        visitor#visit_block () body.body;
        let extra = ref [] in
        let _, fresh_id =
          LocalId.mk_stateful_generator_starting_at_id
            (LocalId.of_int (List.length body.locals.locals))
        in
        let split =
          List.filter_map
            (fun (var : local) ->
              if
                LocalId.to_int var.index > body.locals.arg_count
                && LocalId.Set.mem var.index !found
                && not (LocalId.Set.mem var.index !used_whole)
              then
                Option.map
                  (fun tys ->
                    let fields =
                      List.map
                        (fun ty : place ->
                          let index = fresh_id () in
                          extra :=
                            { var with index; local_ty = ty; name = None }
                            :: !extra;
                          { kind = PlaceLocal index; ty })
                        tys
                    in
                    (var.index, fields))
                  (fields_of var.local_ty)
              else None)
            body.locals.locals
          |> LocalId.Map.of_list
        in
        let fields id = LocalId.Map.find_opt id split in
        let visitor =
          object
            inherit [_] map_statement as super

            method! visit_place env p =
              match p.kind with
              | PlaceProjection ({ kind = PlaceLocal id; _ }, Field (None, fid))
                -> (
                  match fields id with
                  | Some fields -> List.nth fields (FieldId.to_int fid)
                  | None -> super#visit_place env p)
              | _ -> super#visit_place env p

            method! visit_block env b =
              let b = super#visit_block env b in
              let update (st : statement) =
                let mk kind : statement =
                  { st with kind; comments_before = [] }
                in
                match st.kind with
                | Assign (({ kind = PlaceLocal id; _ } as p), _)
                | Call (_, ({ kind = PlaceLocal id; _ } as p), _) -> (
                    match fields id with
                    | None -> [ st ]
                    | Some fields ->
                        st
                        :: List.mapi
                             (fun i (field : place) ->
                               let source : place =
                                 {
                                   kind =
                                     PlaceProjection
                                       (p, Field (None, FieldId.of_int i));
                                   ty = field.ty;
                                 }
                               in
                               mk (Assign (field, Use (Move source, NoRetag))))
                             fields)
                | StorageDead id -> (
                    match fields id with
                    | None -> [ st ]
                    | Some fields ->
                        List.filter_map
                          (fun (field : place) ->
                            match field.kind with
                            | PlaceLocal id -> Some (mk (StorageDead id))
                            | _ -> None)
                          fields
                        @ [ st ])
                | _ -> [ st ]
              in
              { b with statements = List.concat_map update b.statements }
          end
        in
        let block = visitor#visit_block () body.body in
        let locals =
          { body.locals with locals = body.locals.locals @ List.rev !extra }
        in
        { f with body = StructuredBody { body with body = block; locals } })
  | _ -> f

(** The locals that a path assigned, and didn't move since: those that all the
    paths which reach a point assigned, and those that one of them may have
    assigned. *)
type assigned = { surely : LocalId.Set.t; maybe : LocalId.Set.t }

(** How a path of the body of a label ends: see {!guard_label_exits} *)
type label_exit =
  | Falls of assigned  (** Reaches the end of the block *)
  | Leaves of assigned  (** Breaks out of the label *)
  | Stops  (** Leaves the function, or an enclosing loop *)
  | Mixed of { left : assigned; fell : assigned }
      (** Some paths leave the label (the variable tells which ones) *)

(** Resolve the labels for which {!resolve_local_labels} would duplicate too
    much code. We introduce a variable which tells whether we left the label:
    {[
      loop {                      left = false; x = 0;
        if a {                    if a { x = 1; left = true }
          x = 1;                  else { left = false };
          break 0           ~~>   if left {} else {
        } else {}                   st;
        st;                         x = 2
        x = 2;                    }
        break 0
      }
    ]}

    The environments are joined after every branching. This forgets that [x] is
    initialized when [left] is true: when all the assignments of a scalar
    variable are in the label, we give it a value before the label. As the
    compiler checked that all the paths which read this variable assign it
    first, this value is never used. If the variable is only used in the label,
    we do the same before the switch which has all the assignments. The return
    value gets one at the beginning of the function, for the same reason.

    [initialized]: does the return value already have one, from an earlier call?
    We update it.
    [always_set]: the variables which have a value on all the paths. *)
let guard_label_exits ?(initialized = ref false) ?(always_set = []) (crate : crate)
    (span : Meta.span) (body : expr_body) : expr_body =
  let extra = ref [] in
  let _, fresh_id =
    LocalId.mk_stateful_generator_starting_at_id
      (LocalId.of_int (List.length body.locals.locals))
  in
  let bool_ty = TScalar TBool in
  let fresh_local (ty : ty) : place =
    let index = fresh_id () in
    extra :=
      {
        index;
        local_ty = ty;
        name = None;
        span;
        is_mutable = true;
        borrowck_constraints = [];
        drop_flag_for = None;
      }
      :: !extra;
    { kind = PlaceLocal index; ty }
  in
  let fresh_flag () = fresh_local bool_ty in
  let mk_assign (st : statement) (p : place) (kind : constant_expr_kind)
      (ty : ty) : statement =
    let e : constant_expr = { kind; ty } in
    { st with kind = Assign (p, Use (Constant e, NoRetag)) }
  in
  (* The variables that get a variant without fields somewhere, such as [None].
     {!lower_outer_jumps} introduces some. *)
  let empty_values : rvalue LocalId.Map.t =
    let values = ref LocalId.Map.empty in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Assign env p rv =
          (match (p.kind, rv) with
          | PlaceLocal id, Aggregate (AggregatedAdt (_, Some _, None), []) ->
              values := LocalId.Map.add id rv !values
          | _ -> ());
          super#visit_Assign env p rv
      end
    in
    visitor#visit_block () body.body;
    !values
  in
  (* Count the assignments of these variables and of the scalar locals *)
  let count_assigned (b : block) : int LocalId.Map.t =
    let counts = ref LocalId.Map.empty in
    let count (p : place) =
      match p.kind with
      | PlaceLocal id
        when (match p.ty with
             | TScalar _ -> true
             | _ -> false)
             || LocalId.Map.mem id empty_values ->
          counts :=
            LocalId.Map.update id
              (fun n -> Some (Option.value n ~default:0 + 1))
              !counts
      | _ -> ()
    in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Assign env p rv =
          count p;
          super#visit_Assign env p rv

        method! visit_Call env call p u =
          count p;
          super#visit_Call env call p u
      end
    in
    visitor#visit_block () b;
    !counts
  in
  (* We update those when we introduce new assignments *)
  let total_assigned = ref (count_assigned body.body) in
  let total_uses = ref (count_uses body.body) in
  let is_input id =
    id <> LocalId.zero && LocalId.to_int id <= body.locals.arg_count
  in
  let default (ty : ty) : constant_expr_kind option =
    match ty with
    | TScalar TBool -> Some (CBool false)
    | TScalar (TInteger (Unsigned ty)) ->
        Some (CInteger (UnsignedInteger (ty, Z.zero)))
    | TScalar (TInteger (Signed ty)) ->
        Some (CInteger (SignedInteger (ty, Z.zero)))
    | _ -> None
  in
  (* The variables which are only used in the label. A [return] uses the return
     value, without mentioning it. *)
  let compute_inner (b : block) : LocalId.Set.t =
    LocalId.Set.of_list
      (List.filter_map
         (fun (id, n) ->
           if id <> LocalId.zero && LocalId.Map.find_opt id !total_uses = Some n
           then Some id
           else None)
         (LocalId.Map.bindings (count_uses b)))
  in
  (* Build some value of a type and assign it to a place, if this is simple:
     [Ok(())], [None], etc. *)
  let rec assign_some_value (depth : int) (p : place) : statement list option =
    let mk kind : statement =
      { span; statement_id = StatementId.zero; kind; comments_before = [] }
    in
    let aggregate r variant (tys : ty list) =
      let fields =
        List.map
          (fun ty ->
            let field = fresh_local ty in
            Option.map
              (fun sts -> (field, sts))
              (assign_some_value (depth - 1) field))
          tys
      in
      if List.mem None fields then None
      else
        let fields = List.map Option.get fields in
        Some
          (List.concat_map snd fields
          @ [
              mk
                (Assign
                   ( p,
                     Aggregate
                       ( AggregatedAdt (r, variant, None),
                         List.map (fun (field, _) -> Move field) fields ) ));
            ])
    in
    match (default p.ty, p.ty) with
    | Some kind, _ ->
        Some [ mk (Assign (p, Use (Constant { kind; ty = p.ty }, NoRetag))) ]
    | None, TAdt ({ builtin = Some TTuple; _ } as r) when depth > 0 ->
        aggregate r None r.generics.types
    | None, TAdt ({ builtin = None; _ } as r) when depth > 0 -> (
        match TypeDecls.find_opt r.id crate.type_decls with
        | Some ({ kind = Enum variants; _ } as d) ->
            let subst =
              Charon.Substitute.make_subst_from_generics d.generics r.generics
                Self
            in
            List.mapi (fun i v -> (VariantId.of_int i, v)) variants
            |> List.stable_sort (fun (_, (v : variant)) (_, (v' : variant)) ->
                   compare (List.length v.fields) (List.length v'.fields))
            |> List.find_map (fun (i, (v : variant)) ->
                   aggregate r (Some i)
                     (List.map
                        (fun (f : field) ->
                          Charon.Substitute.ty_substitute subst f.field_ty)
                        v.fields))
        | _ -> None)
    | _ -> None
  in
  (* A path can end the lifetime of a variable that the other paths still use.
     The end of a lifetime has no effect at runtime (the value was moved or
     dropped before, or doesn't need this), other than forgetting the value, and
     the interpreter ends the loans if it needs to. We remove the end of the
     lifetimes, and use [end_after_last_use] below for the variables which are
     only used in the label. *)
  let keep_live (inner : LocalId.Set.t) (b : block) : block * LocalId.Set.t =
    let dead = ref LocalId.Set.empty in
    let visitor =
      object
        inherit [_] map_statement

        method! visit_StorageLive _ id =
          match List.nth_opt body.locals.locals (LocalId.to_int id) with
          | Some { local_ty = TScalar _; _ } when not (LocalId.Set.mem id inner)
            -> Nop
          | _ -> StorageLive id

        method! visit_StorageDead _ id =
          if LocalId.Set.mem id inner then dead := LocalId.Set.add id !dead;
          Nop
      end
    in
    let b = visitor#visit_block () b in
    (b, !dead)
  in
  let default_value (id : local_id) (ty : ty) : rvalue option =
    match default ty with
    | Some kind -> Some (Use (Constant { kind; ty }, NoRetag))
    | None -> LocalId.Map.find_opt id empty_values
  in
  let initialize (keep : local_id -> bool) (st : statement) (b : block) :
      statement list =
    List.filter_map
      (fun (id, n) ->
        if
          (* This excludes the flags we introduced for the inner labels *)
          LocalId.Map.find_opt id !total_assigned = Some n
          && (not (is_input id))
          && keep id
        then
          let var = List.nth body.locals.locals (LocalId.to_int id) in
          let value = default_value id var.local_ty in
          Option.map
            (fun value ->
              total_assigned := LocalId.Map.add id (n + 1) !total_assigned;
              total_uses :=
                LocalId.Map.update id (Option.map (fun n -> n + 1)) !total_uses;
              {
                st with
                kind =
                  Assign ({ kind = PlaceLocal id; ty = var.local_ty }, value);
              })
            value
        else None)
      (LocalId.Map.bindings (count_assigned b))
  in

  (* Does a statement assign the return value? *)
  let assigns_return (st : statement) : bool =
    let check (p : place) =
      if p.kind = PlaceLocal LocalId.zero then raise Found
    in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Assign env p rv =
          check p;
          super#visit_Assign env p rv

        method! visit_Call env call p u =
          check p;
          super#visit_Call env call p u
      end
    in
    try
      visitor#visit_statement () st;
      false
    with Found -> true
  in
  (* Did we introduce a join after which some paths have a return value? *)
  let forgets_return = ref false in

  let ret : place =
    let ret = List.hd body.locals.locals in
    { kind = PlaceLocal ret.index; ty = ret.local_ty }
  in
  let find_enum name : (VariantId.id list * type_decl) option =
    let pattern = NameMatcher.parse_pattern name in
    TypeDecls.values crate.type_decls
    |> List.find_map (fun (d : type_decl) ->
           match d.kind with
           | Enum variants
             when ExtractName.match_name crate pattern d.item_meta.name ->
               Some (List.mapi (fun i _ -> VariantId.of_int i) variants, d)
           | _ -> None)
  in
  let enum_ty (d : type_decl) types : type_decl_ref =
    {
      id = d.def_id;
      generics = { empty_generic_args with types };
      builtin = None;
    }
  in
  let option = lazy (find_enum "core::option::Option") in
  let result = lazy (find_enum "core::result::Result") in
  (* Can we build some value of the type of the return value? *)
  let has_some_return = lazy (assign_some_value 3 ret <> None) in
  let local_ty (id : local_id) : ty =
    match List.nth_opt body.locals.locals (LocalId.to_int id) with
    | Some var -> var.local_ty
    | None ->
        (List.find (fun (var : local) -> var.index = id) !extra).local_ty
  in
  (* The number of times each local is assigned (as a whole) *)
  let assignments (b : block) : int LocalId.Map.t =
    let counts = ref LocalId.Map.empty in
    let count (p : place) =
      match p.kind with
      | PlaceLocal id ->
          counts :=
            LocalId.Map.update id
              (fun n -> Some (Option.value n ~default:0 + 1))
              !counts
      | _ -> ()
    in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Assign env p rv =
          count p;
          super#visit_Assign env p rv

        method! visit_Call env call p u =
          count p;
          super#visit_Call env call p u
      end
    in
    visitor#visit_block () b;
    !counts
  in
  let all_assignments = ref (assignments body.body) in
  (* The number of uses of the locals, except the drops: we can drop a variable
     without a value *)
  let real_uses (b : block) : int LocalId.Map.t =
    count_uses
      {
        b with
        statements =
          (map_statement
             (fun (st : statement) ->
               match st.kind with
               | Drop _ -> []
               | _ -> [ st ])
             b)
            .statements;
      }
  in
  let all_uses = ref (real_uses body.body) in
  let no_locals = { surely = LocalId.Set.empty; maybe = LocalId.Set.empty } in
  let both a b =
    {
      surely = LocalId.Set.inter a.surely b.surely;
      maybe = LocalId.Set.union a.maybe b.maybe;
    }
  in
  (* After a join, a variable only has a value if all the paths assigned it *)
  let joined a = { a with maybe = a.surely } in
  (* The effect of a statement which isn't a switch *)
  let rec update_assigned (a : assigned) (st : statement) : assigned =
    let moved = ref LocalId.Set.empty in
    let rec root (p : place) =
      match p.kind with
      | PlaceLocal id -> Some id
      | PlaceProjection (_, Deref) | PlaceGlobal _ -> None
      | PlaceProjection (p, _) -> root p
    in
    let visitor =
      object
        inherit [_] iter_statement

        method! visit_Move _ p =
          match root p with
          | Some id -> moved := LocalId.Set.add id !moved
          | None -> ()
      end
    in
    visitor#visit_statement () st;
    let a = { a with surely = LocalId.Set.diff a.surely !moved } in
    match st.kind with
    | Assign ({ kind = PlaceLocal id; _ }, _)
    | Call (_, { kind = PlaceLocal id; _ }, _) ->
        {
          surely = LocalId.Set.add id a.surely;
          maybe =
            LocalId.Set.add id (LocalId.Set.diff a.maybe !moved);
        }
    | Loop b -> (
        (* We join the environments at the exits of the loop *)
        let exits = ref [] in
        let entry = { a with maybe = LocalId.Set.diff a.maybe !moved } in
        ignore (assigned_at_exits exits 0 entry b.statements);
        match !exits with
        | [] -> entry
        | a :: l -> joined (List.fold_left both a l))
    | _ -> { a with maybe = LocalId.Set.diff a.maybe !moved }
  (* [exits]: the state at the exits of an actual loop, which is around [depth]
     other loops. Return the state at the end of the statements, if we can reach
     it. *)
  and assigned_at_exits (exits : assigned list ref) (depth : int) (a : assigned)
      (ss : statement list) : assigned option =
    match ss with
    | [] -> Some a
    | st :: rest -> (
        let continue_with a = assigned_at_exits exits depth a rest in
        match st.kind with
        | Break i ->
            if i = depth then exits := a :: !exits;
            None
        | Continue _ | Return | Panic _ | UndefinedBehavior | UnwindResume
        | UnwindTerminate _ -> None
        | Switch (_, bs) -> (
            let ends =
              List.filter_map
                (fun b -> assigned_at_exits exits depth a b.statements)
                bs
            in
            match ends with
            | [] -> None
            | a :: l -> continue_with (joined (List.fold_left both a l)))
        | Loop b ->
            (* It can also leave the outer loops *)
            ignore (assigned_at_exits exits (depth + 1) a b.statements);
            continue_with (update_assigned a st)
        | _ -> continue_with (update_assigned a st))
  in

  (* Resolve a label. We raise [Unresolved_label] if there are jumps we do not
     support.

     After a join, we don't know anymore that a variable is initialized if only
     the paths which leave the label assigned it (or only the others). This
     matters for the return value and for the variables that we use after the
     test: for those, the flag is an option instead of a boolean, which contains
     their values. If both sides have such variables, we use a [Result]. *)
  let resolve (label : statement) (b : block) : statement list =
    let label_body = b in
    let start_uses = !total_uses and start_assigned = !total_assigned in
    let flag = lazy (fresh_flag ()) in
    (* We only choose between the boolean and the option when we reach the test:
       until then, we assign to the flag the index of the information that we
       need. *)
    let infos = ref [ None ] in
    let code (st : statement) info =
      let n = List.length !infos in
      infos := !infos @ [ info ];
      mk_assign st (Lazy.force flag)
        (CInteger (UnsignedInteger (Usize, Z.of_int n)))
        bool_ty
    in
    let set (st : statement) (assigned : assigned) (left : bool) =
      code st (Some (left, assigned))
    in
    (* A value for the paths which don't use the flag *)
    let any_value (st : statement) = code st None in
    (* The assignments of the flag for which we didn't choose yet *)
    let map_codes
        (f : statement -> (bool * assigned) option -> statement list)
        (ss : statement list) : statement list =
      if not (Lazy.is_val flag) then ss
      else
        map_statement
          (fun (st : statement) ->
            match st.kind with
            | Assign
                ( { kind; _ },
                  Use
                    ( Constant
                        {
                          kind = CInteger (UnsignedInteger (Usize, n));
                          ty = TScalar TBool;
                        },
                      _ ) )
              when kind = (Lazy.force flag).kind ->
                f st (List.nth !infos (Z.to_int n))
            | _ -> [ st ])
          { span; block_id = BlockId.zero; statements = ss }
        |> fun b -> b.statements
    in
    let use_bool =
      map_codes (fun st info ->
          let left =
            match info with
            | Some (left, _) -> left
            | None -> false
          in
          [ mk_assign st (Lazy.force flag) (CBool left) bool_ty ])
    in
    let used_outside =
      let uses = real_uses b in
      fun id ->
        id = LocalId.zero
        || Option.value (LocalId.Map.find_opt id !all_uses) ~default:0
           > Option.value (LocalId.Map.find_opt id uses) ~default:0
    in
    let carried = ref LocalId.Set.empty in
    (* Choose how to represent the flag for a test.

       [ss]: the statements before the test
       [used_later]: the locals used after it if we don't leave the label

       If we use an option, return what it contains if we left the label, and
       otherwise. *)
    let choose (ss : statement list) (used_later : LocalId.Set.t) =
      let codes = ref [] in
      ignore
        (map_codes
           (fun st info ->
             codes := info :: !codes;
             [ st ])
           ss);
      let side left =
        List.filter_map
          (function
            | Some (left', assigned) when left = left' -> Some assigned
            | _ -> None)
          !codes
      in
      let summary = function
        | [] -> no_locals
        | a :: l -> List.fold_left both a l
      in
      let left = summary (side true) and fell = summary (side false) in
      let assigned_here = assignments label_body in
      let scalars_here = count_assigned label_body in
      (* Does [initialize] give it a value? Then we can do without the option.
         But if we use one, we also put these variables there: this way we still
         know their values after the test. *)
      let has_default id =
        match (local_ty id, LocalId.Map.find_opt id start_assigned) with
        | _, Some n -> LocalId.Map.find_opt id scalars_here = Some n
        | TScalar _, None -> true
        | _, None -> false
      in
      let can_carry id =
        (not (is_input id))
        && (not (List.mem id always_set))
        &&
        if id = LocalId.zero then not (Lazy.force has_some_return)
        else
          (* If it is assigned somewhere else, then it could have a value before
             the label. This isn't the case for the variables that are not
             mutable, and for those that we introduce for the exits of loops and
             labels. *)
          LocalId.Map.find_opt id !all_assignments
          = LocalId.Map.find_opt id assigned_here
          || LocalId.Map.mem id !total_assigned
             && (List.nth body.locals.locals (LocalId.to_int id)).name = None
          || LocalId.to_int id >= List.length body.locals.locals
          || not (List.nth body.locals.locals (LocalId.to_int id)).is_mutable
      in
      let only a b used =
        LocalId.Set.elements
          (LocalId.Set.filter
             (fun id -> can_carry id && used id)
             (LocalId.Set.diff a.surely b.maybe))
      in
      let of_left = only left fell used_outside in
      let of_rest =
        only fell left (fun id ->
            used_outside id || LocalId.Set.mem id used_later)
      in
      let of_left, of_rest =
        if List.for_all has_default (of_left @ of_rest) then ([], [])
        else (of_left, of_rest)
      in
      let ty ids =
        match List.map local_ty ids with
        | [ ty ] -> ty
        | tys -> mk_tuple_ty tys
      in
      let choice =
        match
          (of_left, of_rest, Lazy.force option, Lazy.force result)
        with
        | [], [], _, _ -> None
        | _ :: _, _ :: _, _, Some ([ ok; err ], d) ->
            let r = enum_ty d [ ty of_left; ty of_rest ] in
            Some (r, (ok, of_left), (err, of_rest), None)
        | _ :: _, _, Some ([ none; some ], d), _ ->
            let r = enum_ty d [ ty of_left ] in
            Some (r, (some, of_left), (none, []), Some none)
        | [], _ :: _, Some ([ none; some ], d), _ ->
            let r = enum_ty d [ ty of_rest ] in
            Some (r, (none, []), (some, of_rest), Some none)
        | _ -> None
      in
      Option.map
        (fun (r, left, rest, any) ->
          carried :=
            LocalId.Set.union !carried
              (LocalId.Set.of_list (snd left @ snd rest));
          (r, left, rest, any, fresh_local (TAdt r)))
        choice
    in
    let local id : place = { kind = PlaceLocal id; ty = local_ty id } in
    let apply_choice choice (ss : statement list) : statement list =
      match choice with
      | None -> use_bool ss
      | Some (r, left, rest, any, flag) ->
          map_codes
            (fun st info ->
              let mk kind = { st with kind } in
              let build variant args =
                mk
                  (Assign
                     ( flag,
                       Aggregate (AggregatedAdt (r, Some variant, None), args)
                     ))
              in
              match (info, any) with
              | None, None -> []
              | None, Some any -> [ build any [] ]
              | Some (is_left, _), _ -> (
                  let variant, ids = if is_left then left else rest in
                  match ids with
                  | [] -> [ build variant [] ]
                  | [ id ] -> [ build variant [ Move (local id) ] ]
                  | _ ->
                      let ty = mk_tuple_ty (List.map local_ty ids) in
                      let tuple = fresh_local ty in
                      let r =
                        match ty with
                        | TAdt r -> r
                        | _ -> raise Unresolved_label
                      in
                      let fields = List.map (fun id -> Move (local id)) ids in
                      [
                        mk
                          (Assign
                             ( tuple,
                               Aggregate (AggregatedAdt (r, None, None), fields)
                             ));
                        build variant [ Move tuple ];
                      ]))
            ss
    in
    (* The statements at the beginning of a path after the test of the flag *)
    let restore choice (st : statement) (is_left : bool) : statement list =
      match choice with
      | None -> []
      | Some (_, left, rest, _, flag) ->
          let variant, ids = if is_left then left else rest in
          let payload ty : place =
            {
              kind = PlaceProjection (flag, Field (Some variant, FieldId.zero));
              ty;
            }
          in
          let count_new id =
            total_assigned :=
              LocalId.Map.update id
                (Option.map (fun n -> n + 1))
                !total_assigned
          in
          let set id value =
            count_new id;
            {
              st with
              kind = Assign (local id, Use (Move value, NoRetag));
            }
          in
          (* The other paths moved the variables that they put in the flag. If we
             gave some of these variables a value before the label, they must
             still have one: see {!initialize}. *)
          let reset =
            List.filter_map
              (fun id ->
                if LocalId.Map.mem id !total_assigned then
                  Option.map
                    (fun value ->
                      count_new id;
                      { st with kind = Assign (local id, value) })
                    (default_value id (local_ty id))
                else None)
              (snd (if is_left then rest else left))
          in
          reset
          @
          (match ids with
          | [] -> []
          | [ id ] -> [ set id (payload (local_ty id)) ]
          | _ ->
              let p = payload (mk_tuple_ty (List.map local_ty ids)) in
              List.mapi
                (fun i id ->
                  set id
                    {
                      kind = PlaceProjection (p, Field (None, FieldId.of_int i));
                      ty = local_ty id;
                    })
                ids)
    in
    let add (st : statement) ((b, exit) : block * label_exit) : block =
      match exit with
      | Falls assigned ->
          { b with statements = b.statements @ [ set st assigned false ] }
      | Leaves assigned ->
          { b with statements = b.statements @ [ set st assigned true ] }
      | Stops | Mixed _ -> b
    in
    let merge (exits : label_exit list) : label_exit =
      List.fold_left
        (fun e0 e1 ->
          match (e0, e1) with
          | Stops, e | e, Stops -> e
          | Falls a, Falls b -> Falls (both a b)
          | Leaves a, Leaves b -> Leaves (both a b)
          | _ ->
              let assigned = function
                | Falls fell -> (None, Some fell)
                | Leaves left -> (Some left, None)
                | Mixed { left; fell } -> (Some left, Some fell)
                | Stops -> (None, None)
              in
              let merge a b =
                match (a, b) with
                | Some a, Some b -> both a b
                | Some a, None | None, Some a -> a
                | None, None -> no_locals
              in
              let l0, f0 = assigned e0 and l1, f1 = assigned e1 in
              Mixed { left = merge l0 l1; fell = merge f0 f1 })
        Stops exits
    in
    let is_mixed = function
      | Mixed _ -> true
      | _ -> false
    in
    (* Does a path jump to an enclosing loop or label? *)
    let jumps_out (b : block) : bool =
      let check depth i = if i >= depth then raise Found in
      let visitor =
        object
          inherit [_] iter_statement as super
          method! visit_Loop depth b = super#visit_Loop (depth + 1) b
          method! visit_Break = check
          method! visit_Continue = check
        end
      in
      try
        visitor#visit_block 0 b;
        false
      with Found -> true
    in
    (* Can a path reach the end of the block? *)
    let rec continues (b : block) : bool =
      List.for_all
        (fun (st : statement) ->
          match st.kind with
          | Break _
          | Continue _
          | Return
          | Panic _
          | UnwindResume
          | UnwindTerminate _
          | UndefinedBehavior -> false
          | Switch (_, bs) -> List.exists continues bs
          | _ -> true)
        b.statements
    in
    (* If all the branches but one leave the block: the index of this branch *)
    let single_continuing_branch (bs : block list) : int option =
      match List.filter snd (List.mapi (fun i b -> (i, continues b)) bs) with
      | [ (i, _) ] when List.length bs > 1 -> Some i
      | _ -> None
    in
    (* [later]: the locals used in the label after these statements *)
    let rec visit inner ~later assigned (b : block) : block * label_exit =
      let statements, exit = visit_list inner ~later assigned b.statements in
      ({ b with statements }, exit)
    and visit_list inner ~later assigned (ss : statement list) :
        statement list * label_exit =
      let visit = visit inner in
      match ss with
      | [] -> ([], Falls assigned)
      | st :: rest -> (
          let keep () =
            let rest, exit =
              visit_list inner ~later (update_assigned assigned st) rest
            in
            (st :: rest, exit)
          in
          match st.kind with
          | Break 0 -> ([], Leaves assigned)
          | Break i -> ([ { st with kind = Break (i - 1) } ], Stops)
          | Continue i ->
              if i = 0 then raise Unresolved_label;
              ([ { st with kind = Continue (i - 1) } ], Stops)
          | Return
          | Panic _
          | UnwindResume
          | UnwindTerminate _
          | UndefinedBehavior -> ([ st ], Stops)
          | InlineAsm _ -> raise Unresolved_label
          | Loop body ->
              (* This is an actual loop, or a label we could not resolve *)
              let check depth i = if i > depth then raise Unresolved_label in
              let visitor =
                object
                  inherit [_] iter_statement as super
                  method! visit_Loop depth b = super#visit_Loop (depth + 1) b
                  method! visit_Break = check
                  method! visit_Continue = check
                end
              in
              visitor#visit_block 0 body;
              keep ()
          | Switch (data, bs)
            when rest <> [] && Option.is_some (single_continuing_branch bs) ->
              (* The rest only runs after this branch: we move it there. This
                 way we do not join the environments in between, and the rest
                 knows which branch was taken. *)
              let i = Option.get (single_continuing_branch bs) in
              let bs =
                List.mapi
                  (fun j (b : block) ->
                    visit ~later assigned
                      (if i = j then { b with statements = b.statements @ rest }
                       else b))
                  bs
              in
              let exit = merge (List.map snd bs) in
              let bs =
                if is_mixed exit then List.map (add st) bs else List.map fst bs
              in
              ([ { st with kind = Switch (data, bs) } ], exit)
          | Switch (data, bs) -> (
              let used_in_rest =
                LocalId.Set.of_list
                  (List.map fst
                     (LocalId.Map.bindings
                        (real_uses { b with statements = rest })))
              in
              let later' = LocalId.Set.union later used_in_rest in
              let bs = List.map (visit ~later:later' assigned) bs in
              let exit = merge (List.map snd bs) in
              match exit with
              | Falls assigned ->
                  let assigned = joined assigned in
                  let rest, exit = visit_list inner ~later assigned rest in
                  ( { st with kind = Switch (data, List.map fst bs) } :: rest,
                    exit )
              | Leaves _ | Stops ->
                  ([ { st with kind = Switch (data, List.map fst bs) } ], exit)
              | Mixed { left = left_assigned; fell = rest_assigned } ->
                  (* If we resolve the enclosing label as well, the paths which
                     jump there reach the test of our flag's block. They do not
                     use the flag, but the join needs a value. *)
                  let init_for bs =
                    if List.exists (fun (b, _) -> jumps_out b) bs then
                      [ any_value st ]
                    else []
                  in
                  let init = init_for bs in
                  let st0 =
                    { st with kind = Switch (data, List.map (add st) bs) }
                  in
                  (* There is no test if nothing follows *)
                  let tested = rest <> [] in
                  let choice = if tested then choose [ st0 ] later' else None in
                  (* The variables which have a value after the test *)
                  let after_test is_left =
                    let ids =
                      match choice with
                      | Some (_, (_, left), (_, rest), _, _) ->
                          if is_left then left else rest
                      | None -> []
                    in
                    joined
                      {
                        no_locals with
                        surely =
                          LocalId.Set.union
                            (LocalId.Set.inter left_assigned.surely
                               rest_assigned.surely)
                            (LocalId.Set.of_list ids);
                      }
                  in
                  let carries_return =
                    match choice with
                    | Some (_, (_, left), (_, rest), _, _) ->
                        List.mem LocalId.zero (left @ rest)
                    | None -> false
                  in
                  if
                    (not carries_return)
                    && List.exists
                         (fun ((b : block), _) ->
                           List.exists assigns_return b.statements)
                         bs
                  then forgets_return := true;
                  let init =
                    let used =
                      count_uses { b with span = st.span; statements = rest }
                    in
                    initialize
                      (fun id ->
                        LocalId.Set.mem id inner && LocalId.Map.mem id used)
                      st
                      { b with span = st.span; statements = [ st0 ] }
                    @ init
                  in
                  let rest =
                    visit ~later
                      (if tested then after_test false else rest_assigned)
                      { b with span = st.span; statements = rest }
                  in
                  if not tested then
                    ( init @ [ st0 ],
                      Mixed { left = left_assigned; fell = rest_assigned } )
                  else
                    let before = apply_choice choice (init @ [ st0 ]) in
                    let restore = restore choice st in
                    let left =
                      ( { b with span = st.span; statements = restore true },
                        Leaves (after_test true) )
                    in
                    let exit = merge [ snd left; snd rest ] in
                    let if_left : switch_data =
                      let flag, scrutinee, left, not_left =
                        match choice with
                        | None ->
                            let flag = Lazy.force flag in
                            ( flag,
                              SwitchValue (Move flag),
                              CBool true,
                              CBool false )
                        | Some (r, (left, _), (rest, _), _, flag) ->
                            ( flag,
                              SwitchDiscriminant flag,
                              CDiscriminant (r, left),
                              CDiscriminant (r, rest) )
                      in
                      let branch kind i : constant_expr * branch_id =
                        ({ kind; ty = flag.ty }, BranchId.of_int i)
                      in
                      {
                        scrutinee;
                        branches = [ branch left 0; branch not_left 1 ];
                        fallback = None;
                      }
                    in
                    (* The test consumed the flag, which still has the same
                       value. If some paths jump further out, then later joins
                       need this value: they mix these paths with those which
                       use the flag. *)
                    let init' = init_for [ rest ] in
                    let left, rest =
                      if is_mixed exit || init' <> [] then
                        ( add st left,
                          if is_mixed exit then add st rest else fst rest )
                      else (fst left, fst rest)
                    in
                    let bs =
                      [
                        left;
                        {
                          rest with
                          statements =
                            restore false @ init' @ rest.statements;
                        };
                      ]
                    in
                    ( before @ [ { st with kind = Switch (if_left, bs) } ],
                      exit ))
          | _ -> keep ())
    in
    let inner = compute_inner b in
    let b, dead = keep_live inner b in
    let b, exit = visit inner ~later:LocalId.Set.empty no_locals b in
    let b = { b with statements = use_bool b.statements } in
    match exit with
    | Leaves _ | Stops ->
        (* We may have removed statements that no path reaches *)
        let before = count_assigned label_body and after = count_assigned b in
        total_assigned :=
          LocalId.Map.mapi
            (fun id n ->
              let count m =
                Option.value (LocalId.Map.find_opt id m) ~default:0
              in
              if LocalId.Map.mem id before then n - count before + count after
              else count !total_assigned)
            start_assigned;
        let init =
          initialize (fun id -> not (LocalId.Set.mem id inner)) label b
        in
        (* This is only important for the references to mutable borrows, that the
           guards of a match use: it is not possible to join a loan of a mutable
           borrow. For the others, waiting makes the joins simpler. *)
        let early, late =
          LocalId.Set.partition
            (fun id ->
              match
                (List.nth body.locals.locals (LocalId.to_int id)).local_ty
              with
              | TRef (_, TRef (_, _, RMut), _) -> true
              | _ -> false)
            dead
        in
        let statements =
          init @ (end_after_last_use early b).statements
          @ List.map
              (fun id -> { label with kind = StorageDead id })
              (LocalId.Set.elements late)
        in
        (* Count the uses that we added *)
        let b' = { b with statements } in
        let update ?start counts total =
          (* {!initialize} already counted some of them *)
          let start = Option.value start ~default:!total in
          let before = counts label_body and after = counts b' in
          let count m id = Option.value (LocalId.Map.find_opt id m) ~default:0 in
          LocalId.Set.iter
            (fun id ->
              total :=
                LocalId.Map.add id
                  (count start id + count after id - count before id)
                  !total)
            !carried
        in
        update ~start:start_uses count_uses total_uses;
        update real_uses all_uses;
        update assignments all_assignments;
        statements
    | Falls _ | Mixed _ -> raise Unresolved_label
  in
  let rec visit_block (b : block) : block =
    { b with statements = List.concat_map visit_statement b.statements }
  and visit_statement (st : statement) : statement list =
    match st.kind with
    | Loop body when is_label body -> (
        let body = visit_block body in
        let assigned = !total_assigned and uses = !total_uses in
        try resolve st body
        with Unresolved_label ->
          total_assigned := assigned;
          total_uses := uses;
          [ { st with kind = Loop body } ])
    | Loop body -> [ { st with kind = Loop (visit_block body) } ]
    | Switch (data, bs) ->
        [ { st with kind = Switch (data, List.map visit_block bs) } ]
    | _ -> [ st ]
  in
  let block = visit_block body.body in
  let block =
    let ty = (List.hd body.locals.locals).local_ty in
    let rec insert init (ss : statement list) =
      match ss with
      | ({ kind = StorageLive _; _ } as st) :: ss -> st :: insert init ss
      | _ -> init @ ss
    in
    match (!forgets_return || !initialized, ty) with
    | false, _ | _, TScalar _ -> block
    | true, _ -> (
        let init () =
          assign_some_value 3 { kind = PlaceLocal LocalId.zero; ty }
        in
        match init () with
        | None -> block
        | Some first ->
            (* The same after we moved the value, for instance into the result
               of a loop: see {!lower_outer_jumps} *)
            let rec is_assigned (ss : statement list) =
              match ss with
              | { kind = Assign ({ kind = PlaceLocal id; _ }, _); _ } :: ss ->
                  id = LocalId.zero || is_assigned ss
              | { kind = Nop | StorageLive _ | StorageDead _; _ } :: ss ->
                  is_assigned ss
              | _ -> false
            in
            let visitor =
              object
                inherit [_] map_statement as super

                method! visit_block env b =
                  let b = super#visit_block env b in
                  let rec update (ss : statement list) =
                    match ss with
                    | ({
                         kind =
                           Assign
                             ( _,
                               ( Use (Move { kind = PlaceLocal id; _ }, _)
                               | Aggregate
                                   (_, [ Move { kind = PlaceLocal id; _ } ]) )
                             );
                         _;
                       } as st)
                      :: ss
                      when id = LocalId.zero && not (is_assigned ss) ->
                        (st :: Option.value (init ()) ~default:[]) @ update ss
                    | st :: ss -> st :: update ss
                    | [] -> []
                  in
                  { b with statements = update b.statements }
              end
            in
            let block = visitor#visit_block () block in
            if !initialized then block
            else (
              initialized := true;
              { block with statements = insert first block.statements }))
  in
  {
    body with
    body = block;
    locals = { body.locals with locals = body.locals.locals @ List.rev !extra };
  }

(** Resolve the [loop]s which Charon uses as labels with
    [--no-code-duplication]: see [resolve_labels].

    We leave the body unchanged if it becomes too large. *)
(** Remove the statements that no path reaches, the labels to which nothing jumps
    or only one jump does, and those whose jumps only lead to another jump:
    {[
      loop { if e { break 0 } else { st; break 1 } }       if e { break 2 } else {
      break 2                                        ~~>     st; break 0 }
    ]}
    The labels which lead to the code that unwinds, which we ignore, become
    useless for instance. *)
let simplify_labels (body : block) : block =
  (* Is there a [break] out of the enclosing loop? *)
  let has_break (b : block) : bool =
    let visitor =
      object
        inherit [_] iter_statement as super
        method! visit_Loop d b = super#visit_Loop (d + 1) b
        method! visit_Break d i = if i = d then raise Found
      end
    in
    try
      visitor#visit_block 0 b;
      false
    with Found -> true
  in
  (* Remove the label around a block, and replace the jumps to it *)
  let inline (jump : statement option) (b : block) : statement list =
    let visitor =
      object
        inherit [_] map_statement as super
        method! visit_Loop d b = super#visit_Loop (d + 1) b

        method! visit_Break d i =
          if i < d then Break i
          else if i > d then Break (i - 1)
          else
            match Option.map (fun (st : statement) -> st.kind) jump with
            | Some (Break k) -> Break (d + k)
            | Some (Continue k) -> Continue (d + k)
            | Some kind -> kind
            | None -> raise (Failure "Unreachable")

        method! visit_Continue d i = Continue (if i >= d then i - 1 else i)
      end
    in
    (visitor#visit_block 0 b).statements
  in
  (* The number of jumps to the label around a block. Large if a loop contains one
     of them. *)
  let count_breaks (b : block) : int =
    let count = ref 0 in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Loop (d, n) b =
          super#visit_Loop (d + 1, if is_label b then n else 1000) b

        method! visit_Break (d, n) i = if i = d then count := !count + n
      end
    in
    visitor#visit_block (0, 1) b;
    !count
  in
  (* Remove the label around a block, and replace the only jump to it with the
     statements after the label *)
  let inline_once (rest : statement list) (b : block) : statement list =
    let shift n =
      let visitor =
        object
          inherit [_] map_statement as super
          method! visit_Loop d b = super#visit_Loop (d + 1) b
          method! visit_Break d i = Break (if i >= d then i + n else i)
          method! visit_Continue d i = Continue (if i >= d then i + n else i)
        end
      in
      List.map (visitor#visit_statement 0) rest
    in
    let rec visit d (b : block) : block =
      let visit_statement (st : statement) : statement list =
        match st.kind with
        | Break i when i = d -> shift d
        | Break i when i > d -> [ { st with kind = Break (i - 1) } ]
        | Continue i when i >= d -> [ { st with kind = Continue (i - 1) } ]
        | Loop b -> [ { st with kind = Loop (visit (d + 1) b) } ]
        | Switch (data, bs) ->
            [ { st with kind = Switch (data, List.map (visit d) bs) } ]
        | _ -> [ st ]
      in
      { b with statements = List.concat_map visit_statement b.statements }
    in
    (visit 0 b).statements
  in
  (* Return the statements and whether we can reach their end *)
  let rec simplify (ss : statement list) : statement list * bool =
    match ss with
    | [] -> ([], true)
    | st :: rest -> (
        let continue_with st =
          let rest, falls = simplify rest in
          (st :: rest, falls)
        in
        match st.kind with
        | Break _ | Continue _ | Return | Panic _ | UndefinedBehavior
        | UnwindResume | UnwindTerminate _ -> ([ st ], false)
        | Switch (data, bs) ->
            let bs, falls = List.split (List.map simplify_block bs) in
            let st = { st with kind = Switch (data, bs) } in
            if List.mem true falls then continue_with st else ([ st ], false)
        | Loop b -> (
            let label = is_label b in
            let b, falls = simplify_block b in
            let st = { st with kind = Loop b } in
            if (not label) || falls then
              if has_break b then continue_with st else ([ st ], false)
            else if not (has_break b) then (inline None b, false)
            else
              match simplify rest with
              | [ jump ], false
                when match jump.kind with
                     | Switch _ | Loop _ -> false
                     | _ -> true -> (inline (Some jump) b, false)
              | rest, false when count_breaks b = 1 -> (inline_once rest b, false)
              | rest, falls -> (st :: rest, falls))
        | _ -> continue_with st)
  and simplify_block (b : block) : block * bool =
    let statements, falls = simplify b.statements in
    ({ b with statements }, falls)
  in
  fst (simplify_block body)

(** Move the code which follows a loop out of this loop.

    If a loop can return, Charon sometimes puts what follows the loop inside of
    it, in the branch which leaves it. We use one more label to move it out:
    {[
      loop {                                 'label: loop {
        match next(iter) {                     loop {
          None => {                              match next(iter) {
            st;                                    None => {
            loop { .. };            ~~>              st;
            break 0                                  break 0
          }                                        }
          Some(x) => { .. break 0 .. }             Some(x) => { .. break 1 .. }
        }                                        }
      }                                        }
                                               loop { .. };
                                               break 0
                                             }
    ]}
    This doesn't change the meaning, as long as the statements that we move never
    continue the loop, and don't reach the end of their block. It matters for the
    time that we need: we evaluate a loop several times. *)
let unnest_loops (body : block) : block =
  let has_loop (st : statement) =
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Loop () b =
          if is_label b then super#visit_Loop () b else raise Found
      end
    in
    try
      visitor#visit_statement () st;
      false
    with Found -> true
  in
  (* Can we move statements which are inside of [depth] labels in the loop? *)
  let is_movable (depth : int) (ss : statement list) : bool =
    let visitor =
      object
        inherit [_] iter_statement as super
        method! visit_Loop d b = super#visit_Loop (d + 1) b

        method! visit_Break d i =
          if i >= d && i - d < depth then raise Found

        method! visit_Continue d i =
          if i >= d && i - d <= depth then raise Found
      end
    in
    try
      List.iter (visitor#visit_statement 0) ss;
      true
    with Found -> false
  in
  (* Update the jumps out of a statement *)
  let map_jumps ~(break : int -> int) ~(continue : int -> int)
      (st : statement) : statement =
    let visitor =
      object
        inherit [_] map_statement as super
        method! visit_Loop d b = super#visit_Loop (d + 1) b
        method! visit_Break d i = Break (if i >= d then d + break (i - d) else i)

        method! visit_Continue d i =
          Continue (if i >= d then d + continue (i - d) else i)
      end
    in
    visitor#visit_statement 0 st
  in
  (* Do the statements jump at the end? We only recognize simple cases. *)
  let rec leaves (ss : statement list) : bool =
    match ss with
    | [] -> false
    | [ st ] -> (
        match st.kind with
        | Break _ | Continue _ | Return | Panic _ | UndefinedBehavior
        | UnwindResume | UnwindTerminate _ -> true
        | Switch (_, bs) -> List.for_all (fun b -> leaves b.statements) bs
        | _ -> false)
    | _ :: ss -> leaves ss
  in
  (* Look for the statements to move in the body of a loop, and replace them
     with a [break]. [depth]: the number of labels around the block. *)
  let rec extract (depth : int) (b : block) : (block * statement list) option =
    let rec go before (ss : statement list) =
      match ss with
      | [] -> None
      | st :: rest -> (
          if has_loop st && leaves ss && is_movable depth ss then
            let outside i = i - depth in
            (* If possible, also move the statements before: it is better if the
               variables that they assign are not assigned in the loop *)
            let before, ss =
              if is_movable depth before then ([], List.rev_append before ss)
              else (before, ss)
            in
            Some
              ( List.rev ({ st with kind = Break depth } :: before),
                List.map (map_jumps ~break:outside ~continue:outside) ss )
          else
            let inner =
              match st.kind with
              | Switch (data, bs) ->
                  let rec update = function
                    | [] -> None
                    | b :: bs -> (
                        match extract depth b with
                        | Some (b, moved) -> Some (b :: bs, moved)
                        | None ->
                            Option.map
                              (fun (bs, moved) -> (b :: bs, moved))
                              (update bs))
                  in
                  Option.map
                    (fun (bs, moved) ->
                      ({ st with kind = Switch (data, bs) }, moved))
                    (update bs)
              | Loop b when is_label b ->
                  Option.map
                    (fun (b, moved) -> ({ st with kind = Loop b }, moved))
                    (extract (depth + 1) b)
              | _ -> None
            in
            match inner with
            | Some (st, moved) ->
                Some (List.rev_append before (st :: rest), moved)
            | None -> go (st :: before) rest)
    in
    Option.map
      (fun (statements, moved) -> ({ b with statements }, moved))
      (go [] b.statements)
  in
  (* The locals that a block assigns, with the number of assignments *)
  let assignments (b : block) : int LocalId.Map.t =
    let counts = ref LocalId.Map.empty in
    let count (p : place) =
      match p.kind with
      | PlaceLocal id ->
          counts :=
            LocalId.Map.update id
              (fun n -> Some (Option.value n ~default:0 + 1))
              !counts
      | _ -> ()
    in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Assign env p rv =
          count p;
          super#visit_Assign env p rv

        method! visit_Call env call p u =
          count p;
          super#visit_Call env call p u
      end
    in
    visitor#visit_block () b;
    !counts
  in
  let all_assignments = assignments body in
  (* Do the statements use a variable which only the body of the loop assigns?
     The loop has several exits, and we may then not know its value anymore. *)
  let needs_locals_of (body : block) (moved : statement list) : bool =
    let moved = { body with statements = moved } in
    let uses = count_uses moved in
    let in_moved = assignments moved in
    LocalId.Map.exists
      (fun id n ->
        LocalId.Map.mem id uses
        && (not (LocalId.Map.mem id in_moved))
        && LocalId.Map.find_opt id all_assignments = Some n)
      (assignments body)
  in
  let rec visit_block (b : block) : block =
    { b with statements = List.concat_map visit_statement b.statements }
  and visit_statement (st : statement) : statement list =
    match st.kind with
    | Loop body when is_label body -> [ { st with kind = Loop (visit_block body) } ]
    | Loop body -> (
        (* There is now a label around the loop: all the jumps leave it, except
           those that continue the loop, and the one that we introduce *)
        let body' =
          {
            body with
            statements =
              List.map
                (map_jumps ~break:succ ~continue:(fun i ->
                     if i = 0 then 0 else i + 1))
                body.statements;
          }
        in
        match extract 0 body' with
        | Some (body, moved) when not (needs_locals_of body moved) ->
            (* [moved] is now directly inside of the label *)
            let moved =
              List.map (map_jumps ~break:pred ~continue:pred) moved
            in
            let loop = { st with kind = Loop (visit_block body) } in
            let moved = visit_block { body with statements = moved } in
            [
              {
                st with
                kind =
                  Loop { body with statements = loop :: moved.statements };
              };
            ]
        | _ -> [ { st with kind = Loop (visit_block body) } ])
    | Switch (data, bs) ->
        [ { st with kind = Switch (data, List.map visit_block bs) } ]
    | _ -> [ st ]
  in
  visit_block body

let resolve_forward_breaks (crate : crate) (f : fun_decl) : fun_decl =
  (* Leave other inputs alone, including code in cleanup blocks. Count
     the expanded statements as well as the work to compute the flow:
     several branches can share an OCaml continuation. *)
  let rec contains_label (b : block) =
    List.exists
      (fun (st : statement) ->
        match st.kind with
        | Loop b -> is_label b || contains_label b
        | Switch (_, bs) -> List.exists contains_label bs
        | _ -> false)
      b.statements
  in
  let new_charge = new_label_charge in
  let run (body : expr_body) =
    let charge = new_charge () in
    let size = block_size body.body in
    let check_size (b : block) =
      if block_size b > max (max_label_growth * size) max_resolved_size then
        raise Too_large
    in
    let max_cost = max (loops_cost body.body) max_loops_cost in
    (* Already check the bodies of the actual loops: the next steps would take
       very long with a body that is too large *)
    let resolve ~is_loop_body b =
      let b = resolve_labels ~charge ~is_loop_body b in
      check_size b;
      b
    in
    let f =
      lower_outer_jumps ~resolve ~outermost:true crate
        { f with body = StructuredBody body }
    in
    (match f.body with
    | StructuredBody body ->
        check_size body.body;
        if
          loops_cost body.body > max_cost
          || evaluation_cost body.body > max_evaluation_cost
        then raise Too_large
    | _ -> ());
    f
  in
  match f.body with
  | StructuredBody body when contains_label body.body -> (
      let local ~simplify (body : expr_body) : expr_body =
        let block = remove_cleanups body.body in
        let block =
          if simplify then unnest_loops (simplify_labels block) else block
        in
        { body with body = resolve_local_labels ~new_charge block }
      in
      let attempt (body : expr_body) : fun_decl option =
        try
          try Some (run body)
          with Too_large -> Option.map run (factor_range_guards body)
        with Unresolved_label | Too_large -> None
      in
      match attempt (local ~simplify:false body) with
      | Some f -> f
      | None -> (
          let body = local ~simplify:true body in
          match attempt body with
          | Some f -> f
          | None -> { f with body = StructuredBody body }))
  | _ -> f

(** Raised by {!update_loops} if a loop has an unsupported shape *)
exception Unsupported_loop of Meta.span * string

(** Check that loops:
    - do not contain early returns
    - do not continue/break to outer loops

    We also attempt to update the loops so that they have the proper shape (for
    instance, if a loop has returns but no breaks, we replace the returns with
    breaks, and move the returns after the loop).

    We do the following transformations:

    # Transformation 1:
    {[
      loop {
        if e {
          return;
        } else {
          continue;
        }
      }

        ~~>

      loop {
        if e {
          break;
        } else {
          continue;
        }
      };
      return;
    ]}

    # Transformation 2:
    {[
      loop {
        if e0 {
          st0;
          return;
        } else if e1 {
          st1;
          break;
        } else {
          continue;
        }
      }
      st2;
      return;

        ~~>

      loop {
        if e0 {
          st0;
          break;
        } else if e1 {
          st1;
          st2;
          break;
        } else {
          continue;
        }
      }
      return;
    ]}

    # Transformation 3:
    {[
      loop {
        if e0 {
          st0;
          return;
        } else if e1 {
          st1;
          break;
        } else {
          continue;
        }
      }
      st2;
      panic;

        ~~>

      loop {
        if e0 {
          st0;
          break;
        } else if e1 {
          st1;
          st2;
          panic;
        } else {
          continue;
        }
      }
      return;
    ]} *)
let update_loops_shapes (crate : crate) (f : fun_decl) : fun_decl =
  let f0 = f in
  let count_loops (ss : statement list) : int =
    let count = ref 0 in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_Loop env b =
          incr count;
          super#visit_Loop env b
      end
    in
    List.iter (visitor#visit_statement ()) ss;
    !count
  in
  let span = f.item_meta.span in
  let unsupported msg = raise (Unsupported_loop (span, msg)) in

  let visitor =
    object (self)
      inherit [_] map_statement as super

      (* [after]: the list of statements coming *after* this one in this block.

         We return:
         - the list of statements resulting from updating the current statement
         - the list of statements to put after and that are yet to be updated
           (the reason is that we might have moved some of those statements
           inside the current statement).
      *)
      method update_statement (depth : int) (st : statement)
          (after : statement list) : statement list * statement list =
        match st.kind with
        | Loop loop -> (
            let loop =
              if depth = 0 then normalize_tail_breaks loop after else loop
            in
            (* Recursively update the loop.

               Note that doing this will raise an exception if we find a loop with
               an early return. *)
            try ([ { st with kind = self#visit_Loop (depth + 1) loop } ], after)
            with FoundStatement return_st ->
              (* An exception was raised: it means we found a return in the loop: attempt
                 to replace it with a break.

                 There are 2 cases:
                 - either the loop does not contain any break, in which case we
                   can simply replace the return with a break, and move the return
                   after the loop (this is transformation 1 above)
                 - or there is already a break in the loop: we can apply transformation 2
                   (resp., 3) if the statements after the loop end with a return (resp., a panic)
              *)
              let block_has_no_breaks (b : block) : bool =
                let visitor =
                  object
                    inherit [_] iter_statement
                    method! visit_Break _ _ = raise Found
                  end
                in
                try
                  visitor#visit_block () b;
                  true
                with Found -> false
              in
              if block_has_no_breaks loop then (* Transformation 1 *)
                let block_replace (b : block) : block =
                  let visitor =
                    object
                      inherit [_] map_statement
                      method! visit_Loop i loop = super#visit_Loop (i + 1) loop

                      method! visit_Return i =
                        [%sanity_check] span (i = 0);
                        (* Replace the return with a break *)
                        Break i
                    end
                  in
                  visitor#visit_block 0 b
                in
                let loop = block_replace loop in
                let loop : statement = { st with kind = Loop loop } in
                let loop = super#visit_statement depth loop in
                let return : statement =
                  {
                    span = st.span;
                    statement_id =
                      StatementId.zero (* we'll refresh this later *);
                    kind = Return;
                    comments_before = [];
                  }
                in
                ([ loop; return ], after)
              else
                (* Transformations 2 and 3 *)
                (* Check if the statements after the loop end with a return or a panic.
                   We output the statements with which to replace breaks.
                *)
                let rec decompose_after (after : statement list) :
                    statement list =
                  match after with
                  | [] ->
                      unsupported
                        "Early returns inside of loops are not supported yet"
                  | st :: after -> (
                      match st.kind with
                      | Return -> [ { st with kind = Break 0 } ]
                      | Panic _ | UnwindTerminate _ | UndefinedBehavior ->
                          [ st ]
                      | _ -> st :: decompose_after after)
                in
                let after = decompose_after after in
                (* If there are several loops in these statements, then we would
                   evaluate them again for every iteration of the computation of
                   the fixed point of this loop, and join the contexts of all
                   the ways to leave them. *)
                if count_loops after > 1 then
                  unsupported "There are several loops after an early return";
                let replace (st : statement) : statement list =
                  match st.kind with
                  | Return ->
                      (* Replace the return with a break *)
                      [ { st with kind = Break 0 } ]
                  | Break i ->
                      (* Move the statements [after] before the break *)
                      if not (i = 0) then
                        unsupported
                          "Breaks to outer loops are not supported yet";
                      after
                  | _ -> [ st ]
                in

                let block_visitor =
                  object (self)
                    inherit [_] map_statement_base as super

                    method! visit_Loop depth loop =
                      super#visit_Loop (depth + 1) loop

                    method! visit_block depth b =
                      (* Only replace if the depth is 0 (it means we haven't dived
                         into an inner loop) *)
                      if depth = 0 then
                        let update st =
                          replace (self#visit_statement depth st)
                        in
                        {
                          b with
                          statements =
                            List.flatten (List.map update b.statements);
                        }
                      else b
                  end
                in

                let loop = block_visitor#visit_block 0 loop in
                let loop : statement = { st with kind = Loop loop } in
                let loop = super#visit_statement depth loop in
                ([ loop; return_st ], []))
        | _ -> ([ self#visit_statement depth st ], after)

      method! visit_block depth (block : block) : block =
        let rec update (stl : statement list) : statement list =
          match stl with
          | [] -> []
          | st :: stl ->
              let stl0, stl1 = self#update_statement depth st stl in
              stl0 @ update stl1
        in
        { block with statements = update block.statements }

      method! visit_Break depth i =
        if not (i = 0) then
          unsupported "Breaks to outer loops are not supported yet";
        super#visit_Break depth i

      method! visit_Continue depth i =
        if not (i = 0) then
          unsupported "Continue to outer loops are not supported yet";
        super#visit_Continue depth i

      method! visit_statement depth st =
        match st.kind with
        | Return ->
            if not (depth <= 1) then
              unsupported "Returns inside of nested loops are not supported yet";
            (* If we are inside a loop we need to get rid of the return.

               Note that raising an exception containing the full return
               statement allows us to use its span when moving it after the loop. *)
            if depth = 1 then raise (FoundStatement st) else st
        | _ -> super#visit_statement depth st

      method! visit_Return _ =
        (* The Return case should have been caught by the [visit_statement] method *)
        [%internal_error] span
    end
  in

  (* Charon may place a subsequent loop in the exhaustion arm of an
     earlier one. If the inner loop has its own terminating continuation,
     normalize it first. The return it leaves then belongs to the enclosing
     loop. A final break to the parent can use the parent's known
     continuation. Do not move code across any possible backedge. *)
  let rec returns (b : block) =
    List.exists
      (fun (st : statement) ->
        match st.kind with
        | Return -> true
        | Switch (_, bs) -> List.exists returns bs
        | _ -> false)
      b.statements
  in
  let rec terminal parent (ss : statement list) =
    match ss with
    | [ { kind = Return | Panic _ | UnwindTerminate _ | UndefinedBehavior; _ } ]
      -> Some ss
    | [ { kind = Break 0; _ } ] -> parent
    | st :: rest -> (
        match st.kind with
        | StorageLive _
        | StorageDead _
        | Assign _
        | SetDiscriminant _
        | Call _
        | Drop _
        | DropEmptyBox _
        | Assert _
        | PlaceMention _
        | Nop -> Option.map (List.cons st) (terminal parent rest)
        | _ -> None)
    | [] -> None
  in
  (* A loop may be the last operation in a match arm, with the final
     return shared by the arms. In that case its local continuation does
     not spell out the return. Pass that return down through tail switches
     only, never through a backedge. The normal lowering can then run the
     arm's own epilogue on breaks and skip it on early returns. Charon
     can also share drops and the assignments that build the final
     success value. Keep them in order on the fallthrough path. The
     return introduced in the arm prevents running them twice. *)
  let rec arm_join join (ss : statement list) =
    match ss with
    | [] -> join
    | [ { kind = Return; _ } ] -> Some ss
    | ({ kind = StorageLive _ | StorageDead _ | Assign _ | Drop _ | Nop; _ } as
       st)
      :: rest -> Option.map (List.cons st) (arm_join join rest)
    | _ -> None
  in
  let rec inside nested parent join (b : block) =
    let rec walk (ss : statement list) =
      match ss with
      | [] -> []
      | ({ kind = Loop loop; _ } as st) :: rest -> (
          let exit = terminal parent rest in
          let shared =
            match (exit, join) with
            | None, Some suffix -> terminal parent (rest @ suffix)
            | _ -> None
          in
          let exit = if Option.is_some exit then exit else shared in
          let loop = inside true exit None loop in
          let st = { st with kind = Loop loop } in
          match exit with
          | Some suffix when (nested || Option.is_some shared) && returns loop
            ->
              let before, after = visitor#update_statement 0 st suffix in
              before @ after
          | _ -> st :: walk rest)
      | ({ kind = Switch (data, bs); _ } as st) :: rest ->
          let next = arm_join join rest in
          {
            st with
            kind = Switch (data, List.map (inside nested parent next) bs);
          }
          :: walk rest
      | st :: rest -> st :: walk rest
    in
    { b with statements = walk b.statements }
  in
  (* Map  *)
  let body =
    match f.body with
    | StructuredBody body ->
        StructuredBody
          {
            body with
            body = visitor#visit_block 0 (inside false None None body.body);
          }
    | other -> other
  in

  let f : fun_decl = { f with body } in
  [%ldebug
    let env = Print.crate_to_fmt_env crate in
    "Before/after [update_loops]:\n"
    ^ Print.fun_decl_to_string env "" " " f0
    ^ "\n\n"
    ^ Print.fun_decl_to_string env "" " " f];
  f

(** Is a value known at the [break]s and the [continue]s of a loop? *)
type loop_exits = {
  mutable breaks : bool list;
  mutable continues : bool list;
}

(** Will the interpreter forget the return value before a [return]? Once we
    resolved the labels, it joins the environments of the branches of a switch,
    unless one of them jumps, and those of the exits of a loop. After that a
    variable only has a value if all the paths have one. Some of these paths may
    not be possible, but we only know this from the variables which tell why we
    left a label. *)
let forgets_return_value (body : block) : bool =
  let moves (st : statement) =
    let visitor =
      object
        inherit [_] iter_statement

        method! visit_Move _ p =
          match p.kind with
          | PlaceLocal id when id = LocalId.zero -> raise Found
          | _ -> ()
      end
    in
    try
      visitor#visit_statement () st;
      false
    with Found -> true
  in
  let lost = ref false in
  let join l = if l = [] then [] else [ List.for_all Fun.id l ] in
  (* [exits]: is the value known at the exits of the enclosing loops?
     Return the same for all the environments with which we reach the end of the
     block. *)
  let rec visit (exits : loop_exits list) (known : bool) (ss : statement list)
      : bool list =
    match ss with
    | [] -> [ known ]
    | st :: rest -> (
        let continue_with ends =
          List.concat_map
            (fun known -> visit exits known rest)
            (List.sort_uniq compare ends)
        in
        match st.kind with
        | Return ->
            if not known then lost := true;
            []
        | Break i ->
            Option.iter
              (fun exits -> exits.breaks <- known :: exits.breaks)
              (List.nth_opt exits i);
            []
        | Continue i ->
            Option.iter
              (fun exits -> exits.continues <- known :: exits.continues)
              (List.nth_opt exits i);
            []
        | Panic _ | UndefinedBehavior | UnwindResume
        | UnwindTerminate _ -> []
        | Switch (_, bs) ->
            let ends =
              List.concat_map (fun b -> visit exits known b.statements) bs
            in
            continue_with
              (if List.exists block_has_break_continue_return bs then ends
               else join ends)
        | Loop b ->
            (* An iteration may lose the value *)
            let rec evaluate known =
              let here = { breaks = []; continues = [] } in
              let ends = visit (here :: exits) known b.statements in
              if known && List.mem false (ends @ here.continues) then
                evaluate false
              else here.breaks
            in
            continue_with (join (evaluate known))
        | Assign ({ kind = PlaceLocal id; _ }, _)
        | Call (_, { kind = PlaceLocal id; _ }, _)
          when id = LocalId.zero -> continue_with [ true ]
        | _ -> continue_with [ known && not (moves st) ])
  in
  ignore (visit [] false body.statements);
  !lost

(** Keep the return value in an option until we return:
    {[
      x = f(..); return       ~~>    x' = f(..); r = Some(x');
                                     match r { Some(x') => x = x',
                                               None => unreachable };
                                     return
    ]}
    We initialize [r] with [None] at the beginning of the function, so that it has
    a value on all the paths: see {!forgets_return_value}. All the paths which
    return give a value to the return value, so that the last case is not
    possible. The translation fails there.

    We only do this if all the statements which mention the return value give it a
    value. We also return the variables that we introduce. *)
let optional_return_value (crate : crate) (span : Meta.span) (body : expr_body)
    : (expr_body * local_id list) option =
  let ret_ty = (List.hd body.locals.locals).local_ty in
  let is_ret (p : place) = p.kind = PlaceLocal LocalId.zero in
  let only_assigned =
    let visitor =
      object (self)
        inherit [_] iter_statement as super

        method! visit_place env p =
          if is_ret p then raise Found else super#visit_place env p

        method! visit_Assign env p rv =
          if not (is_ret p) then self#visit_place env p;
          self#visit_rvalue env rv

        method! visit_Call env call p u =
          if not (is_ret p) then self#visit_place env p;
          self#visit_call env call;
          self#visit_block env u
      end
    in
    try
      visitor#visit_block () body.body;
      true
    with Found -> false
  in
  let option =
    let pattern = NameMatcher.parse_pattern "core::option::Option" in
    TypeDecls.values crate.type_decls
    |> List.find_opt (fun (d : type_decl) ->
           ExtractName.match_name crate pattern d.item_meta.name)
  in
  match option with
  | Some option when only_assigned ->
      let none = VariantId.of_int 0 and some = VariantId.of_int 1 in
      let tref : type_decl_ref =
        {
          id = option.def_id;
          generics = { empty_generic_args with types = [ ret_ty ] };
          builtin = None;
        }
      in
      let num_locals = List.length body.locals.locals in
      let local i ty : local * place =
        let index = LocalId.of_int (num_locals + i) in
        ( {
            index;
            local_ty = ty;
            name = None;
            span;
            is_mutable = true;
            borrowck_constraints = [];
            drop_flag_for = None;
          },
          { kind = PlaceLocal index; ty } )
      in
      let ret_local, ret = local 0 (TAdt tref) in
      (* One variable per assignment: this way it is clear that the value is
         only used right after *)
      let values = ref [] in
      let fresh_value () : place =
        let var, value = local (1 + List.length !values) ret_ty in
        values := var :: !values;
        value
      in
      let set variant fields =
        Assign (ret, Aggregate (AggregatedAdt (tref, Some variant, None), fields))
      in
      let update (st : statement) : statement list =
        let mk kind = { st with kind; comments_before = [] } in
        match st.kind with
        | Assign (p, rv) when is_ret p ->
            let value = fresh_value () in
            [
              { st with kind = Assign (value, rv) }; mk (set some [ Move value ]);
            ]
        | Call (call, p, u) when is_ret p ->
            let value = fresh_value () in
            [
              { st with kind = Call (call, value, u) };
              mk (set some [ Move value ]);
            ]
        | Return ->
            let case variant i : constant_expr * branch_id =
              ( { kind = CDiscriminant (tref, variant); ty = ret.ty },
                BranchId.of_int i )
            in
            let payload =
              {
                kind = PlaceProjection (ret, Field (Some some, FieldId.zero));
                ty = ret_ty;
              }
            in
            let block statements : block =
              { span; block_id = BlockId.zero; statements }
            in
            let restore =
              Assign
                ( { kind = PlaceLocal LocalId.zero; ty = ret_ty },
                  Use (Move payload, NoRetag) )
            in
            [
              mk
                (Switch
                   ( {
                       scrutinee = SwitchDiscriminant ret;
                       branches = [ case none 0; case some 1 ];
                       fallback = None;
                     },
                     [ block [ mk UndefinedBehavior ]; block [ mk restore ] ] ));
              st;
            ]
        | _ -> [ st ]
      in
      let block = map_statement update body.body in
      let init : statement =
        {
          span;
          statement_id = StatementId.zero;
          kind = set none [];
          comments_before = [];
        }
      in
      Some
        ( {
            body with
            body = { block with statements = init :: block.statements };
            locals =
              {
                body.locals with
                locals =
                  body.locals.locals @ (ret_local :: List.rev !values);
              };
          },
          [ ret_local.index ] )
  | _ -> None

(** Update the loops so that they have the shape expected by the interpreter.

    We first attempt to only use the transformations of {!update_loops_shapes},
    which do not introduce additional branchings. If it is not enough, we use
    {!lower_outer_jumps} on the nested loops, and in last resort on all the
    loops. *)
let update_loops (crate : crate) (f : fun_decl) : fun_decl =
  let lower ~always_set ~outermost (f : fun_decl) =
    let initialized = ref false in
    (* Start with the labels: otherwise we would treat them like actual loops,
       and introduce variables for the jumps which cross them. *)
    let f =
      match f.body with
      | StructuredBody body ->
          let body = guard_label_exits ~initialized ~always_set crate f.item_meta.span body in
          { f with body = StructuredBody body }
      | _ -> f
    in
    let f = lower_outer_jumps ~outermost crate f in
    (* If a [loop] was a label, all its exits now meet right after: the reason
       why we left it is in a variable. We must not leave it as a loop, because
       joining the environments at the exit of a loop is less precise than
       joining the branches of a switch. *)
    match f.body with
    | StructuredBody body ->
        let body =
          {
            body with
            body = resolve_local_labels ~new_charge:new_label_charge body.body;
          }
        in
        let body = guard_label_exits ~initialized ~always_set crate f.item_meta.span body in
        update_loops_shapes crate { f with body = StructuredBody body }
    | _ -> update_loops_shapes crate f
  in
  let lower ?(always_set = []) f =
    try lower ~always_set ~outermost:false f
    with Unsupported_loop _ -> (
      try lower ~always_set ~outermost:true f
      with Unsupported_loop (span, msg) -> [%craise] span msg)
  in
  try update_loops_shapes crate f
  with Unsupported_loop _ -> (
    let f' = lower f in
    match (f.body, f'.body) with
    | StructuredBody body, StructuredBody body'
      when forgets_return_value body'.body -> (
        match optional_return_value crate f.item_meta.span body with
        | Some (body, always_set) ->
            lower ~always_set { f with body = StructuredBody body }
        | None -> f')
    | _ -> f')

(** Charon can put the end of a temporary's lifetime immediately after a loop
    with several break edges. In particular, an iterator can still carry a
    mutable reborrow at the join. Move just this common cleanup onto each
    exiting edge, in order, before the contexts are joined. [update_loops]
    already excluded breaks to enclosing loops. *)
let distribute_loop_cleanup (_ : crate) (f : fun_decl) =
  let rec split acc (ss : statement list) =
    match ss with
    | ({ kind = StorageDead _; _ } as st) :: rest -> split (st :: acc) rest
    | _ -> (List.rev acc, ss)
  in
  let distribute cleanup body =
    let count = ref 0 in
    let visitor =
      object (self)
        inherit [_] map_statement_base
        method! visit_Loop _ inner = Loop inner

        method! visit_block () b =
          let rewrite (st : statement) =
            match st.kind with
            | Break 0 ->
                incr count;
                cleanup @ [ st ]
            | _ -> [ self#visit_statement () st ]
          in
          { b with statements = List.concat_map rewrite b.statements }
      end
    in
    let updated = visitor#visit_block () body in
    if !count > 1 then Some updated else None
  in
  let visitor =
    object (self)
      inherit [_] map_statement_base

      method! visit_block () b =
        let rec walk (ss : statement list) =
          match ss with
          | [] -> []
          | ({ kind = Loop body; _ } as st) :: rest -> (
              let body = self#visit_block () body in
              let cleanup, after = split [] rest in
              match if cleanup = [] then None else distribute cleanup body with
              | Some body -> { st with kind = Loop body } :: walk after
              | None -> { st with kind = Loop body } :: walk rest)
          | st :: rest -> self#visit_statement () st :: walk rest
        in
        { b with statements = walk b.statements }
    end
  in
  match f.body with
  | StructuredBody body ->
      {
        f with
        body =
          StructuredBody { body with body = visitor#visit_block () body.body };
      }
  | _ -> f

(** Inline what comes after an [if then else], a [switch] or a [match], etc.
    under certain conditions, to prevent useless joins from being performed by
    the symbolic execution.

    The main goal of this pass is to improve the quality of the generated code.
*)
let remove_useless_joins (crate : crate) (f : fun_decl) : fun_decl =
  let f0 = f in

  let rec update_block (to_inline : statement list) (block : block) :
      bool * block =
    let can_inline, statements = update_statements to_inline block.statements in
    (can_inline, { block with statements })
  and update_statements (to_inline : statement list) (ls : statement list) :
      bool * statement list =
    match ls with
    | [] -> (true, to_inline)
    | st :: ls -> (
        [%ldebug
          "ls:\n"
          ^ Print.list_to_string ~sep:"\n" (statement_to_string crate) ls];
        let can_inline, ls = update_statements to_inline ls in
        match st.kind with
        | Nop
        | StorageLive _
        | StorageDead _
        | PlaceMention _
        | Borrowck _
        | DropEmptyBox _
        | Drop (_, _, _, _) -> (can_inline, st :: ls)
        | Panic _
        | UnwindTerminate _
        | UndefinedBehavior
        | Return
        | UnwindResume
        | Break _
        | Continue _ -> (true, [ st ])
        | Switch (data, branches) ->
            [%ldebug "Switch: can_inline: " ^ Print.bool_to_string can_inline];
            (* Attempt to inline inside the body *)
            let to_inline, ls = if can_inline then (ls, []) else ([], ls) in
            let update b = snd (update_block to_inline b) in
            let branches = List.map update branches in
            let ls = { st with kind = Switch (data, branches) } :: ls in
            [%ldebug
              "after updating the switch:\n"
              ^ Print.list_to_string ~sep:"\n" (statement_to_string crate) ls];
            (false, ls)
        | Loop loop ->
            (* Update the inside of the loop *)
            (false, { st with kind = Loop (snd (update_block [] loop)) } :: ls)
        | Assign (_, rv) -> (
            (* We allow inlining some assignments (otherwise the pass is too restrictive) *)
            match rv with
            | Use _ | RvRef _ | RawPtr _ | NullaryOp _ | Aggregate _ ->
                (can_inline, st :: ls)
            | BinaryOp _ | UnaryOp _ | Discriminant _ | Repeat _ ->
                (false, st :: ls))
        | SetDiscriminant _ | Assert (_, _, _) | Call (_, _, _) ->
            (false, st :: ls)
        | _ ->
            [%craise] st.span
              ("unsupported statement: " ^ show_statement_kind st.kind))
  in

  let body =
    match f.body with
    | StructuredBody body ->
        StructuredBody { body with body = snd (update_block [] body.body) }
    | other -> other
  in

  let f : fun_decl = { f with body } in
  [%ldebug
    let env = Print.crate_to_fmt_env crate in
    "Before/after [remove_useless_joins]:\n"
    ^ Print.fun_decl_to_string env "" " " f0
    ^ "\n\n"
    ^ Print.fun_decl_to_string env "" " " f];
  f

(** Remove the use of shallow borrows and the storage live/dead instructions.

    Storage live/dead instructions are not used by the symbolic/concrete
    interpreter, so we can safely remove them.

    Shallow borrows are used in early versions of MIR for the sole use of the
    borrow checker (they have no runtime semantics). They are used to prevent
    match guards from changing a discriminant that is being matched on.

    For instance, let's consider the following Rust code:
    {[
      let mut x = (true, true);
      match x {
          (false, _) => 1,
          (true, _) if { x.0 = false; false } => 0,
          (_, true) => 2,
          (true, _) => 3,
      }
    ]}

    If this code was allowed, it would reach an `unreachable_unchecked` code
    path. Rust disallows this by adding a shallow borrow of each place whose
    discriminant is read, and a fake (removed before codegen) read of that
    borrow.

    We discard these in Aeneas. This does allow more code to pass the
    borrow-checker, but the UB is still correctly caught by the
    evaluator/translation hence the translation is still sound. *)
let remove_shallow_borrows_storage_live_dead (crate : crate) (f : fun_decl) :
    fun_decl =
  let f0 = f in
  let filter_in_body (argument_locals : LocalId.Set.t) (body : block) : block =
    let filtered = ref LocalId.Set.empty in

    let filter_shallow (st : statement) : statement list =
      match st.kind with
      | Assign (p, rv) -> (
          match (p.kind, rv) with
          | PlaceLocal var_id, RvRef (_, BShallow, _) ->
              (* Filter *)
              filtered := LocalId.Set.add var_id !filtered;
              []
          | _ -> [ st ])
      | _ -> [ st ]
    in

    let filter_storage (st : statement) : statement list =
      match st.kind with
      | StorageLive _ | Borrowck _ -> []
      | StorageDead loc
        when LocalId.Set.mem loc !filtered
             || LocalId.Set.mem loc argument_locals -> []
      | _ -> [ st ]
    in

    (* Filter the variables *)
    let body = map_statement filter_shallow body in
    let body = map_statement filter_storage body in

    (* Check that the filtered variables have completely disappeared from the body *)
    let check_visitor =
      object
        inherit [_] iter_statement as super

        (* Remember the span of the statement we enter *)
        method! visit_statement _ st = super#visit_statement st.span st

        method! visit_local_id span id =
          [%cassert] span
            (not (LocalId.Set.mem id !filtered))
            "Filtered variables should have completely disappeared from the \
             body"
      end
    in
    check_visitor#visit_block body.span body;

    (* Return the updated body *)
    body
  in

  let body =
    match f.body with
    | StructuredBody body ->
        let argument_locals =
          body.locals.locals |> List.tl
          |> Collections.List.prefix body.locals.arg_count
          |> List.map (fun (var : local) -> var.index)
          |> LocalId.Set.of_list
        in
        StructuredBody
          { body with body = filter_in_body argument_locals body.body }
    | other -> other
  in
  let f = { f with body } in
  [%ldebug
    let env = Print.crate_to_fmt_env crate in
    "Before/after [remove_shallow_borrows]:\n"
    ^ Print.fun_decl_to_string env "" " " f0
    ^ "\n\n"
    ^ Print.fun_decl_to_string env "" " " f];
  f

(** Strip unnecessary [PeTarget] suffixes from function and type names.

    Multi-target extraction appends [PeTarget] to per-target item names to
    disambiguate items that exist for multiple targets.

    For functions: if the function is not behind a target dispatch (its [src] is
    NOT [TargetDependentFun]), there is no ambiguity (the function is not used
    for several targets), so we remove the suffix.

    For types there is no notion of dispatch, meaning we can't use the item
    source. Instead, we compute a multi-set of base names (names without the
    [PeTarget] suffix) if a type has a suffix but its base name only appears
    once, it means there is no collision and the suffix is unnecessary. *)
let strip_unnecessary_target_suffixes (crate : crate) : crate =
  let module NameMap = Map.Make (struct
    type t = Types.name

    let compare = Types.compare_name
  end) in
  let add_name acc name =
    let base = strip_target_suffix name in
    let count =
      match NameMap.find_opt base acc with
      | Some n -> n
      | None -> 0
    in
    NameMap.add base (count + 1) acc
  in
  let get_name base_counts name =
    let base = strip_target_suffix name in
    if base = name then name
    else
      let count =
        match NameMap.find_opt base base_counts with
        | Some n -> n
        | None -> 0
      in
      if count <= 1 then base else name
  in
  (* --- Functions --- *)
  (* We also count how many non-dispatch functions share a base name.

     We shouldn't need to do this, but have to do it because of:
     https://github.com/AeneasVerif/charon/issues/1158

     Generally speaking it's a good way of being defensive against Charon's
     deduplication bugs.
  *)
  let fun_base_counts =
    FunDecls.fold
      (fun _ (f : fun_decl) acc ->
        match f.src with
        | TargetDependentFun _ -> acc
        | _ -> add_name acc f.item_meta.name)
      crate.fun_decls NameMap.empty
  in
  let fun_decls =
    FunDecls.map
      (fun (f : fun_decl) ->
        match f.src with
        | TargetDependentFun _ -> f
        | _ ->
            let name = get_name fun_base_counts f.item_meta.name in
            { f with item_meta = { f.item_meta with name } })
      crate.fun_decls
  in
  (* --- Types: strip PeTarget when the base name is unique --- *)
  let type_base_counts =
    TypeDecls.fold
      (fun _ (td : type_decl) acc -> add_name acc td.item_meta.name)
      crate.type_decls NameMap.empty
  in
  let type_decls =
    TypeDecls.map
      (fun (td : type_decl) ->
        let name = get_name type_base_counts td.item_meta.name in
        { td with item_meta = { td.item_meta with name } })
      crate.type_decls
  in
  { crate with fun_decls; type_decls }

(** Remove all occurrences of certain compiler-internal marker traits.

    These traits have no semantic content relevant to verification:
    - [Sized], [MetaSized], [PointeeSized]: type size plumbing
    - [Destruct]: carries drop information
    - [Pointee], [Thin]: pointer metadata plumbing
    - [Send], [Sync]: thread-safety markers
    - [Unpin]: pin-projection marker
    - [Tuple]: identifies tuples for use in the [Fn] family of traits
    - [TrivialClone]: internal marker trait used for some optimizations
    - [Allocator]: unstable API for custom allocators, present on Box/Vec/etc
      but not exposed to stable users

    When we will actually need to reason about these, we will capture their
    semantic content through separation logic predicates.

    We filter out the trait declarations, their impls, their associated items,
    and all references (trait refs, clauses, type constraints, parent clauses).

    We also filter out the references to traits without a declaration, that is
    the traits given to Charon's [--exclude] option. In particular, excluding
    [core::ops::try_trait::Residual] breaks its mutual recursion with [Try], so
    that Charon turns the associated types of [Try] into parameters. *)
let filter_marker_traits (crate : crate) : crate =
  let pats =
    List.map NameMatcher.parse_pattern
      [
        "core::marker::Sized";
        "core::marker::MetaSized";
        "core::marker::PointeeSized";
        "core::marker::Destruct";
        "core::ptr::metadata::Pointee";
        "core::ptr::metadata::Thin";
        "core::marker::Send";
        "core::marker::Sync";
        "core::marker::Unpin";
        "core::marker::Tuple";
        "core::clone::TrivialClone";
        "core::alloc::Allocator";
      ]
  in
  (* Collect the trait decl ids to filter *)
  let filtered_ids =
    TraitDecls.fold
      (fun id (decl : trait_decl) acc ->
        if
          List.exists
            (fun pat -> ExtractName.match_name crate pat decl.item_meta.name)
            pats
        then TraitDeclId.TreeSet.add id acc
        else acc)
      crate.trait_decls TraitDeclId.TreeSet.empty
  in
  let declared = crate.trait_decls in
  let is_excluded id = TraitDecls.find_opt id declared = None in
  let excluded_ids =
    let ids = ref TraitDeclId.TreeSet.empty in
    let visitor =
      object
        inherit [_] iter_crate

        method! visit_trait_decl_id _ id =
          if is_excluded id then ids := TraitDeclId.TreeSet.add id !ids
      end
    in
    visitor#visit_crate () crate;
    !ids
  in
  let filtered_ids = TraitDeclId.TreeSet.union filtered_ids excluded_ids in
  if TraitDeclId.TreeSet.is_empty filtered_ids then crate
  else
    let is_filtered_id id = TraitDeclId.TreeSet.mem id filtered_ids in
    let is_filtered_ref (tr : poly_trait_ref) : bool =
      is_filtered_id tr.binder_value.trait_decl_ref.id
    in
    let is_filtered_clause (clause : trait_param) : bool =
      is_filtered_id clause.trait.binder_value.id
    in
    let check_not_filtered_type_constraint
        (c : trait_type_constraint region_binder) : unit =
      if is_filtered_id c.binder_value.trait_ref.trait_decl_ref.id then
        let span = c.binder_value.trait_ref.trait_decl_ref in
        [%craise_opt_span] None
          ("Unexpected trait type constraint referencing a filtered marker \
            trait (id: "
          ^ TraitDeclId.to_string span.id
          ^ ")")
    in
    (* Remove the trait decls and their impls from declarations and maps *)
    let filtered_impl_ids =
      TraitImpls.fold
        (fun id (impl : trait_impl) acc ->
          if is_filtered_id impl.impl_trait.id then
            TraitImplId.TreeSet.add id acc
          else acc)
        crate.trait_impls TraitImplId.TreeSet.empty
    in
    let fun_source_is_filtered (src : fun_source) : bool =
      match src with
      | TraitDefaultFun (trait_ref, _) -> is_filtered_id trait_ref.id
      | TraitImplFun (impl_ref, trait_ref, _, _) ->
          TraitImplId.TreeSet.mem impl_ref.id filtered_impl_ids
          || is_filtered_id trait_ref.id
      | _ -> false
    in
    let global_source_is_filtered (src : global_source) : bool =
      match src with
      | TraitDefaultGlobal (trait_ref, _) -> is_filtered_id trait_ref.id
      | TraitImplGlobal (impl_ref, trait_ref, _, _) ->
          TraitImplId.TreeSet.mem impl_ref.id filtered_impl_ids
          || is_filtered_id trait_ref.id
      | _ -> false
    in
    let filtered_global_ids =
      GlobalDecls.fold
        (fun id (decl : global_decl) acc ->
          if global_source_is_filtered decl.src then
            GlobalDeclId.TreeSet.add id acc
          else acc)
        crate.global_decls GlobalDeclId.TreeSet.empty
    in
    let filtered_fun_ids =
      FunDecls.fold
        (fun id (decl : fun_decl) acc ->
          let initializer_is_filtered =
            match fun_decl_global_initializer decl with
            | None -> false
            | Some global ->
                GlobalDeclId.TreeSet.mem global.id filtered_global_ids
          in
          if fun_source_is_filtered decl.src || initializer_is_filtered then
            FunDeclId.TreeSet.add id acc
          else acc)
        crate.fun_decls FunDeclId.TreeSet.empty
    in
    let declarations =
      List.filter_map
        (fun (g : declaration_group) ->
          match g with
          | TraitDeclGroup (NonRecGroup id) ->
              if is_filtered_id id then None else Some g
          | TraitDeclGroup (RecGroup ids) ->
              let ids = List.filter (fun id -> not (is_filtered_id id)) ids in
              if ids <> [] then Some (TraitDeclGroup (RecGroup ids)) else None
          | TraitImplGroup (NonRecGroup id) ->
              if TraitImplId.TreeSet.mem id filtered_impl_ids then None
              else Some g
          | TraitImplGroup (RecGroup ids) ->
              let ids =
                List.filter
                  (fun id -> not (TraitImplId.TreeSet.mem id filtered_impl_ids))
                  ids
              in
              if ids <> [] then Some (TraitImplGroup (RecGroup ids)) else None
          | FunGroup (NonRecGroup id) ->
              if FunDeclId.TreeSet.mem id filtered_fun_ids then None else Some g
          | FunGroup (RecGroup ids) ->
              let ids =
                List.filter
                  (fun id -> not (FunDeclId.TreeSet.mem id filtered_fun_ids))
                  ids
              in
              if ids <> [] then Some (FunGroup (RecGroup ids)) else None
          | GlobalGroup (NonRecGroup id) ->
              if GlobalDeclId.TreeSet.mem id filtered_global_ids then None
              else Some g
          | GlobalGroup (RecGroup ids) ->
              let ids =
                List.filter
                  (fun id ->
                    not (GlobalDeclId.TreeSet.mem id filtered_global_ids))
                  ids
              in
              if ids <> [] then Some (GlobalGroup (RecGroup ids)) else None
          | MixedGroup g -> (
              let is_filtered_item (id : item_id) =
                match id with
                | IdFun id -> FunDeclId.TreeSet.mem id filtered_fun_ids
                | IdGlobal id -> GlobalDeclId.TreeSet.mem id filtered_global_ids
                | IdTraitDecl id -> is_filtered_id id
                | IdTraitImpl id -> TraitImplId.TreeSet.mem id filtered_impl_ids
                | _ -> false
              in
              match g with
              | NonRecGroup id ->
                  if is_filtered_item id then None else Some (MixedGroup g)
              | RecGroup ids ->
                  let ids =
                    List.filter (fun id -> not (is_filtered_item id)) ids
                  in
                  if ids <> [] then Some (MixedGroup (RecGroup ids)) else None)
          | _ -> Some g)
        (Option.get crate.declarations)
    in
    let trait_decls =
      TraitDecls.filter (fun id _ -> not (is_filtered_id id)) crate.trait_decls
    in
    let trait_impls =
      TraitImpls.filter
        (fun id _ -> not (TraitImplId.TreeSet.mem id filtered_impl_ids))
        crate.trait_impls
    in
    let global_decls =
      GlobalDecls.filter
        (fun id _ -> not (GlobalDeclId.TreeSet.mem id filtered_global_ids))
        crate.global_decls
    in
    let fun_decls =
      FunDecls.filter
        (fun id _ -> not (FunDeclId.TreeSet.mem id filtered_fun_ids))
        crate.fun_decls
    in
    let crate =
      {
        crate with
        declarations = Some declarations;
        trait_decls;
        trait_impls;
        global_decls;
        fun_decls;
      }
    in
    let visitor =
      object (self)
        inherit [_] map_crate as super

        method! visit_generic_args env (args : generic_args) =
          let args = super#visit_generic_args env args in
          {
            args with
            trait_refs =
              List.filter (fun tr -> not (is_filtered_ref tr)) args.trait_refs;
          }

        method! visit_generic_params env (params : generic_params) =
          let params = super#visit_generic_params env params in
          List.iter check_not_filtered_type_constraint
            params.trait_type_constraints;
          {
            params with
            trait_clauses =
              List.filter
                (fun c -> not (is_filtered_clause c))
                params.trait_clauses;
          }

        method! visit_trait_ref_kind env (kind : trait_ref_kind) =
          match kind with
          | BuiltinOrAuto (data, parent_refs, types, vtable) ->
              let parent_refs =
                List.filter (fun tr -> not (is_filtered_ref tr)) parent_refs
              in
              let parent_refs =
                List.map
                  (self#visit_region_binder self#visit_trait_ref env)
                  parent_refs
              in
              let types =
                AssocTypeId.Map.map
                  (fun t -> self#visit_trait_assoc_ty_impl env t)
                  types
              in
              let vtable = Option.map (self#visit_global_decl_ref env) vtable in
              BuiltinOrAuto (data, parent_refs, types, vtable)
          | _ -> super#visit_trait_ref_kind env kind

        method! visit_trait_decl env (decl : trait_decl) =
          let decl = super#visit_trait_decl env decl in
          {
            decl with
            implied_clauses =
              List.filter
                (fun c -> not (is_filtered_clause c))
                decl.implied_clauses;
          }

        method! visit_trait_impl env (impl_ : trait_impl) =
          let impl_ = super#visit_trait_impl env impl_ in
          {
            impl_ with
            implied_trait_refs =
              List.filter
                (fun tr -> not (is_filtered_ref tr))
                impl_.implied_trait_refs;
          }
      end
    in
    visitor#visit_crate () crate

(* Remove the type aliases from the type declarations and declaration groups *)
let filter_type_aliases (crate : crate) : crate =
  let type_decl_is_alias (ty : type_decl) =
    match ty.kind with
    | Alias _ -> true
    | _ -> false
  in
  (* Whether the declaration group has a single entry that is a type alias.
     Type aliases should not be in recursive groups so we also ensure this doesn't
     happen. *)
  let decl_group_is_single_alias = function
    | TypeGroup (NonRecGroup id) ->
        type_decl_is_alias (TypeDecls.find id crate.type_decls)
    | TypeGroup (RecGroup ids) ->
        List.iter
          (fun id ->
            let ty = TypeDecls.find id crate.type_decls in
            if type_decl_is_alias ty then
              [%craise] ty.item_meta.span
                "found a type alias within a recursive group; this is \
                 unexpected")
          ids;
        false
    | _ -> false
  in
  {
    crate with
    type_decls =
      TypeDecls.filter
        (fun _id ty -> not (type_decl_is_alias ty))
        crate.type_decls;
    declarations =
      Some
        (List.filter
           (fun decl -> not (decl_group_is_single_alias decl))
           (Option.get crate.declarations));
  }

(** Refresh the statement ids to make sure they are unique *)
let refresh_statement_ids (_ : crate) (f : fun_decl) : fun_decl =
  (* Map  *)
  let body =
    match f.body with
    | StructuredBody body ->
        let _, gen_id = StatementId.fresh_stateful_generator () in

        (* Visit the rvalue *)
        let visitor =
          object
            inherit [_] map_statement
            method! visit_statement_id _ _ = gen_id ()
          end
        in

        StructuredBody { body with body = visitor#visit_block () body.body }
    | other -> other
  in
  { f with body }

(** Count explicit uses of each local, including writes. Never treat the return
    place as a temporary. *)
let place_counts (body : block) =
  let counts =
    lazy
      (let counts = Hashtbl.create 16 in
       let visitor =
         object
           inherit [_] iter_statement as super

           method! visit_place env p =
             (match p.kind with
             | PlaceLocal i ->
                 Hashtbl.replace counts i
                   (1 + Option.value ~default:0 (Hashtbl.find_opt counts i))
             | _ -> ());
             super#visit_place env p
         end
       in
       visitor#visit_block () body;
       counts)
  in
  (* The return place also has an implicit use at every return. *)
  fun i ->
    if i = LocalId.zero then None else Hashtbl.find_opt (Lazy.force counts) i

(** The methods [index] and [index_mut] of the implementations of [SliceIndex].
    They only compute an address. *)
let is_slice_index (crate : crate) (id : FunDeclId.id) : bool =
  match FunDecls.find_opt id crate.fun_decls with
  | Some { item_meta = { name; is_local = false; _ }; _ } -> (
      match (name, List.rev name) with
      | ( PeIdent ("core", _)
          :: PeIdent ("slice", _)
          :: PeIdent ("index", _)
          :: PeImpl _ :: _,
          PeIdent (("index" | "index_mut"), _) :: _ ) -> true
      | _ -> false)
  | _ -> false

(** The locals in a statement, or in a part of one *)
let statement_locals visit x : LocalId.Set.t =
  let ids = ref LocalId.Set.empty in
  let visitor =
    object
      inherit [_] iter_statement
      method! visit_PlaceLocal _ id = ids := LocalId.Set.add id !ids
    end
  in
  visit visitor x;
  !ids

let mentions_local (id : LocalId.id) (st : statement) : bool =
  LocalId.Set.mem id (statement_locals (fun v -> v#visit_statement ()) st)

(** Does this statement only assign other locals than those, check something, or
    compute the address of an element? Then the places which start from those
    locals still have the same value afterwards. *)
let keeps_locals (crate : crate) (ids : LocalId.Set.t) (st : statement) : bool =
  let is_other (p : place) =
    match p.kind with
    | PlaceLocal i -> not (LocalId.Set.mem i ids)
    | _ -> false
  in
  let moves (rv : rvalue) =
    let found = ref false in
    let visitor =
      object
        inherit [_] iter_statement

        method! visit_Move _ p =
          let moved = statement_locals (fun v -> v#visit_place ()) p in
          if not (LocalId.Set.disjoint moved ids) then found := true
      end
    in
    visitor#visit_rvalue () rv;
    !found
  in
  match st.kind with
  | StorageLive i | StorageDead i -> not (LocalId.Set.mem i ids)
  | Nop | Assert _ -> true
  | Assign (dest, rv) -> is_other dest && not (moves rv)
  | Call ({ func = FnOpRegular { kind = Fun fid; _ }; _ }, dest, _) ->
      is_other dest && is_slice_index crate fid
  | _ -> false

(** MIR read back from a dependency has already gone through the pass of rustc
    that leaves at most one dereference in a place. It splits a place such as
    [self.items[i]] with a temporary that copies a mutable reference:
    {[
      x = noretag read self.items;
      StorageLive ...;
      y = &mut ( *x ) with_metadata(read x.metadata)
    ]}

    Such a copy is just another name for the place, so put the place back. We do
    this only if the temporary is a local that is assigned once, and if all its
    uses are dereferences or reads of the metadata in one statement. The
    statements in between can't change the place: they only assign other locals,
    check something or compute the address of an element, as for the two copies
    of [self.items] in [self.items[i] |= x]. In [*n += 1], the check of the
    overflow also has such a copy of [n], for its message. *)
let inline_mutable_dereferences (crate : crate) (f : fun_decl) : fun_decl =
  let recover (body : _ gexpr_body) =
    let uses = place_counts body.body in
    let is_input id = LocalId.to_int id <= body.locals.arg_count in
    (* Find the next statement which mentions the temporary. The place has to
       live until then: return the end of its locals separately. *)
    let split id place (ss : statement list) =
      let in_place = statement_locals (fun v -> v#visit_place ()) place in
      let rec go before dead = function
        | ({ kind = StorageDead i; _ } as st : statement) :: rest
          when LocalId.Set.mem i in_place -> go before (st :: dead) rest
        | st :: rest
          when (not (mentions_local id st)) && keeps_locals crate in_place st ->
            go (st :: before) dead rest
        | rest -> (List.rev before, List.rev dead, rest)
      in
      go [] [] ss
    in
    (* The statement with the place instead of the temporary, and the number of
       uses that this replaced. *)
    let replace id place (st : statement) =
      let count = ref 0 in
      let visitor =
        object
          inherit [_] map_statement as super

          method! visit_place env p =
            match p.kind with
            | PlaceProjection
                ({ kind = PlaceLocal i; _ }, ((Deref | PtrMetadata) as proj))
              when i = id ->
                count := !count + 1;
                { p with kind = PlaceProjection (place, proj) }
            | _ -> super#visit_place env p
        end
      in
      let st = visitor#visit_statement () st in
      (st, !count)
    in
    let visitor =
      object (self)
        inherit [_] map_statement

        method! visit_block env block =
          let rec walk = function
            | [] -> []
            | ({
                 kind =
                   Assign
                     ( { kind = PlaceLocal id; ty = TRef (_, _, RMut) },
                       Use ((Read place | Copy (place, _)), NoRetag) );
                 _;
               } as st)
              :: rest
              when not (is_input id) -> (
                let between, dead, next = split id place rest in
                match next with
                | ({ kind = Assign _ | Call _ | Assert _; _ } as user) :: tail
                  -> (
                    let user', count = replace id place user in
                    match uses id with
                    | Some n when count > 0 && n = count + 1 ->
                        walk (between @ (user' :: dead) @ tail)
                    | _ -> self#visit_statement env st :: walk rest)
                | _ -> self#visit_statement env st :: walk rest)
            | st :: rest -> self#visit_statement env st :: walk rest
          in
          { block with statements = walk block.statements }
      end
    in
    { body with body = visitor#visit_block () body.body }
  in
  match f.body with
  | StructuredBody b -> { f with body = StructuredBody (recover b) }
  | _ -> f

(** Charon recognizes the additions, subtractions and multiplications whose
    overflow is checked. In MIR from a dependency, copies of borrows and the
    computation of an address can stand before the check, as in
    [self.items[i] += x], and then it doesn't:

    {[
      t = add_with_overflow(a, b);
      c = &( *self.items ); ..
      assert(move t.1 == false);
      ..; x = move t.0;
        ~~>
      t' = a + b;
      c = &( *self.items ); ..
      ..; x = move t'
    ]}

    We fail a little earlier, but the statements in between only assign locals
    and compute addresses. *)
let recover_checked_operations (crate : crate) (f : fun_decl) : fun_decl =
  let operation (fid : FunDeclId.id) : binop option =
    match FunDecls.find_opt fid crate.fun_decls with
    | Some
        {
          item_meta =
            {
              name =
                [
                  PeIdent ("core", _);
                  PeIdent ("intrinsics", _);
                  PeIdent (name, _);
                ];
              _;
            };
          _;
        } -> (
        match name with
        | "add_with_overflow" -> Some (Add OPanic)
        | "sub_with_overflow" -> Some (Sub OPanic)
        | "mul_with_overflow" -> Some (Mul OPanic)
        | _ -> None)
    | _ -> None
  in
  let recover (body : _ gexpr_body) =
    let uses = place_counts body.body in
    let results = ref LocalId.Map.empty in
    let is_field id fid (p : place) =
      match p.kind with
      | PlaceProjection ({ kind = PlaceLocal i; _ }, Field (None, i')) ->
          i = id && FieldId.to_int i' = fid
      | _ -> false
    in
    (* Remove the check *)
    let rec remove_check id before = function
      | {
          kind =
            Assert
              ( { cond = Move p | Copy (p, _) | Read p; expected = false; _ },
                _,
                _ );
          _;
        }
        :: rest
        when is_field id 1 p -> Some (List.rev_append before rest)
      | (st : statement) :: rest
        when (not (mentions_local id st))
             && keeps_locals crate LocalId.Set.empty st ->
          remove_check id (st :: before) rest
      | _ -> None
    in
    (* All the other uses read the result *)
    let count_results id =
      let count = ref 0 in
      let visitor =
        object
          inherit [_] iter_statement as super

          method! visit_place env p =
            if is_field id 0 p then incr count else super#visit_place env p
        end
      in
      visitor#visit_block () body.body;
      !count
    in
    let visitor =
      object (self)
        inherit [_] map_statement

        method! visit_block env block =
          let rec walk = function
            | [] -> []
            | ({
                 kind =
                   Call
                     ( {
                         func = FnOpRegular { kind = Fun fid; _ };
                         args = [ a; b ];
                         _;
                       },
                       {
                         kind = PlaceLocal id;
                         ty =
                           TAdt
                             {
                               builtin = Some TTuple;
                               generics = { types = [ ty; _ ]; _ };
                               _;
                             };
                       },
                       _ );
                 _;
               } as st)
              :: rest
              when operation fid <> None -> (
                match remove_check id [] rest with
                | Some rest when uses id = Some (2 + count_results id) ->
                    let op = Option.get (operation fid) in
                    results := LocalId.Map.add id ty !results;
                    {
                      st with
                      kind =
                        Assign
                          ({ kind = PlaceLocal id; ty }, BinaryOp (op, a, b));
                    }
                    :: walk rest
                | _ -> st :: walk rest)
            | st :: rest -> self#visit_statement env st :: walk rest
          in
          { block with statements = walk block.statements }
      end
    in
    let block = visitor#visit_block () body.body in
    if LocalId.Map.is_empty !results then body
    else
      let rename =
        object
          inherit [_] map_statement as super

          method! visit_place env p =
            match p.kind with
            | PlaceProjection ({ kind = PlaceLocal id; _ }, Field (None, _))
              when LocalId.Map.mem id !results ->
                { p with kind = PlaceLocal id }
            | _ -> super#visit_place env p
        end
      in
      let update_local (l : local) =
        match LocalId.Map.find_opt l.index !results with
        | Some local_ty -> { l with local_ty }
        | None -> l
      in
      {
        body with
        body = rename#visit_block () block;
        locals =
          { body.locals with locals = List.map update_local body.locals.locals };
      }
  in
  match f.body with
  | StructuredBody b -> { f with body = StructuredBody (recover b) }
  | _ -> f

(** In MIR from a dependency, [rows[i][j] = x] with [rows: &mut [&mut [T]]]
    first copies the mutable reference [rows[i]], so that Charon indexes [rows]
    through a shared borrow. After {!inline_mutable_dereferences}, we have:
    {[
      a = &( *rows );
      b = index(i, move a);
      c = &mut ( ** b );
    ]}
    We can't write through a shared borrow: index [rows] through a mutable one.
    We do this only if the last statement is the only one which uses [b]. In
    [rows[i][j] |= x], other statements read [rows] before the last one: move
    the mutable borrow and the call after them. *)
let index_mutably_before_writes (crate : crate) (f : fun_decl) : fun_decl =
  (* [index_mut] in the implementation which contains this [index] *)
  let index_mut_of (fid : FunDeclId.id) : FunDeclId.id option =
    let is_named name id =
      match FunDecls.find_opt id crate.fun_decls with
      | Some d -> (
          match List.rev d.item_meta.name with
          | PeIdent (n, _) :: _ -> n = name
          | _ -> false)
      | None -> false
    in
    if not (is_slice_index crate fid && is_named "index" fid) then None
    else
      match (FunDecls.find fid crate.fun_decls).src with
      | TraitImplFun (impl, _, _, _) ->
          Option.bind (TraitImpls.find_opt impl.id crate.trait_impls)
            (fun (impl : trait_impl) ->
              TraitMethodId.Map.values impl.methods
              |> List.map (fun (m : fun_decl_ref binder) -> m.binder_value.id)
              |> List.find_opt (is_named "index_mut"))
      | _ -> None
  in
  let update (body : _ gexpr_body) =
    let uses = place_counts body.body in
    (* The borrows and the calls which define locals *)
    let borrows = Hashtbl.create 16 in
    let calls = Hashtbl.create 16 in
    let collect =
      object
        inherit [_] iter_statement as super

        method! visit_statement env st =
          (match st.kind with
          | Assign ({ kind = PlaceLocal a; _ }, RvRef (p, BShared, _)) ->
              Hashtbl.replace borrows a (p, st)
          | Call
              ( {
                  func = FnOpRegular { kind = Fun fid; _ };
                  args = [ _; Move { kind = PlaceLocal a; _ } ];
                  _;
                },
                { kind = PlaceLocal b; _ },
                _ ) ->
              Option.iter
                (fun fid -> Hashtbl.replace calls b (a, fid))
                (index_mut_of fid)
          | _ -> ());
          super#visit_statement env st
      end
    in
    collect#visit_block () body.body;
    if Hashtbl.length calls = 0 then body
    else
      let count id (st : statement) =
        Option.value ~default:0
          (place_counts { body.body with statements = [ st ] } id)
      in
      (* The locals which become mutable borrows, and the new callees *)
      let locals = ref LocalId.Set.empty in
      let callees = ref LocalId.Map.empty in
      (* [st] writes through [p] or borrows it mutably *)
      let rec write (st : statement) (p : place) =
        match p.kind with
        | PlaceProjection
            ( {
                kind = PlaceProjection ({ kind = PlaceLocal b; _ }, Deref);
                ty = TRef (_, _, RMut);
              },
              Deref ) -> (
            match Hashtbl.find_opt calls b with
            | Some (a, fid)
              when uses b = Some (count b st + 1) && uses a = Some 2 -> (
                match Hashtbl.find_opt borrows a with
                | Some (p, st) ->
                    locals := LocalId.Set.add a (LocalId.Set.add b !locals);
                    callees := LocalId.Map.add b fid !callees;
                    write st p
                | None -> ())
            | _ -> ())
        | PlaceProjection (p, _) -> write st p
        | _ -> ()
      in
      let find =
        object
          inherit [_] iter_statement as super

          method! visit_statement env st =
            (match st.kind with
            | Assign (dest, rv) -> (
                write st dest;
                match rv with
                | RvRef (p, (BMut | BTwoPhaseMut), _) -> write st p
                | _ -> ())
            | _ -> ());
            super#visit_statement env st
        end
      in
      find#visit_block () body.body;
      if LocalId.Set.is_empty !locals then body
      else
        let make_mut = function
          | TRef (r, ty, _) -> TRef (r, ty, RMut)
          | ty -> ty
        in
        let visitor =
          object
            inherit [_] map_statement as super

            method! visit_block env block =
              let defines (st : statement) =
                match st.kind with
                | Assign ({ kind = PlaceLocal id; _ }, _)
                | Call (_, { kind = PlaceLocal id; _ }, _) ->
                    LocalId.Set.mem id !locals
                | _ -> false
              in
              let rec walk pending = function
                | [] -> List.rev pending
                | st :: rest when defines st -> walk (st :: pending) rest
                | st :: rest ->
                    let ids =
                      List.fold_left
                        (fun ids st ->
                          LocalId.Set.union ids
                            (statement_locals
                               (fun v -> v#visit_statement ())
                               st))
                        LocalId.Set.empty pending
                    in
                    let used =
                      List.exists
                        (fun (p : statement) ->
                          match p.kind with
                          | Assign ({ kind = PlaceLocal id; _ }, _)
                          | Call (_, { kind = PlaceLocal id; _ }, _) ->
                              mentions_local id st
                          | _ -> false)
                        pending
                    in
                    if pending <> [] && (used || not (keeps_locals crate ids st))
                    then List.rev_append pending (st :: walk [] rest)
                    else st :: walk pending rest
              in
              super#visit_block env
                { block with statements = walk [] block.statements }

            method! visit_place env p =
              match p.kind with
              | PlaceLocal id when LocalId.Set.mem id !locals ->
                  { p with ty = make_mut p.ty }
              | _ -> super#visit_place env p

            method! visit_Assign env dest rv =
              match (dest.kind, rv) with
              | PlaceLocal id, RvRef (p, BShared, meta)
                when LocalId.Set.mem id !locals ->
                  super#visit_Assign env dest (RvRef (p, BMut, meta))
              | _ -> super#visit_Assign env dest rv

            method! visit_Call env call dest unwind =
              let call =
                match (dest.kind, call.func) with
                | PlaceLocal b, FnOpRegular ptr -> (
                    match LocalId.Map.find_opt b !callees with
                    | Some fid ->
                        {
                          call with
                          func = FnOpRegular { ptr with kind = Fun fid };
                        }
                    | None -> call)
                | _ -> call
              in
              super#visit_Call env call dest unwind
          end
        in
        let update_local (l : local) =
          if LocalId.Set.mem l.index !locals then
            { l with local_ty = make_mut l.local_ty }
          else l
        in
        {
          body with
          body = visitor#visit_block () body.body;
          locals =
            {
              body.locals with
              locals = List.map update_local body.locals.locals;
            };
        }
  in
  match f.body with
  | StructuredBody b -> { f with body = StructuredBody (update b) }
  | _ -> f

(** Charon computes the metadata of a borrow like [&mut *x[i]] by indexing [x] a
    second time:
    {[
      a = &mut ( *x );
      b = index_mut(i, move a);
      c = &( *x );
      d = index(i, move c);
      y = &mut ( ** b) with_metadata(read ( *d).metadata)
    ]}
    The shared borrow [c] would end the mutable borrow [b]. The interpreter
    doesn't use the metadata of borrows, so remove it with the second call. The
    first call already checks the index. *)
let remove_metadata_calls (_ : crate) (f : fun_decl) : fun_decl =
  let remove (body : _ gexpr_body) =
    let uses = place_counts body.body in
    let is_storage (st : statement) =
      match st.kind with
      | StorageLive _ | StorageDead _ | Nop -> true
      | _ -> false
    in
    let rec next storage = function
      | st :: rest when is_storage st -> next (st :: storage) rest
      | st :: rest -> Some (List.rev storage, st, rest)
      | [] -> None
    in
    let rec base_local (p : place) =
      match p.kind with
      | PlaceLocal id -> Some id
      | PlaceProjection (p, _) -> base_local p
      | PlaceGlobal _ -> None
    in
    let used n id = uses id = Some n in
    (* [previous] is the last call and the borrow that it consumed *)
    let rec walk (previous : (place * operand * local_id) option)
        (ss : statement list) =
      match ss with
      | [] -> []
      | ({ kind = Assign ({ kind = PlaceLocal c; _ }, RvRef (x, kind, _)); _ }
         as st)
        :: rest -> (
          let default () = st :: walk None rest in
          match next [] rest with
          | Some
              ( live,
                ({ kind = Call (call, { kind = PlaceLocal d; _ }, _); _ } as cst),
                rest' ) -> (
              match (call.args, kind, previous) with
              | ( [ index; Move { kind = PlaceLocal c'; _ } ],
                  BShared,
                  Some (x', index', b) )
                when c = c' && x.kind = x'.kind && index = index' && used 2 c
                     && used 2 d -> (
                  match next [] rest' with
                  | Some
                      ( live',
                        ({
                           kind =
                             Assign
                               ( y,
                                 RvRef
                                   ( z,
                                     ((BMut | BTwoPhaseMut) as kind),
                                     Read
                                       ({
                                          kind = PlaceProjection (_, PtrMetadata);
                                          _;
                                        } as meta) ) );
                           _;
                         } as user),
                        rest'' )
                    when base_local meta = Some d && base_local z = Some b ->
                      let kind =
                        Assign (y, RvRef (z, kind, Constant mk_unit_const))
                      in
                      live @ live' @ ({ user with kind } :: walk None rest'')
                  | _ -> default ())
              | ( [ index; Move { kind = PlaceLocal c'; _ } ],
                  (BMut | BTwoPhaseMut),
                  _ )
                when c = c' ->
                  st :: (live @ (cst :: walk (Some (x, index, d)) rest'))
              | _ -> default ())
          | _ -> default ())
      | st :: rest when is_storage st -> st :: walk previous rest
      | st :: rest -> st :: walk None rest
    in
    let visitor =
      object
        inherit [_] map_statement as super

        method! visit_block env block =
          let block = super#visit_block env block in
          { block with statements = walk None block.statements }
      end
    in
    { body with body = visitor#visit_block () body.body }
  in
  match f.body with
  | StructuredBody b -> { f with body = StructuredBody (remove b) }
  | _ -> f

(** Charon indexes a slice again for every place that goes through it. In
    [match x[i] { Some(y) => .. }] the value which is read in the branch is then
    not known to be the one that was matched:
    {[
      a = &( *x );
      b = index(i, move a);
      match *b { Some => {
        c = &( *x );
        d = index(i, move c);
        y = copy ( *d as Some).0
    ]}
    Copy [b] to [d] instead of the second call. We do this only if [d] is read
    as a variant, and if all the statements in between are assignments to locals
    that don't occur in [x], [i] or [b] and that create no mutable borrow. A
    write to the elements in between would end [b], so that the interpreter
    rejects the copy.

    After a [match], we know what we know at the end of all the branches which
    get there. For instance, in [while let Some(y) = x[i] { .. }] the other
    branch leaves the loop. *)
let reuse_matched_elements (crate : crate) (f : fun_decl) : fun_decl =
  let index_patterns =
    List.map NameMatcher.parse_pattern
      [
        "core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
         @O>}::index";
        "core::array::{core::ops::index::Index<[@T; @N], @I, @O>}::index";
      ]
  in
  let is_index (call : call) =
    match call.func with
    | FnOpRegular { kind = Fun id; _ } -> (
        match FunDecls.find_opt id crate.fun_decls with
        | Some d ->
            (not d.item_meta.is_local)
            && List.exists
                 (fun p -> ExtractName.match_name crate p d.item_meta.name)
                 index_patterns
        | None -> false)
    | _ -> false
  in
  let rec locals_of_place (p : place) =
    match p.kind with
    | PlaceLocal id -> Some [ id ]
    | PlaceProjection (p, (Deref | Field _)) -> locals_of_place p
    | _ -> None
  in
  let locals_of_operand = function
    | Copy (p, _) | Move p | Read p -> locals_of_place p
    | Constant _ -> Some []
  in
  let is_usize = function
    | Copy (p, _) | Move p | Read p ->
        p.ty = TScalar (TInteger (Unsigned Usize))
    | Constant { kind = CInteger (UnsignedInteger (Usize, _)); _ } -> true
    | Constant _ -> false
  in
  let reuse (body : _ gexpr_body) =
    let uses = place_counts body.body in
    (* The locals which are read as a variant of an enumeration *)
    let variants = Hashtbl.create 16 in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_place env p =
          (match p.kind with
          | PlaceProjection (q, Field (Some _, _)) ->
              let several =
                match q.ty with
                | TAdt { id; builtin = None; _ } -> (
                    match TypeDeclId.Map.find_opt id crate.type_decls with
                    | Some (Ok { kind = Enum (_ :: _ :: _); _ }) -> true
                    | _ -> false)
                | _ -> false
              in
              if several then
                List.iter
                  (fun id -> Hashtbl.replace variants id ())
                  (Option.value ~default:[] (locals_of_place q))
          | _ -> ());
          super#visit_place env p
      end
    in
    visitor#visit_block () body.body;
    let is_storage (st : statement) =
      match st.kind with
      | StorageLive _ | StorageDead _ | Nop -> true
      | _ -> false
    in
    let rec next storage = function
      | st :: rest when is_storage st -> next (st :: storage) rest
      | st :: rest -> Some (List.rev storage, st, rest)
      | [] -> None
    in
    let creates_mut_borrow = function
      | RvRef (_, (BShared | BShallow), _) -> false
      | RvRef _ | RawPtr _ -> true
      | _ -> false
    in
    (* [known]: the slice, the index and the result of the earlier calls, with
       the locals on which they depend. *)
    let forget id known =
      List.filter (fun (_, _, _, ids) -> not (List.mem id ids)) known
    in
    (* What we still know after some statements; [None] if we don't get there *)
    let rec after known (ss : statement list) =
      match ss with
      | [] -> Some known
      | st :: rest -> (
          match st.kind with
          | Assign ({ kind = PlaceLocal id; _ }, rv)
            when not (creates_mut_borrow rv) -> after (forget id known) rest
          | StorageLive id | StorageDead id -> after (forget id known) rest
          | Nop -> after known rest
          | Break _ | Continue _ | Return | Panic _ | UndefinedBehavior -> None
          | Switch (_, branches) -> after_switch known branches rest
          | _ -> after [] rest)
    and after_switch known branches rest =
      let ends =
        List.filter_map (fun b -> after known b.statements) branches
      in
      match ends with
      | [] -> None
      | known :: ends ->
          after
            (List.filter
               (fun x -> List.for_all (List.exists (fun y -> x == y)) ends)
               known)
            rest
    in
    let rec walk known (ss : statement list) =
      match ss with
      | [] -> []
      | ({
           kind = Assign ({ kind = PlaceLocal c; _ }, RvRef (x, BShared, _));
           _;
         } as st)
        :: rest -> (
          let known = forget c known in
          match next [] rest with
          | Some
              ( live,
                ({
                   kind = Call (call, ({ kind = PlaceLocal d; _ } as dst), _);
                   _;
                 } as cst),
                rest' )
            when is_index call -> (
              (* The method of arrays takes the array first *)
              let args =
                match call.args with
                | [ index; Move { kind = PlaceLocal c'; _ } ]
                  when c = c' && is_usize index -> Some index
                | [ Move { kind = PlaceLocal c'; _ }; index ]
                  when c = c' && is_usize index -> Some index
                | _ -> None
              in
              match args with
              | Some index -> (
                  let known = forget d known in
                  let earlier =
                    List.find_opt
                      (fun ((x' : place), index', _, _) ->
                        x.kind = x'.kind && index = index')
                      known
                  in
                  match
                    (earlier, locals_of_place x, locals_of_operand index)
                  with
                  | Some (_, _, b, _), _, _
                    when Hashtbl.mem variants d && uses c = Some 2 ->
                      live
                      @ { cst with kind = Assign (dst, Use (Read b, NoRetag)) }
                        :: walk known rest'
                  | None, Some xs, Some is ->
                      let known = (x, index, dst, (d :: xs) @ is) :: known in
                      st :: (live @ (cst :: walk known rest'))
                  | _ -> st :: (live @ (cst :: walk known rest')))
              | _ -> st :: walk known rest)
          | _ -> st :: walk known rest)
      | ({ kind = Assign ({ kind = PlaceLocal id; _ }, rv); _ } as st) :: rest
        when not (creates_mut_borrow rv) -> st :: walk (forget id known) rest
      | ({ kind = StorageLive id | StorageDead id; _ } as st) :: rest ->
          st :: walk (forget id known) rest
      | ({ kind = Nop; _ } as st) :: rest -> st :: walk known rest
      | ({ kind = Switch (data, branches); _ } as st) :: rest ->
          let known' =
            Option.value ~default:[] (after_switch known branches [])
          in
          { st with kind = Switch (data, List.map (block known) branches) }
          :: walk known' rest
      | st :: rest -> nested st :: walk [] rest
    and block known b = { b with statements = walk known b.statements }
    and nested st =
      let visitor =
        object
          inherit [_] map_statement
          method! visit_block _ b = block [] b
        end
      in
      visitor#visit_statement () st
    in
    if Hashtbl.length variants = 0 then body
    else { body with body = block [] body.body }
  in
  match f.body with
  | StructuredBody b -> { f with body = StructuredBody (reuse b) }
  | _ -> f

(** With [--consts values], Charon can expose a string literal as a reference to
    a promoted static byte array, via a pair of temporary raw pointers. Recover
    the original string only for this closed expression. Require known immutable
    bytes, matching lengths, valid UTF-8 and no other uses of either pointer.
    Never discard the assertion that uses the result or assume that arbitrary
    raw pointers are valid. *)
let recover_literal_and_slice_metadata (crate : crate) (f : fun_decl) : fun_decl
    =
  if !Config.opt_backend <> Some Lean then f
  else
    let recover (body : _ gexpr_body) =
      let uses = place_counts body.body in
      (* A slice pattern on a field, e.g. [Some([x, ..])], may copy
         the metadata from a temporary raw reborrow. When this is its
         only use, read the length directly from the *same* shared slice.
         Never turn a general raw pointer into a slice. *)
      let length (a : statement) (b : statement) =
        match (a.kind, b.kind) with
        | ( Assign
              ( ({
                   kind = PlaceLocal id;
                   ty = TRawPtr ((TSlice _ as t), RShared);
                 } as tmp),
                RawPtr
                  ( {
                      kind =
                        PlaceProjection
                          (({ ty = TRef (_, inner, RShared); _ } as p), Deref);
                      _;
                    },
                    RShared,
                    (Read { kind = PlaceProjection (source, PtrMetadata); _ } as
                     metadata) ) ),
            Assign
              ( out,
                Use
                  (Copy ({ kind = PlaceProjection (ptr, PtrMetadata); _ }, _), _)
              ) )
          when p = source && inner = t && ptr = tmp && uses id = Some 2 ->
            Some { b with kind = Assign (out, Use (metadata, NoRetag)) }
        | _ -> None
      in
      let literal id ty (len : constant_expr) =
        match (GlobalDecls.find_opt id crate.global_decls, ty, len.kind) with
        | ( Some
              {
                global_kind = Static (false, true, false);
                value = { kind = data; ty = arr };
                _;
              },
            TArray (TScalar (TInteger (Unsigned U8)), n, _),
            CInteger (UnsignedInteger (Usize, count)) )
          when arr = ty && n = len -> (
            let byte (c : constant_expr) =
              match c.kind with
              | CInteger (UnsignedInteger (U8, n))
                when Z.sign n >= 0 && Z.leq n (Z.of_int 255) ->
                  Char.chr (Z.to_int n)
              | _ -> raise Exit
            in
            try
              let s =
                match data with
                | CArray bytes when Z.equal count (Z.of_int (List.length bytes))
                  -> String.of_seq (Seq.map byte (List.to_seq bytes))
                | CRepeat (c, m, _)
                  when m = len
                       && Z.sign count >= 0
                       && Z.leq count (Z.of_int 65536) ->
                    String.make (Z.to_int count) (byte c)
                | _ -> raise Exit
              in
              if String.is_valid_utf_8 s then Some s else None
            with Exit -> None)
        | _ -> None
      in
      let recover (a : statement) (b : statement) (c : statement) =
        match (a.kind, b.kind, c.kind) with
        | ( Assign
              ( { kind = PlaceLocal p; _ },
                RawPtr
                  ( { kind = PlaceGlobal { id; generics }; ty },
                    RShared,
                    Constant unit ) ),
            Assign
              ( ({
                   kind = PlaceLocal q;
                   ty =
                     TRawPtr ((TAdt { builtin = Some TStr; _ } as str), RShared);
                 } as ptr),
                UnaryOp
                  ( Cast (CastUnsize (dst, MetaLength len, [])),
                    Move { kind = PlaceLocal source; _ } ) ),
            Assign
              ( ({ kind = PlaceLocal _; ty = TRef (_, pointee, RShared) } as
                 target),
                RvRef
                  ( { kind = PlaceProjection (base, Deref); _ },
                    BShared,
                    Read { kind = PlaceProjection (meta, PtrMetadata); _ } ) ) )
          when p = source && base = ptr && meta = ptr && str = pointee
               && dst = ptr.ty && unit = mk_unit_const
               && generics = empty_generic_args
               && uses p = Some 2
               && uses q = Some 3 ->
            Option.map
              (fun s ->
                let value : constant_expr = { kind = CStr s; ty = target.ty } in
                { c with kind = Assign (target, Use (Constant value, NoRetag)) })
              (literal id ty len)
        | _ -> None
      in
      (* For a one-byte string Charon takes the address of element zero
         instead of the whole array. Resolve just this standard index
         operation on a singleton, with no escaping references. *)
      let singleton (borrow : statement) (index : statement) (raw : statement) =
        match (borrow.kind, index.kind, raw.kind) with
        | ( Assign
              ( ({ kind = PlaceLocal x; _ } as arg),
                RvRef
                  ( ({
                       kind = PlaceGlobal _;
                       ty =
                         TArray
                           ( TScalar (TInteger (Unsigned U8)),
                             { kind = CInteger (UnsignedInteger (Usize, n)); _ },
                             _ );
                     } as array),
                    BShared,
                    Constant meta ) ),
            Call
              ( {
                  func = FnOpRegular { kind = Fun fid; _ };
                  args =
                    [
                      Move src;
                      Constant
                        { kind = CInteger (UnsignedInteger (Usize, i)); _ };
                    ];
                  _;
                },
                ({ kind = PlaceLocal y; _ } as dst),
                _ ),
            Assign
              ( p,
                RawPtr
                  ({ kind = PlaceProjection (base, Deref); _ }, RShared, unit)
              ) )
          when Z.equal n Z.one && Z.equal i Z.zero && meta = mk_unit_const
               && arg = src && base = dst
               && uses x = Some 2
               && uses y = Some 2 -> (
            match FunDecls.find_opt fid crate.fun_decls with
            | Some d
              when (not d.item_meta.is_local)
                   && ExtractName.match_name crate
                        (NameMatcher.parse_pattern
                           "core::array::{core::ops::index::Index<[@T; @N], \
                            @I, @O>}::index")
                        d.item_meta.name ->
                Some
                  { raw with kind = Assign (p, RawPtr (array, RShared, unit)) }
            | _ -> None)
        | _ -> None
      in
      let visitor =
        object (self)
          inherit [_] map_statement

          method! visit_block env block =
            let literal = function
              | a :: b :: c :: rest -> (
                  match recover a b c with
                  | Some st -> Some (st, rest)
                  | None -> (
                      match rest with
                      | d :: e :: tail ->
                          Option.bind (singleton a b c) (fun raw ->
                              Option.map
                                (fun st -> (st, tail))
                                (recover raw d e))
                      | _ -> None))
              | _ -> None
            in
            let rec walk = function
              | [] -> []
              | st :: rest as xs -> (
                  match literal xs with
                  | Some (str, tail) -> str :: walk tail
                  | None -> (
                      match rest with
                      | b :: tail -> (
                          match length st b with
                          | Some len -> len :: walk tail
                          | None -> self#visit_statement env st :: walk rest)
                      | [] -> [ self#visit_statement env st ]))
            in
            { block with statements = walk block.statements }
        end
      in
      { body with body = visitor#visit_block () body.body }
    in
    match f.body with
    | StructuredBody b -> { f with body = StructuredBody (recover b) }
    | _ -> f

(** We simplify statements of the shape:
    {[
      x := from_str<'_>(const ("Error"));
      StorageDead ...;
      panic(core::panicking::panic_fmt)

        ~>

      panic(core::panicking::panic_fmt)
    ]}

    as well as:
    {[
      s := &promoted_const;
      x := from_str<'_>(move s);
      StorageDead ...;
      panic(core::panicking::panic_fmt)

        ~>

      panic(core::panicking::panic_fmt)
    ]}

    TODO: remove *)
let simplify_panics (crate : crate) (f : fun_decl) : fun_decl =
  let pats =
    [
      "core::fmt::{core::fmt::Arguments<'a>}::from_str";
      "core::fmt::{core::fmt::Arguments<'a>}::from_str_nonconst";
    ]
  in
  let pats = List.map (fun p -> (NameMatcher.parse_pattern p, ())) pats in
  (* TODO: we shouldn't need to use a names map *)
  let names_map = NameMatcher.NameMatcherMap.of_list pats in
  let match_ctx = Charon.NameMatcher.ctx_from_crate crate in
  let is_from_str (d : fun_decl) =
    let config = ExtractName.default_match_config in
    NameMatcher.NameMatcherMap.mem match_ctx config d.item_meta.name names_map
  in

  let visitor =
    object (self)
      inherit [_] map_statement

      method! visit_block env (block : block) =
        let is_from_str_call (st : statement) : bool =
          match st.kind with
          | Call ({ func = FnOpRegular { kind = Fun fid; _ }; _ }, _, _) -> (
              match FunDecls.find_opt fid crate.fun_decls with
              | Some decl -> is_from_str decl
              | None -> false)
          | _ -> false
        in

        let rec skip_storage_dead (stl : statement list) : statement list =
          match stl with
          | st :: stl -> (
              match st.kind with
              | StorageDead _ -> skip_storage_dead stl
              | _ -> st :: stl)
          | [] -> []
        in

        let is_str_global_ref (st : statement) : bool =
          match st.kind with
          | Assign
              ( _,
                RvRef
                  ( {
                      kind = PlaceGlobal _;
                      ty = TAdt { builtin = Some TStr; _ };
                    },
                    _,
                    _ ) ) -> true
          | _ -> false
        in

        let rec update (stl : statement list) : statement list =
          match stl with
          | [] -> []
          | st_str :: st0 :: stl
            when is_str_global_ref st_str && is_from_str_call st0 -> (
              match skip_storage_dead stl with
              | ({ kind = Panic _; _ } as st1) :: stl1 ->
                  self#visit_statement env st1 :: update stl1
              | _ -> self#visit_statement env st_str :: update (st0 :: stl))
          | st0 :: stl when is_from_str_call st0 -> (
              match skip_storage_dead stl with
              | st1 :: stl1 -> (
                  match st1.kind with
                  | Panic _ -> self#visit_statement env st1 :: update stl1
                  | _ -> self#visit_statement env st0 :: update stl)
              | [] -> self#visit_statement env st0 :: update stl)
          | st0 :: stl -> self#visit_statement env st0 :: update stl
        in
        { block with statements = update block.statements }
    end
  in

  let body =
    match f.body with
    | StructuredBody body ->
        StructuredBody { body with body = visitor#visit_block () body.body }
    | other -> other
  in
  { f with body }

(** This micro-pass introduces intermediate assignments to access the global
    values in order to simplify the semantics.

    Whenever we access a constant, we introduce a shared borrow and a
    dereference. Ex.:

    {[
      let x = copy C;

        ~~>

      let tmp = &C;
      let x = copy *C;
    ]}

    Remark: we use the crate to lookup the type of the globals.

    TODO: generalize the evaluation of globals in the symbolic interpreter. *)
let decompose_global_accesses (crate : crate) (f : fun_decl) : fun_decl =
  (* Map  *)
  let body =
    match f.body with
    | StructuredBody body -> (
        let new_locals = ref [] in
        let _, gen =
          LocalId.mk_stateful_generator_starting_at_id
            (LocalId.of_int (List.length body.locals.locals))
        in
        let fresh_local ty =
          let local =
            {
              index = gen ();
              (* The types of the locals must have erased regions (this
                 includes the static region) *)
              local_ty = TypesUtils.ty_erase_regions ty;
              name = None;
              span = f.item_meta.span;
              is_mutable = true;
              borrowck_constraints = [];
              drop_flag_for = None;
            }
          in
          new_locals := local :: !new_locals;
          local.index
        in

        (* Function to decompose the operands in a statement *)
        let decompose_in_statement (st : statement) : statement list =
          let span = st.span in
          let new_statements = ref [] in

          (* Visit the rvalue *)
          let visitor =
            object
              inherit [_] map_statement as super
              method! visit_place _ p = super#visit_place p.ty p

              method! visit_PlaceGlobal ty gref =
                (* Compute the type of the reference *)
                let ref_ty = TRef (RErased, ty, RShared) in

                (* Introduce the intermediate reference *)
                let local_id =
                  let local_id = fresh_local ref_ty in
                  let metadata = Constant mk_unit_const in
                  let st =
                    {
                      span;
                      statement_id = StatementId.zero;
                      kind =
                        Assign
                          ( { kind = PlaceLocal local_id; ty = ref_ty },
                            RvRef
                              ( { kind = PlaceGlobal gref; ty },
                                BShared,
                                metadata ) );
                      comments_before = [];
                    }
                  in
                  new_statements := st :: !new_statements;
                  local_id
                in

                (* Finally we can update the place *)
                PlaceProjection
                  ({ kind = PlaceLocal local_id; ty = ref_ty }, Deref)
            end
          in

          let kind =
            match st.kind with
            | Assign (lv, rv) -> Assign (lv, visitor#visit_rvalue mk_unit_ty rv)
            | Assert (({ cond; _ } as assertion), on_failure, on_unwind) ->
                let cond = visitor#visit_operand mk_unit_ty cond in
                Assert ({ assertion with cond }, on_failure, on_unwind)
            | Call (({ func; args; _ } as call), dest, on_unwind) ->
                let func = visitor#visit_fn_operand mk_unit_ty func in
                let args = List.map (visitor#visit_operand mk_unit_ty) args in
                Call ({ call with func; args }, dest, on_unwind)
            | SetDiscriminant _
            | StorageLive _
            | StorageDead _
            | PlaceMention _
            | DropEmptyBox _
            | Drop (_, _, _, _)
            | Panic _
            | UnwindTerminate _
            | UndefinedBehavior
            | Return
            | UnwindResume
            | Break _
            | Continue _
            | Nop
            | Switch _
            | Loop _ -> st.kind
            | _ ->
                [%craise] st.span
                  ("unsupported statement: " ^ show_statement_kind st.kind)
          in
          let st = { st with kind } in

          List.rev (st :: !new_statements)
        in

        (* Visit all the statements and decompose the operands *)
        try
          let body_body = map_statement decompose_in_statement body.body in
          StructuredBody
            {
              body with
              body = body_body;
              locals =
                {
                  body.locals with
                  locals = body.locals.locals @ List.rev !new_locals;
                };
            }
        with CFailure error ->
          let mctx = Charon.NameMatcher.ctx_from_crate crate in
          let fmt_env = Print.crate_to_fmt_env crate in
          let name = Print.name_to_string fmt_env f.item_meta.name in
          let name_pattern =
            try
              let c : Charon.NameMatcher.to_pat_config =
                {
                  tgt = TkPattern;
                  use_trait_decl_refs = ExtractName.match_with_trait_decl_refs;
                }
              in
              let pat =
                LlbcAstUtils.name_to_pattern (Some f.item_meta.span) mctx c
                  f.item_meta.name
              in
              Charon.NameMatcher.pattern_to_string { tgt = TkPattern } pat
            with CFailure _ ->
              "(could not compute the name pattern due to a different error)"
          in
          [%save_error_opt_span] error.span
            ("Failure when pre- processing: " ^ name
           ^ "; ignoring its body.\nName pattern: '" ^ name_pattern ^ "'");
          OpaqueBody)
    | other -> other
  in
  { f with body }

(** Does this type mention a borrow, outside of the fields of a structure? *)
let rec contains_visible_borrow (ty : ty) : bool =
  match ty with
  | TRef _ -> true
  | TArray (ty, _, _) | TSlice (ty, _) -> contains_visible_borrow ty
  | TAdt { builtin = Some TTuple; generics; _ } ->
      List.exists contains_visible_borrow generics.types
  | _ -> false

(** Read a constant in a loop in place, if the loop only copies it in order to
    borrow or read parts of it:
    {[
      let names = NAMES;
      let name = &names[i];

        ~~>

      let name = &NAMES[i];
    ]}
    We only do so for constants whose values contain borrows: see
    {!borrow_globals_before_loops}. *)
let read_globals_in_place (_ : crate) (f : fun_decl) : fun_decl =
  match f.body with
  | StructuredBody body ->
      let rec root (p : place) : LocalId.id option =
        match p.kind with
        | PlaceLocal id -> Some id
        | PlaceProjection (p, _) -> root p
        | PlaceGlobal _ -> None
      in
      let add id n map =
        LocalId.Map.add id
          (n + Option.value ~default:0 (LocalId.Map.find_opt id map))
          map
      in
      (* The constants, all the occurrences of the locals, and those that we can
         replace *)
      let globals = ref LocalId.Map.empty in
      let all = ref LocalId.Map.empty in
      let replaced = ref LocalId.Map.empty in
      let replace p =
        Option.iter (fun id -> replaced := add id 1 !replaced) (root p)
      in
      let visitor =
        object
          inherit [_] iter_statement as super
          method! visit_Loop _ block = super#visit_Loop true block
          method! visit_PlaceLocal _ id = all := add id 1 !all

          method! visit_Assign in_loop dest rv =
            (match (dest.kind, rv) with
            | PlaceLocal id, Use ((Read p | Copy (p, _)), _)
              when in_loop
                   && (match (p.kind, p.ty) with
                      | PlaceGlobal _, TRef _ -> false
                      | PlaceGlobal _, ty -> contains_visible_borrow ty
                      | _ -> false)
                   && not (LocalId.Map.mem id !globals) ->
                globals := LocalId.Map.add id p !globals;
                replaced := add id 1 !replaced
            | _ -> ());
            super#visit_Assign in_loop dest rv

          method! visit_RvRef in_loop p kind metadata =
            if kind = BShared then replace p;
            super#visit_RvRef in_loop p kind metadata

          method! visit_operand in_loop op =
            (match op with
            | Copy (p, _) | Read p -> replace p
            | _ -> ());
            super#visit_operand in_loop op

          method! visit_PlaceMention in_loop p =
            replace p;
            super#visit_PlaceMention in_loop p
        end
      in
      visitor#visit_block false body.body;
      let globals =
        LocalId.Map.filter
          (fun id _ ->
            LocalId.Map.find_opt id !all = LocalId.Map.find_opt id !replaced)
          !globals
      in
      if LocalId.Map.is_empty globals then f
      else
        let visitor =
          object
            inherit [_] map_statement as super

            method! visit_statement_kind env st =
              match st with
              | Assign ({ kind = PlaceLocal id; _ }, _)
              | StorageLive id
              | StorageDead id
                when LocalId.Map.mem id globals -> Nop
              | _ -> super#visit_statement_kind env st

            method! visit_place env p =
              match p.kind with
              | PlaceLocal id when LocalId.Map.mem id globals ->
                  LocalId.Map.find id globals
              | _ -> super#visit_place env p
          end
        in
        let block = visitor#visit_block () body.body in
        { f with body = StructuredBody { body with body = block } }
  | _ -> f

(** Borrow the constants whose values contain borrows before the loops which
    read them:
    {[
      const NAMES: [&[u8]; 3] = [b"a", b"bc", b"def"];

      while i < 3 { .. NAMES[i] .. }

        ~~>

      let names = &NAMES;
      while i < 3 { .. names[i] .. }
    ]}
    Reading such a constant introduces loans for the borrows inside of it. In a
    loop, every iteration would do so, and we don't find a loop invariant. The
    value of a constant is known before the program runs, so it doesn't matter
    when we borrow it.

    This pass has to come after {!decompose_global_accesses}. *)
let borrow_globals_before_loops (_ : crate) (f : fun_decl) : fun_decl =
  (* [&T], where [T] is not itself a borrow: we can translate reading a [&T] in
     a loop *)
  let needs_update (ty : ty) : bool =
    match ty with
    | TRef (_, ty, RShared) | ty -> contains_visible_borrow ty
  in
  match f.body with
  | StructuredBody body ->
      let num_locals = List.length body.locals.locals in
      let borrows = ref [] in
      let visitor =
        object
          inherit [_] map_statement as super
          method! visit_Loop _ block = super#visit_Loop true block

          method! visit_Assign in_loop dest rv =
            match rv with
            | RvRef (({ kind = PlaceGlobal gref; ty } as p), BShared, _)
              when in_loop && needs_update ty ->
                let local =
                  match List.assoc_opt gref !borrows with
                  | Some (local, _) -> local
                  | None ->
                      let index =
                        LocalId.of_int (num_locals + List.length !borrows)
                      in
                      let local =
                        {
                          kind = PlaceLocal index;
                          ty = ty_erase_regions dest.ty;
                        }
                      in
                      borrows := (gref, (local, (p, rv))) :: !borrows;
                      local
                in
                Assign (dest, Use (Read local, NoRetag))
            | _ -> super#visit_Assign in_loop dest rv
        end
      in
      let block = visitor#visit_block false body.body in
      if !borrows = [] then f
      else
        let borrows = List.rev_map snd !borrows in
        let span = f.item_meta.span in
        let locals =
          List.map
            (fun ((local : place), _) ->
              let index =
                match local.kind with
                | PlaceLocal index -> index
                | _ -> [%internal_error] span
              in
              {
                index;
                local_ty = local.ty;
                name = None;
                span;
                is_mutable = true;
                borrowck_constraints = [];
                drop_flag_for = None;
              })
            borrows
        in
        let statements =
          List.map
            (fun (local, (_, rv)) ->
              {
                span;
                statement_id = StatementId.zero;
                kind = Assign (local, rv);
                comments_before = [];
              })
            borrows
        in
        let body =
          {
            body with
            body = { block with statements = statements @ block.statements };
            locals = { body.locals with locals = body.locals.locals @ locals };
          }
        in
        { f with body = StructuredBody body }
  | _ -> f

(** Charon introduces vtables for the traits which support dyn. We do not want
    to translate the corresponding type and global declarations. Moreover, the
    presence of those declarations leads to mutually recursive groups of traits
    and types. This micro-pass filters these definitions. *)
let remove_vtables (crate : crate) : crate =
  let global_src_is_vtable (src : global_source) : bool =
    match src with
    | VTableInstanceGlobal _ -> true
    | _ -> false
  in
  let fun_src_is_vtable (src : fun_source) : bool =
    match src with
    | VTableShimFun -> true
    | GlobalInitializerFun global -> (
        match GlobalDecls.find_opt global.id crate.global_decls with
        | Some global -> global_src_is_vtable global.src
        | None -> false)
    | _ -> false
  in
  let type_src_is_vtable (src : type_source) : bool =
    match src with
    | VTableType _ -> true
    | _ -> false
  in

  (* Filter the groups.

     We detect mixed groups which combine trait declarations and their corresponding
     vtable types, and remove the vtable types (and convert the group to a homogeneous
     group if possible). We also filter the globals (and the functions corresponding
     to their implementation) introduced for the vtables.
  *)
  let declarations =
    List.filter_map
      (fun (g : declaration_group) ->
        match g with
        | GlobalGroup g -> (
            (* Filter the vtables *)
            let keep (id : global_decl_id) : bool =
              match GlobalDecls.find_opt id crate.global_decls with
              | None -> true
              | Some d -> not (global_src_is_vtable d.src)
            in
            match g with
            | RecGroup ids ->
                let ids = List.filter keep ids in
                if ids <> [] then Some (GlobalGroup (RecGroup ids)) else None
            | NonRecGroup id ->
                if keep id then Some (GlobalGroup (NonRecGroup id)) else None)
        | FunGroup g -> (
            (* Filter the vtables *)
            let keep (id : fun_decl_id) : bool =
              match FunDecls.find_opt id crate.fun_decls with
              | None -> true
              | Some d -> not (fun_src_is_vtable d.src)
            in
            match g with
            | RecGroup ids ->
                let ids = List.filter keep ids in
                if ids <> [] then Some (FunGroup (RecGroup ids)) else None
            | NonRecGroup id ->
                if keep id then Some (FunGroup (NonRecGroup id)) else None)
        | TypeGroup g -> (
            (* Filter the vtables *)
            let keep (id : type_decl_id) : bool =
              match TypeDecls.find_opt id crate.type_decls with
              | None -> true
              | Some d -> not (type_src_is_vtable d.src)
            in
            match g with
            | RecGroup ids ->
                let ids = List.filter keep ids in
                if ids <> [] then Some (TypeGroup (RecGroup ids)) else None
            | NonRecGroup id ->
                if keep id then Some (TypeGroup (NonRecGroup id)) else None)
        | MixedGroup g -> (
            (* If the group is a mutually recursive group, filter the vtable types
               and check if the resulting group is only made of trait declarations.

               TODO: we should check whether the resulting group is recursive or not.
            *)
            match g with
            | RecGroup ids ->
                let keep (id : type_decl_id) : bool =
                  match TypeDecls.find_opt id crate.type_decls with
                  | None -> true
                  | Some d -> not (type_src_is_vtable d.src)
                in
                let ids =
                  List.filter
                    (fun (id : item_id) ->
                      match id with
                      | IdType id -> keep id
                      | _ -> true)
                    ids
                in
                (* Note that the resulting group shouldn't be empty, but we can
                   still support this case *)
                if ids = [] then None
                else if
                  List.for_all
                    (fun (id : item_id) ->
                      match id with
                      | IdTraitDecl _ -> true
                      | _ -> false)
                    ids
                then
                  (* There only remains trait ids *)
                  let ids =
                    List.map
                      (fun (id : item_id) ->
                        match id with
                        | IdTraitDecl id -> id
                        | _ -> raise (Failure "Unreachable"))
                      ids
                  in
                  (* If the resulting group is a singleton, check whether
                     it is recursive *)
                  match ids with
                  | [ id ] ->
                      let is_rec =
                        match TraitDecls.find_opt id crate.trait_decls with
                        | None ->
                            (* don't know so by default we consider it to be recursive *)
                            true
                        | Some d ->
                            (* We count the number of occurrences of the id of the trait
                             decl itself - if it's > 1 then it means it is recursive
                             (there is one occurrence for the [def_id] field) *)
                            let found = ref 0 in
                            let visitor =
                              object (self)
                                inherit [_] iter_trait_decl

                                method! visit_trait_ref_contents _
                                    { kind; trait_decl_ref = _ } =
                                  (* We ignore the [trait_decl_ref] which refer
                                     to the trait declaration itself if this is
                                     an occurrence of [Self] *)
                                  self#visit_trait_ref_kind () kind

                                method! visit_trait_decl_id _ id' =
                                  if id' = id then found := !found + 1
                              end
                            in
                            visitor#visit_trait_decl () { d with vtable = None };
                            !found > 1
                      in
                      if is_rec then Some (TraitDeclGroup (RecGroup [ id ]))
                      else Some (TraitDeclGroup (NonRecGroup id))
                  | _ -> Some (TraitDeclGroup (RecGroup ids))
                else Some (MixedGroup (RecGroup ids))
            | _ -> Some (MixedGroup g))
        | _ -> Some g)
      (Option.get crate.declarations)
  in

  (* *)
  let type_decls =
    TypeDecls.filter
      (fun _ (d : type_decl) -> not (type_src_is_vtable d.src))
      crate.type_decls
  in

  let global_decls =
    GlobalDecls.filter
      (fun _ (d : global_decl) -> not (global_src_is_vtable d.src))
      crate.global_decls
  in

  let fun_decls =
    FunDecls.filter
      (fun _ (d : fun_decl) -> not (fun_src_is_vtable d.src))
      crate.fun_decls
  in

  let trait_decls =
    TraitDecls.map
      (fun (d : trait_decl) ->
        (* Remove the vtable *)
        { d with vtable = None })
      crate.trait_decls
  in

  {
    crate with
    declarations = Some declarations;
    type_decls;
    global_decls;
    fun_decls;
    trait_decls;
  }

let name_is_valid (n : string) : bool =
  let is_valid_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_'
  in
  String.for_all is_valid_char n

(** The basename introduced by Charon for impl types (see
    https://github.com/AeneasVerif/charon/issues/1013) is an invalid name: we
    detect this case here and use a valid name instead. As it only happens for
    inputs of type `impl Trait` we use `Impl` as a basename. *)
let rename_type_vars (crate : crate) : crate =
  let visitor =
    object
      inherit [_] map_crate as super

      method! visit_generic_params env generics =
        (* Explore the types and rename them *)
        let num_renames =
          List.length
            (List.filter
               (fun (p : type_param) -> not (name_is_valid p.name))
               generics.types)
        in
        let rename =
          if num_renames > 1 then (
            let index = ref 0 in
            fun () ->
              let i = !index in
              index := !index + 1;
              "Impl" ^ string_of_int i)
          else fun () -> "Impl"
        in
        let types =
          List.map
            (fun (p : type_param) ->
              let name = if name_is_valid p.name then p.name else rename () in
              { p with name })
            generics.types
        in
        super#visit_generic_params env { generics with types }
    end
  in
  visitor#visit_crate () crate

(** Simplify calls to:
    - the blanket [IntoIterator::into_iter] implementation (we replace it with
      an assignment)
    - the blanket [TryInto::try_into] implementation (we replace it with a call
      to the [try_from] method of the required [TryFrom] clause)

    TODO: remove once we have partial monomorphization *)
let simplify_trait_calls (crate : crate) : crate =
  (* Create a map from pattern to method *)
  (* Blanket definition for [into_iter] *)
  let into_iter_pat =
    NameMatcher.parse_pattern
      "core::iter::traits::collect::{core::iter::traits::collect::IntoIterator<@I, \
       @Item, @I>}::into_iter"
  in
  (* Blanket definition for [try_into] *)
  let try_into_pat =
    NameMatcher.parse_pattern
      "core::convert::{core::convert::TryInto<@T, @U, @Error>}::try_into"
  in
  let match_pattern = ExtractName.match_name crate in
  let is_blanket_into_iter = match_pattern into_iter_pat in
  let is_blanket_try_into = match_pattern try_into_pat in

  let try_replace_call (super_visit : unit -> statement_kind) (span : Meta.span)
      (call : call) (dest : place) (on_unwind : block) : statement_kind =
    match call.func with
    | FnOpRegular { kind = Fun fid; generics } -> (
        match FunDecls.find_opt fid crate.fun_decls with
        | Some d
          when List.length generics.trait_refs > 0 && List.length call.args > 0
          ->
            if is_blanket_into_iter d.item_meta.name then (
              (* Replace the call by an assignment *)
              [%sanity_check] span (List.length call.args = 1);
              let arg = Use (List.hd call.args, NoRetag) in
              Assign (dest, arg))
            else if is_blanket_try_into d.item_meta.name then (
              [%ldebug
                "- call: " ^ call_to_string crate call ^ "\n- generics: "
                ^ generic_args_to_string crate generics];
              (* There should be a single trait ref implementing [TryFrom] *)
              match generics.trait_refs with
              | [ trait_ref ] -> (
                  [%sanity_check] span (trait_ref.binder_regions = []);
                  (* There are two cases depending on whether this is an impl or not *)
                  match trait_ref.binder_value.kind with
                  | TraitImpl { id = impl_id; generics = impl_generics } ->
                      (* Lookup the impl to retrieve the method id *)
                      let impl =
                        [%unwrap_with_span] span
                          (TraitImpls.find_opt impl_id crate.trait_impls)
                          "Internal error"
                      in
                      (* The TryFrom trait has a single method (try_from) *)
                      let method_ref =
                        [%unwrap_with_span] span
                          (List.nth_opt
                             (TraitMethodId.Map.values impl.methods)
                             0)
                          "Internal error"
                      in

                      [%sanity_check] span
                        (method_ref.binder_params = empty_generic_params);

                      [%ldebug
                        "- call: " ^ call_to_string crate call
                        ^ "\n- generics: "
                        ^ generic_args_to_string crate generics
                        ^ "\n- impl.generic_params: "
                        ^ generic_params_to_string crate impl.generics
                        ^ "\n- impl_generics: "
                        ^ generic_args_to_string crate impl_generics
                        ^ "\n- method_ref.binder_params: "
                        ^ generic_params_to_string crate
                            method_ref.binder_params
                        ^ "\n- method_ref.binder_value: "
                        ^ fun_decl_ref_to_string crate method_ref.binder_value
                        ^ "\n "];

                      (* Instantiate *)
                      let subst =
                        [%add_loc] Substitute.make_subst_from_generics
                          (Some span) impl.generics impl_generics
                          (UnknownTrait "UNREACHABLE")
                      in
                      let generics =
                        Substitute.generic_args_substitute subst
                          method_ref.binder_value.generics
                      in

                      (* *)
                      let kind = Fun method_ref.binder_value.id in
                      let func = FnOpRegular { kind; generics } in
                      Call ({ call with func }, dest, on_unwind)
                  | _ ->
                      (* TODO: *)
                      super_visit ())
              | _ -> [%internal_error] span)
            else super_visit ()
        | _ -> super_visit ())
    | _ -> super_visit ()
  in

  (* The map visitor to simplify the calls *)
  let visitor =
    object
      inherit [_] map_crate as super

      (* Keep track of the last span *)
      method! visit_statement _ st = super#visit_statement (Some st.span) st

      method! visit_Call span call dest on_unwind =
        try_replace_call
          (fun _ -> super#visit_Call span call dest on_unwind)
          (Option.get span) call dest on_unwind
    end
  in
  let crate = visitor#visit_crate None crate in

  (* Re-compute the set of used trait impls and fun declarations: by simplifying
     the calls we may have filtered some annoying ones

     Remark: the way we explore the crate is slightly approximative below.
     We should improve it.
  *)
  let used_impls = ref TraitImplId.TreeSet.empty in
  let impls_to_explore = ref [] in
  let used_funs = ref FunDeclId.TreeSet.empty in

  (* An explicit Charon --start-from is a root even in a dependency. It need
     not have any incoming calls from the local crate. *)
  let visitor =
    object
      inherit [_] iter_statement

      method! visit_trait_impl_id _ id =
        if not (TraitImplId.TreeSet.mem id !used_impls) then (
          used_impls := TraitImplId.TreeSet.add id !used_impls;
          impls_to_explore := id :: !impls_to_explore)

      method! visit_fun_decl_id _ id =
        used_funs := FunDeclId.TreeSet.add id !used_funs
    end
  in
  FunDecls.iter
    (fun _ (f : fun_decl) ->
      if f.item_meta.is_local || f.item_meta.started_from then
        visitor#visit_fun_decl_id () f.def_id;
      match f.body with
      | StructuredBody body -> visitor#visit_block () body.body
      | TargetDispatchBody targets ->
          List.iter
            (fun ((_ : string), (fdr : Types.fun_decl_ref)) ->
              visitor#visit_fun_decl_id () fdr.id)
            targets
      | _ -> ())
    crate.fun_decls;

  GlobalDecls.iter
    (fun _ (d : global_decl) -> visitor#visit_constant_expr () d.value)
    crate.global_decls;

  TraitDecls.iter
    (fun _ (d : trait_decl) ->
      TraitMethodId.Map.iter
        (fun _ (d : trait_method binder) ->
          Option.iter
            (fun (default : fun_decl_ref) ->
              visitor#visit_fun_decl_id () default.id)
            d.binder_value.default)
        d.methods)
    crate.trait_decls;

  (* Add local and explicitly selected trait impls. *)
  TraitImpls.iter
    (fun _ (d : trait_impl) ->
      if d.item_meta.is_local || d.item_meta.started_from then
        visitor#visit_trait_impl_id () d.def_id)
    crate.trait_impls;

  (* Explore the impls *)
  while !impls_to_explore <> [] do
    let id = List.hd !impls_to_explore in
    impls_to_explore := List.tl !impls_to_explore;
    match TraitImpls.find_opt id crate.trait_impls with
    | None -> ()
    | Some impl ->
        List.iter
          (visitor#visit_region_binder visitor#visit_trait_ref ())
          impl.implied_trait_refs;
        TraitMethodId.Map.iter
          (fun _ (x : fun_decl_ref binder) ->
            visitor#visit_fun_decl_id () x.binder_value.id)
          impl.methods
  done;

  (* Filter the declaration groups we want to extract *)
  let keep_group (gr : declaration_group) : bool =
    match gr with
    | TraitImplGroup (NonRecGroup id) ->
        if TraitImplId.TreeSet.mem id !used_impls then true else false
    | TraitImplGroup (RecGroup ids) ->
        if List.exists (fun id -> TraitImplId.TreeSet.mem id !used_impls) ids
        then true
        else false
    | FunGroup (NonRecGroup id) ->
        if FunDeclId.TreeSet.mem id !used_funs then true else false
    | FunGroup (RecGroup ids) ->
        if List.exists (fun id -> FunDeclId.TreeSet.mem id !used_funs) ids then
          true
        else false
    | _ -> true
  in
  let declarations =
    Some (List.filter keep_group (Option.get crate.declarations))
  in

  (* *)
  { crate with declarations }

(** A closure that captures [arg: &'static T] by shared reference stores
    [&'env &'static T]. Charon may introduce a second, unrelated parameter for
    the inner reference. This makes returning the captured value to a function
    expecting a static reference fail when ending that parameter.

    Trust the enclosing Rust signature only for a direct, immutable input
    capture with a unique construction. Do not infer a static lifetime from the
    closure's return type or from the call requiring it. *)
let recover_static_capture (crate : crate) =
  let seen = ref TypeDeclId.TreeSet.empty in
  let repairs = ref TypeDeclId.TreeMap.empty in
  let inspect args (previous : statement_kind option) (st : statement) =
    match st.kind with
    | Assign (_, Aggregate (AggregatedAdt ({ id; _ }, None, None), operands))
      -> (
        match TypeDecls.find_opt id crate.type_decls with
        | Some
            {
              src = ClosureType _;
              kind =
                Struct
                  [
                    ({
                       field_ty =
                         TRef
                           (outer, TRef (RVar (Free _), inner, RShared), RShared);
                       _;
                     } as field);
                  ];
              _;
            }
          when ty_no_regions inner ->
            if TypeDeclId.TreeSet.mem id !seen then
              repairs := TypeDeclId.TreeMap.remove id !repairs
            else (
              seen := TypeDeclId.TreeSet.add id !seen;
              match (previous, operands) with
              | ( Some
                    (Assign
                       ( { kind = PlaceLocal tmp; _ },
                         RvRef ({ kind = PlaceLocal arg; _ }, BShared, _) )),
                  [ Move { kind = PlaceLocal moved; _ } ] )
                when tmp = moved ->
                  let captured = TRef (RStatic, inner, RShared) in
                  if List.assoc_opt arg args = Some captured then
                    let field_ty = TRef (outer, captured, RShared) in
                    repairs :=
                      TypeDeclId.TreeMap.add id { field with field_ty } !repairs
              | _ -> ())
        | _ -> ())
    | _ -> ()
  in
  FunDecls.iter
    (fun _ (f : fun_decl) ->
      match f.body with
      | StructuredBody body
        when body.locals.arg_count = List.length f.signature.inputs ->
          let locals =
            Collections.List.prefix body.locals.arg_count
              (List.tl body.locals.locals)
          in
          let args =
            List.combine locals f.signature.inputs
            |> List.filter_map (fun ((l : local), ty) ->
                   match ty with
                   | TRef (RStatic, _, RShared) when not l.is_mutable ->
                       Some (l.index, ty)
                   | _ -> None)
          in
          let visitor =
            object
              inherit [_] iter_statement as super

              method! visit_block () b =
                let previous = ref None in
                List.iter
                  (fun (st : statement) ->
                    inspect args !previous st;
                    previous := Some st.kind)
                  b.statements;
                super#visit_block () b
            end
          in
          visitor#visit_block () body.body
      | _ -> ())
    crate.fun_decls;
  let type_decls =
    TypeDecls.map
      (fun (d : type_decl) ->
        match TypeDeclId.TreeMap.find_opt d.def_id !repairs with
        | Some field -> { d with kind = Struct [ field ] }
        | None -> d)
      crate.type_decls
  in
  { crate with type_decls }

(** Does an item outside of a group use an item of the group? *)
let is_item_used (crate : crate) (in_group : item_id -> bool) : bool =
  let exception Found in
  let check id = if in_group id then raise Found in
  let visitor =
    object
      inherit [_] iter_crate
      method! visit_type_decl_id _ id = check (IdType id)
      method! visit_fun_decl_id _ id = check (IdFun id)
      method! visit_trait_impl_id _ id = check (IdTraitImpl id)
    end
  in
  try
    FunDecls.iter
      (fun id d ->
        if not (in_group (IdFun id)) then visitor#visit_fun_decl () d)
      crate.fun_decls;
    TypeDecls.iter
      (fun id d ->
        if not (in_group (IdType id)) then visitor#visit_type_decl () d)
      crate.type_decls;
    TraitImpls.iter
      (fun id d ->
        if not (in_group (IdTraitImpl id)) then visitor#visit_trait_impl () d)
      crate.trait_impls;
    TraitDecls.iter (fun _ d -> visitor#visit_trait_decl () d) crate.trait_decls;
    GlobalDecls.iter
      (fun _ d -> visitor#visit_global_decl () d)
      crate.global_decls;
    false
  with Found -> true

(** Remove a group of items *)
let remove_items (crate : crate) (in_group : item_id -> bool) : crate =
  let filter : type a.
      (a -> item_id) -> a g_declaration_group -> a g_declaration_group option =
   fun mk g ->
    match g with
    | NonRecGroup id -> if in_group (mk id) then None else Some g
    | RecGroup ids -> (
        match List.filter (fun id -> not (in_group (mk id))) ids with
        | [] -> None
        | ids -> Some (RecGroup ids))
  in
  let declarations =
    Option.map
      (List.filter_map (fun (g : declaration_group) ->
           match g with
           | TypeGroup g ->
               Option.map
                 (fun g -> TypeGroup g)
                 (filter (fun id -> IdType id) g)
           | FunGroup g ->
               Option.map (fun g -> FunGroup g) (filter (fun id -> IdFun id) g)
           | TraitImplGroup g ->
               Option.map
                 (fun g -> TraitImplGroup g)
                 (filter (fun id -> IdTraitImpl id) g)
           | TraitDeclGroup g ->
               Option.map
                 (fun g -> TraitDeclGroup g)
                 (filter (fun id -> IdTraitDecl id) g)
           | MixedGroup g ->
               Option.map (fun g -> MixedGroup g) (filter (fun id -> id) g)
           | g -> Some g))
      crate.declarations
  in
  {
    crate with
    declarations;
    type_decls =
      TypeDecls.filter (fun id _ -> not (in_group (IdType id))) crate.type_decls;
    fun_decls =
      FunDecls.filter (fun id _ -> not (in_group (IdFun id))) crate.fun_decls;
    trait_impls =
      TraitImpls.filter
        (fun id _ -> not (in_group (IdTraitImpl id)))
        crate.trait_impls;
  }

(** Remove the definitions of some closures (the types, the implementations of
    the [Fn*] traits, and their methods), if we do not use them anymore. *)
let remove_unused_closures (closures : TypeDeclId.TreeSet.t) (crate : crate) :
    crate =
  let impls_of (d : type_decl) : TraitImplId.TreeSet.t =
    match d.src with
    | ClosureType info ->
        [ Some info.fn_once_impl; info.fn_mut_impl; info.fn_impl ]
        |> List.filter_map
             (Option.map (fun (r : trait_impl_ref region_binder) ->
                  r.binder_value.id))
        |> TraitImplId.TreeSet.of_list
    | _ -> TraitImplId.TreeSet.empty
  in
  (* The definitions introduced for a closure *)
  let is_in_closure (d : type_decl) (item : item_id) : bool =
    let impls = impls_of d in
    match item with
    | IdType id -> id = d.def_id
    | IdTraitImpl id -> TraitImplId.TreeSet.mem id impls
    | IdFun id -> (
        match FunDecls.find_opt id crate.fun_decls with
        | Some { src = TraitImplFun (r, _, _, _); _ } ->
            TraitImplId.TreeSet.mem r.id impls
        | _ -> false)
    | _ -> false
  in
  (* A closure can be used by another closure: repeat until we don't make any
     progress *)
  let rec remove_closures (crate : crate) =
    let unused =
      TypeDeclId.TreeSet.elements closures
      |> List.find_map (fun id ->
             match TypeDecls.find_opt id crate.type_decls with
             | Some d when not (is_item_used crate (is_in_closure d)) -> Some d
             | _ -> None)
    in
    match unused with
    | None -> crate
    | Some d -> remove_closures (remove_items crate (is_in_closure d))
  in
  remove_closures crate

(** Remove a method of a trait, if nothing calls it anymore.

    A declaration which we don't need can mention items which we don't support,
    such as the trait [Try] for [Iterator::try_for_each]. *)
let remove_unused_method (trait : trait_decl) (name : string) (crate : crate) :
    crate =
  let method_ids =
    TraitMethodId.Map.bindings trait.methods
    |> List.filter_map (fun (id, (m : trait_method binder)) ->
           if m.binder_value.name = name then Some id else None)
  in
  match method_ids with
  | [ method_id ] ->
      let called =
        let exception Found in
        let visitor =
          object
            inherit [_] iter_crate as super

            method! visit_fn_ptr env f =
              (match f.kind with
              | TraitMethod (tr, id)
                when tr.trait_decl_ref.id = trait.def_id && id = method_id ->
                  raise Found
              | _ -> ());
              super#visit_fn_ptr env f
          end
        in
        try
          visitor#visit_crate () crate;
          false
        with Found -> true
      in
      (* The default method and its copies in the implementations *)
      let removed (d : fun_decl) : bool =
        match (d.src, d.body) with
        | _, StructuredBody _ -> false
        | ( ( TraitDefaultFun (trait_ref, id)
            | TraitImplFun (_, trait_ref, id, _) ),
            _ ) -> trait_ref.id = trait.def_id && id = method_id
        | _ -> false
      in
      let removed_ids =
        FunDecls.fold
          (fun id d ids ->
            if removed d then FunDeclId.TreeSet.add id ids else ids)
          crate.fun_decls FunDeclId.TreeSet.empty
      in
      let in_group = function
        | IdFun id -> FunDeclId.TreeSet.mem id removed_ids
        | _ -> false
      in
      let without methods = TraitMethodId.Map.remove method_id methods in
      let crate' =
        {
          crate with
          trait_decls =
            TraitDecls.map
              (fun (d : trait_decl) ->
                if d.def_id = trait.def_id then
                  { d with methods = without d.methods }
                else d)
              crate.trait_decls;
          trait_impls =
            TraitImpls.map
              (fun (d : trait_impl) ->
                if d.impl_trait.id = trait.def_id then
                  { d with methods = without d.methods }
                else d)
              crate.trait_impls;
        }
      in
      if called || is_item_used crate' in_group then crate
      else remove_items crate' in_group
  | _ -> crate

(** Do not declare the trait [Try], if nothing uses it.

    [Try] and [Residual] are mutually recursive, which we don't support. A crate
    that only uses the operator [?] doesn't need them: Charon directly calls
    functions such as [Option::branch]. But they are also declared for the calls
    that we just replaced, and for the functions that we don't translate. *)
let remove_unused_try_trait (crate : crate) : crate =
  let pattern = NameMatcher.parse_pattern "core::ops::try_trait::Try" in
  match
    List.find_opt
      (fun (d : trait_decl) ->
        ExtractName.match_name crate pattern d.item_meta.name)
      (TraitDecls.values crate.trait_decls)
  with
  | None -> crate
  | Some trait ->
      (* The traits, and the implementations from libraries, that some items
           use directly *)
      let uses visit : item_id list =
        let ids = ref [] in
        let visitor =
          object
            inherit [_] iter_crate
            method! visit_item_meta _ _ = ()
            method! visit_fun_source _ _ = ()
            method! visit_global_source _ _ = ()
            method! visit_trait_decl_id _ id = ids := IdTraitDecl id :: !ids
            method! visit_trait_impl_id _ id = ids := IdTraitImpl id :: !ids
          end
        in
        visit visitor;
        !ids
      in
      (* Add what these items use themselves *)
      let rec close (reached : Meta.AnyDeclIdSet.t) (ids : item_id list) :
          Meta.AnyDeclIdSet.t =
        match ids with
        | [] -> reached
        | id :: ids when Meta.AnyDeclIdSet.mem id reached -> close reached ids
        | id :: ids ->
            let next =
              match id with
              | IdTraitDecl id -> (
                  match TraitDecls.find_opt id crate.trait_decls with
                  | Some d -> uses (fun v -> v#visit_trait_decl () d)
                  | None -> [])
              | IdTraitImpl id -> (
                  match TraitImpls.find_opt id crate.trait_impls with
                  | Some d -> uses (fun v -> v#visit_trait_impl () d)
                  | None -> [])
              | _ -> []
            in
            close (Meta.AnyDeclIdSet.add id reached) (next @ ids)
      in
      let close = close Meta.AnyDeclIdSet.empty in
      (* The trait, what it uses, and their implementations *)
      let candidates =
        let traits = close [ IdTraitDecl trait.def_id ] in
        TraitImpls.fold
          (fun id (d : trait_impl) ids ->
            if
              (not d.item_meta.is_local)
              && Meta.AnyDeclIdSet.mem (IdTraitDecl d.impl_trait.id) traits
            then Meta.AnyDeclIdSet.add (IdTraitImpl id) ids
            else ids)
          crate.trait_impls traits
      in
      let is_candidate id = Meta.AnyDeclIdSet.mem id candidates in
      (* The tables of the crate also contain items which it doesn't use: only
           the declaration groups matter *)
      let declared =
        let ids mk = function
          | NonRecGroup id -> [ mk id ]
          | RecGroup ids -> List.map mk ids
        in
        Option.value crate.declarations ~default:[]
        |> List.concat_map (function
             | TypeGroup g -> ids (fun id -> IdType id) g
             | FunGroup g -> ids (fun id -> IdFun id) g
             | GlobalGroup g -> ids (fun id -> IdGlobal id) g
             | TraitDeclGroup g -> ids (fun id -> IdTraitDecl id) g
             | TraitImplGroup g -> ids (fun id -> IdTraitImpl id) g
             | MixedGroup g -> ids (fun id -> id) g)
        |> List.filter (fun id -> not (is_candidate id))
      in
      let used =
        close
          (uses (fun v ->
               List.iter
                 (function
                   | IdType id ->
                       Option.iter (v#visit_type_decl ())
                         (TypeDecls.find_opt id crate.type_decls)
                   | IdFun id ->
                       Option.iter (v#visit_fun_decl ())
                         (FunDecls.find_opt id crate.fun_decls)
                   | IdGlobal id ->
                       Option.iter (v#visit_global_decl ())
                         (GlobalDecls.find_opt id crate.global_decls)
                   | IdTraitDecl id ->
                       Option.iter (v#visit_trait_decl ())
                         (TraitDecls.find_opt id crate.trait_decls)
                   | IdTraitImpl id ->
                       Option.iter (v#visit_trait_impl ())
                         (TraitImpls.find_opt id crate.trait_impls))
                 declared))
      in
      let ordered =
        remove_items crate (fun id ->
            is_candidate id && not (Meta.AnyDeclIdSet.mem id used))
      in
      { crate with declarations = ordered.declarations }

(** Move declarations so that the functions in [callers] come after the ones
    they now use.

    When a pass introduces a call to a function, this function may be declared
    after the caller. [callers] maps the callers to the functions they now call.
    We only move those functions, together with what they depend on. The
    declaration groups omit the items which were not used before: add them if
    necessary. *)
let reorder_new_callees (callers : item_id list FunDeclId.TreeMap.t)
    (crate : crate) : crate =
  let items (g : declaration_group) : item_id list =
    let ids mk = function
      | NonRecGroup id -> [ mk id ]
      | RecGroup ids -> List.map mk ids
    in
    match g with
    | TypeGroup g -> ids (fun id -> IdType id) g
    | FunGroup g -> ids (fun id -> IdFun id) g
    | GlobalGroup g -> ids (fun id -> IdGlobal id) g
    | TraitDeclGroup g -> ids (fun id -> IdTraitDecl id) g
    | TraitImplGroup g -> ids (fun id -> IdTraitImpl id) g
    | MixedGroup g -> ids (fun id -> id) g
  in
  let dependencies (item : item_id) : item_id list =
    let deps = ref [] in
    let add id = deps := id :: !deps in
    let visitor =
      object
        inherit [_] iter_crate

        (* The source of a method mentions the implementation, which itself
           comes after the method *)
        method! visit_fun_source _ _ = ()
        method! visit_type_decl_id _ id = add (IdType id)
        method! visit_fun_decl_id _ id = add (IdFun id)
        method! visit_global_decl_id _ id = add (IdGlobal id)
        method! visit_trait_decl_id _ id = add (IdTraitDecl id)
        method! visit_trait_impl_id _ id = add (IdTraitImpl id)
      end
    in
    (match item with
    | IdType id ->
        Option.iter
          (visitor#visit_type_decl ())
          (TypeDecls.find_opt id crate.type_decls)
    | IdFun id ->
        Option.iter
          (visitor#visit_fun_decl ())
          (FunDecls.find_opt id crate.fun_decls)
    | IdGlobal id ->
        Option.iter
          (visitor#visit_global_decl ())
          (GlobalDecls.find_opt id crate.global_decls)
    | IdTraitDecl id ->
        Option.iter
          (visitor#visit_trait_decl ())
          (TraitDecls.find_opt id crate.trait_decls)
    | IdTraitImpl id ->
        Option.iter
          (visitor#visit_trait_impl ())
          (TraitImpls.find_opt id crate.trait_impls));
    List.rev !deps
  in
  let exists (item : item_id) : bool =
    match item with
    | IdType id -> Option.is_some (TypeDecls.find_opt id crate.type_decls)
    | IdFun id -> Option.is_some (FunDecls.find_opt id crate.fun_decls)
    | IdGlobal id -> Option.is_some (GlobalDecls.find_opt id crate.global_decls)
    | IdTraitDecl id ->
        Option.is_some (TraitDecls.find_opt id crate.trait_decls)
    | IdTraitImpl id ->
        Option.is_some (TraitImpls.find_opt id crate.trait_impls)
  in
  let reorder (groups : declaration_group list) : declaration_group list =
    let groups = Array.of_list groups in
    let positions = Hashtbl.create 16 in
    Array.iteri
      (fun i g ->
        List.iter (fun id -> Hashtbl.replace positions id i) (items g))
      groups;
    let visited = Array.make (Array.length groups) false in
    let sorted = ref [] in
    let added = Hashtbl.create 16 in
    let rec emit_item (id : item_id) =
      match Hashtbl.find_opt positions id with
      | Some i when not visited.(i) ->
          visited.(i) <- true;
          List.iter
            (fun id -> List.iter emit_item (dependencies id))
            (items groups.(i));
          sorted := groups.(i) :: !sorted
      | Some _ -> ()
      | None ->
          if exists id && not (Hashtbl.mem added id) then (
            Hashtbl.add added id ();
            let deps = dependencies id in
            List.iter emit_item deps;
            let is_opaque =
              match id with
              | IdFun id -> (
                  match FunDecls.find_opt id crate.fun_decls with
                  | Some { body = OpaqueBody; _ } -> true
                  | _ -> false)
              | _ -> false
            in
            let group mk id =
              if List.mem (mk id) deps && not is_opaque then RecGroup [ id ]
              else NonRecGroup id
            in
            let group =
              match id with
              | IdType id -> TypeGroup (group (fun id -> IdType id) id)
              | IdFun id -> FunGroup (group (fun id -> IdFun id) id)
              | IdGlobal id -> GlobalGroup (group (fun id -> IdGlobal id) id)
              | IdTraitDecl id ->
                  TraitDeclGroup (group (fun id -> IdTraitDecl id) id)
              | IdTraitImpl id ->
                  TraitImplGroup (group (fun id -> IdTraitImpl id) id)
            in
            sorted := group :: !sorted)
    in
    Array.iteri
      (fun i g ->
        if not visited.(i) then (
          visited.(i) <- true;
          List.iter
            (function
              | IdFun id ->
                  FunDeclId.TreeMap.find_opt id callers
                  |> Option.iter (List.iter emit_item)
              | _ -> ())
            (items g);
          sorted := g :: !sorted))
      groups;
    List.rev !sorted
  in
  { crate with declarations = Option.map reorder crate.declarations }

(** Charon can erase lifetimes in the type arguments it adds for the associated
    types of the trait clauses. For instance, in:
    {[
      pub struct Chunks<'l>(SmallVec<[Chunk<'l>; 8]>);
    ]}
    the type of the field becomes [SmallVec<[Chunk<'l>; 8], Chunk<'_>>], where
    the second argument stands for [<[Chunk<'l>; 8] as Array>::Item]. If all the
    types which occur in the other arguments and are equal to the erased one, up
    to the lifetimes, are the same, the associated type can only be this one. *)
let recover_lifted_regions (crate : crate) : crate =
  let ty_has_erased_regions (ty : ty) : bool =
    let exception Found in
    let visitor =
      object
        inherit [_] iter_ty
        method! visit_RErased _ = raise Found
      end
    in
    try
      visitor#visit_ty () ty;
      false
    with Found -> true
  in
  let candidates (erased : ty) (args : ty list) : ty list =
    let found = ref [] in
    let visitor =
      object
        inherit [_] iter_ty as super

        method! visit_ty env ty =
          if
            ty_erase_regions ty = erased
            && ty_is_rty ty
            && not (List.mem ty !found)
          then found := ty :: !found;
          super#visit_ty env ty
      end
    in
    List.iter (visitor#visit_ty ()) args;
    !found
  in
  let visitor =
    object
      inherit [_] map_ty as super

      method! visit_TAdt env tref =
        match super#visit_TAdt env tref with
        | TAdt ({ generics = { types = _ :: _ :: _ as types; _ }; _ } as tref)
          when List.exists ty_has_erased_regions types ->
            (* Recover the types from the outside in *)
            let recover =
              object
                inherit [_] map_ty as super

                method! visit_ty env ty =
                  if not (ty_has_erased_regions ty) then ty
                  else
                    match candidates (ty_erase_regions ty) types with
                    | [ ty ] -> ty
                    | _ -> super#visit_ty env ty
              end
            in
            let types = List.map (recover#visit_ty ()) types in
            TAdt { tref with generics = { tref.generics with types } }
        | ty -> ty
    end
  in
  let update_ty ty =
    if ty_has_erased_regions ty then visitor#visit_ty () ty else ty
  in
  let update_field (f : field) = { f with field_ty = update_ty f.field_ty } in
  let update_type_decl (d : type_decl) =
    let kind =
      match d.kind with
      | Struct fields -> Struct (List.map update_field fields)
      | Enum variants ->
          Enum
            (List.map
               (fun (v : variant) ->
                 { v with fields = List.map update_field v.fields })
               variants)
      | kind -> kind
    in
    { d with kind }
  in
  let update_fun_decl (f : fun_decl) =
    let inputs = List.map update_ty f.signature.inputs in
    let output = update_ty f.signature.output in
    { f with signature = { f.signature with inputs; output } }
  in
  {
    crate with
    type_decls = TypeDecls.map update_type_decl crate.type_decls;
    fun_decls = FunDecls.map update_fun_decl crate.fun_decls;
  }

(** Charon turns [array[i]] into a call to [Index::index] or
    [IndexMut::index_mut]. It finds the implementations for slices, on which the
    ones for arrays rely, by the type they are for, and gives up if there are
    several. This is the case as soon as a crate implements [Index<Id>] for
    [[T]], for its own type [Id]. Look for the implementation of the standard
    library and introduce the call here. *)
let desugar_array_indexing (crate : crate) : crate =
  let callees = ref FunDeclId.TreeMap.empty in
  let exception Found in
  let has_index =
    object
      inherit [_] iter_statement
      method! visit_ProjIndex _ _ _ = raise Found
    end
  in
  let std_fun name =
    let pat = NameMatcher.parse_pattern name in
    FunDecls.fold
      (fun _ (d : fun_decl) acc ->
        if
          acc = None && (not d.item_meta.is_local)
          && ExtractName.match_name crate pat d.item_meta.name
        then Some d
        else acc)
      crate.fun_decls None
  in
  let std_impl name =
    Option.bind (std_fun name) (fun (d : fun_decl) ->
        match d.src with
        | TraitImplFun (impl, _, _, _) -> Some impl.id
        | _ -> None)
  in
  (* The method for arrays, then the implementations it relies on *)
  let items mut =
    let tr, meth =
      if mut then ("IndexMut", "index_mut") else ("Index", "index")
    in
    let ( let* ) = Option.bind in
    let* array =
      std_fun
        ("core::array::{core::ops::index::" ^ tr ^ "<[@T; @N], @I, @O>}::"
       ^ meth)
    in
    let* slice =
      std_impl
        ("core::slice::index::{core::ops::index::" ^ tr ^ "<[@T], @I, @O>}::"
       ^ meth)
    in
    let* usize =
      std_impl
        ("core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
          @O>}::" ^ meth)
    in
    let trait id =
      Option.map
        (fun (d : trait_impl) -> d.impl_trait.id)
        (TraitImpls.find_opt id crate.trait_impls)
    in
    let* slice_trait = trait slice in
    let* usize_trait = trait usize in
    Some (array.def_id, (slice, slice_trait), (usize, usize_trait))
  in
  let shared_items = lazy (items false) in
  let mut_items = lazy (items true) in
  let lazy_items mut = Lazy.force (if mut then mut_items else shared_items) in
  let update (f : fun_decl) : fun_decl =
    match f.body with
    | StructuredBody body
      when try
             has_index#visit_block () body.body;
             false
           with Found -> true ->
        let new_locals = ref [] in
        let _, gen =
          LocalId.mk_stateful_generator_starting_at_id
            (LocalId.of_int (List.length body.locals.locals))
        in
        let transform (st : statement) : statement list =
          let new_statements = ref [] in
          let push kind =
            new_statements :=
              {
                span = st.span;
                statement_id = StatementId.zero;
                kind;
                comments_before = [];
              }
              :: !new_statements
          in
          let fresh ty : place =
            let index = gen () in
            let local_ty = ty_erase_regions ty in
            new_locals :=
              {
                index;
                local_ty;
                name = None;
                span = st.span;
                is_mutable = true;
                borrowck_constraints = [];
                drop_flag_for = None;
              }
              :: !new_locals;
            push (StorageLive index);
            { kind = PlaceLocal index; ty = local_ty }
          in
          (* The environment tells whether we access the place mutably *)
          let visitor =
            object (self)
              inherit [_] map_statement as super

              method! visit_place mut p =
                let items = lazy_items mut in
                match (p.kind, items) with
                | ( PlaceProjection
                      ( ({ ty = TArray (elem, len, _); _ } as base),
                        ProjIndex (index, false) ),
                    Some (array, slice, usize) ) ->
                    callees :=
                      FunDeclId.TreeMap.update f.def_id
                        (fun ids ->
                          Some
                            (IdFun array
                            :: IdTraitImpl (fst slice)
                            :: IdTraitImpl (fst usize)
                            :: Option.value ids ~default:[]))
                        !callees;
                    let base = self#visit_place mut base in
                    let elem = ty_erase_regions elem in
                    let usize_ty = mk_usize_ty in
                    let slice_ty = TSlice (elem, None) in
                    let bind binder_value : trait_ref region_binder =
                      { binder_regions = []; outlives = []; binder_value }
                    in
                    let trait_ref (id, trait) args trait_refs types : trait_ref
                        =
                      {
                        kind =
                          TraitImpl
                            {
                              id;
                              generics =
                                {
                                  empty_generic_args with
                                  types = args;
                                  trait_refs;
                                };
                            };
                        trait_decl_ref =
                          {
                            id = trait;
                            generics = { empty_generic_args with types };
                          };
                      }
                    in
                    let usize =
                      trait_ref usize [ elem ] [] [ usize_ty; slice_ty; elem ]
                    in
                    let slice =
                      trait_ref slice [ elem; usize_ty; elem ]
                        [ bind usize ]
                        [ slice_ty; usize_ty; elem ]
                    in
                    let generics =
                      {
                        regions = [ RErased ];
                        types = [ elem; usize_ty; elem ];
                        const_generics = [ len ];
                        trait_refs = [ bind slice ];
                      }
                    in
                    let kind = if mut then RMut else RShared in
                    let bkind = if mut then BMut else BShared in
                    let input = fresh (TRef (RErased, base.ty, kind)) in
                    push
                      (Assign
                         (input, RvRef (base, bkind, Constant mk_unit_const)));
                    let output = fresh (TRef (RErased, elem, kind)) in
                    let call =
                      {
                        func = FnOpRegular { kind = Fun array; generics };
                        args = [ Move input; index ];
                        safety = Inherit;
                      }
                    in
                    let unwind : block =
                      {
                        span = st.span;
                        block_id = BlockId.zero;
                        statements =
                          [
                            {
                              span = st.span;
                              statement_id = StatementId.zero;
                              kind = UndefinedBehavior;
                              comments_before = [];
                            };
                          ];
                      }
                    in
                    push (Call (call, output, unwind));
                    { p with kind = PlaceProjection (output, Deref) }
                | _ -> super#visit_place mut p

              method! visit_operand _ op =
                super#visit_operand
                  (match op with
                  | Move _ -> true
                  | _ -> false)
                  op

              method! visit_RvRef _ p kind meta =
                let mut =
                  match kind with
                  | BMut | BTwoPhaseMut | BUniqueImmutable -> true
                  | BShared | BShallow -> false
                in
                let p = self#visit_place mut p in
                RvRef (p, kind, self#visit_operand false meta)

              method! visit_RawPtr _ p kind meta =
                let p = self#visit_place (kind = RMut) p in
                RawPtr (p, kind, self#visit_operand false meta)
            end
          in
          (* The sub-statements were already updated *)
          let kind =
            match st.kind with
            | Assign (p, rv) ->
                let rv = visitor#visit_rvalue false rv in
                Assign (visitor#visit_place true p, rv)
            | Call (call, dest, unwind) ->
                let func = visitor#visit_fn_operand false call.func in
                let args = List.map (visitor#visit_operand false) call.args in
                let dest = visitor#visit_place true dest in
                Call ({ call with func; args }, dest, unwind)
            | SetDiscriminant (p, v) ->
                SetDiscriminant (visitor#visit_place true p, v)
            | Drop (p, fn, kind, unwind) ->
                Drop (visitor#visit_place true p, fn, kind, unwind)
            | Assert (a, abort, unwind) ->
                Assert
                  ( { a with cond = visitor#visit_operand false a.cond },
                    abort,
                    unwind )
            | Switch (data, blocks) ->
                Switch (visitor#visit_switch_data false data, blocks)
            | PlaceMention p -> PlaceMention (visitor#visit_place false p)
            | Borrowck b -> Borrowck (visitor#visit_borrowck_statement false b)
            | kind -> kind
          in
          List.rev ({ st with kind } :: !new_statements)
        in
        (* Charon already borrowed the array when it gave up. Remove those
         borrows: nothing uses them, and they index the array once more. *)
        let uses = place_counts body.body in
        let is_leftover id =
          List.exists
            (fun (l : local) -> l.index = id && l.name = None)
            body.locals.locals
          && uses id = Some 1
        in
        let block =
          map_statement
            (fun (st : statement) ->
              match st.kind with
              | Assign ({ kind = PlaceLocal id; _ }, RvRef _)
                when is_leftover id -> []
              | _ -> [ st ])
            body.body
        in
        let block = map_statement transform block in
        let locals =
          {
            body.locals with
            locals = body.locals.locals @ List.rev !new_locals;
          }
        in
        { f with body = StructuredBody { body with body = block; locals } }
    | _ -> f
  in
  let fun_decls = FunDecls.map update crate.fun_decls in
  if FunDeclId.TreeMap.is_empty !callees then crate
  else reorder_new_callees !callees { crate with fun_decls }

(** Instantiate the body of a function, to inline it.

    [num_regions]: the number of body regions in the function into which we
    inline the body. *)
let instantiate_fun_body (num_regions : int ref) (callee : fun_decl)
    (args : generic_args) (callee_body : expr_body) : expr_body =
  let fresh_region () : region =
    let r = RBody (RegionId.of_int !num_regions) in
    incr num_regions;
    r
  in
  let regions =
    List.mapi
      (fun i _ ->
        match List.nth_opt args.regions i with
        | Some ((RBody _ | RStatic | RVar (Free _)) as r) -> r
        | _ -> fresh_region ())
      callee.generics.regions
  in
  let subst =
    Charon.Substitute.make_subst_from_generics callee.generics
      { args with regions } Self
  in
  (* Refresh the body regions *before* substituting *)
  let offset = !num_regions in
  num_regions := offset + callee_body.bound_body_regions;
  let refresh =
    object
      inherit [_] map_statement

      method! visit_RBody _ r =
        RBody (RegionId.of_int (RegionId.to_int r + offset))
    end
  in
  let callee_body =
    {
      callee_body with
      body = refresh#visit_block () callee_body.body;
      locals =
        {
          callee_body.locals with
          locals =
            List.map
              (fun (l : local) ->
                { l with local_ty = refresh#visit_ty () l.local_ty })
              callee_body.locals.locals;
        };
    }
  in
  Charon.Substitute.expr_body_substitute subst callee_body

(** Remove the shallow borrows of a body and their fake reads (see
    {!remove_shallow_borrows_storage_live_dead}). MIR has them for an index such
    as [t[i][j]]. In a closure they borrow the closure itself, which doesn't
    exist anymore once we inlined it. *)
let remove_fake_borrows (body : expr_body) : expr_body =
  let removed = ref LocalId.Set.empty in
  let remove_borrows (st : statement) : statement list =
    match st.kind with
    | Assign ({ kind = PlaceLocal id; _ }, RvRef (_, BShallow, _)) ->
        removed := LocalId.Set.add id !removed;
        []
    | _ -> [ st ]
  in
  let remove_reads (st : statement) : statement list =
    match st.kind with
    | Borrowck (FakeRead { kind = PlaceLocal id; _ })
      when LocalId.Set.mem id !removed -> []
    | _ -> [ st ]
  in
  let block = map_statement remove_borrows body.body in
  let block = map_statement remove_reads block in
  (* The types of those locals mention the closure *)
  let update_local (l : local) =
    if LocalId.Set.mem l.index !removed then { l with local_ty = mk_unit_ty }
    else l
  in
  let locals =
    { body.locals with locals = List.map update_local body.locals.locals }
  in
  { body with body = block; locals }

(** The generic arguments of the body of a closure.

    [call]: the function which receives or calls the closure. Charon removes the
    trait clauses from type declarations: if the closure uses clauses of the
    function which creates it, we find them there. *)
let closure_body_args (call : fn_ptr) (decl : type_decl)
    (closure_ref : type_decl_ref) (info : closure_info) (callee : fun_decl) :
    generic_args =
  let args =
    Charon.Substitute.generic_args_substitute
      (Charon.Substitute.make_subst_from_generics decl.generics
         closure_ref.generics Self)
      info.closure_body.generics
  in
  let is_removed (tr : poly_trait_ref) =
    match tr.binder_value.kind with
    | BuiltinOrAuto (BuiltinRemovedAdtClause, _, _, _) -> true
    | _ -> false
  in
  let trait_refs =
    if not (List.exists is_removed args.trait_refs) then args.trait_refs
    else
      (* The arguments of the closure's own implementation of [FnMut], etc. *)
      let impls =
        List.filter_map
          (Option.map (fun (r : trait_impl_ref region_binder) ->
               r.binder_value.id))
          [ Some info.fn_once_impl; info.fn_mut_impl; info.fn_impl ]
      in
      let given =
        match call.kind with
        | Fun id when id = callee.def_id -> Some call.generics.trait_refs
        | _ ->
            List.find_map
              (fun (tr : poly_trait_ref) ->
                match tr.binder_value.kind with
                | TraitImpl r when List.mem r.id impls ->
                    Some r.generics.trait_refs
                | _ -> None)
              call.generics.trait_refs
      in
      match given with
      | Some given when List.length given = List.length args.trait_refs ->
          List.map2
            (fun tr tr' -> if is_removed tr then tr' else tr)
            args.trait_refs given
      | _ -> args.trait_refs
  in
  { args with trait_refs }

(** Instantiate the body of a closure, to inline it: see {!instantiate_fun_body}
    and {!closure_body_args} *)
let instantiate_closure_body (num_regions : int ref) (call : fn_ptr)
    (decl : type_decl) (closure_ref : type_decl_ref) (info : closure_info)
    (callee : fun_decl) (callee_body : expr_body) : expr_body =
  let callee_body = remove_fake_borrows callee_body in
  let args = closure_body_args call decl closure_ref info callee in
  instantiate_fun_body num_regions callee args callee_body

(** Charon only translates the methods which are used: if a method is missing
    from an implementation of the standard library, declare it. We deduce its
    signature from the trait. This supports [Iterator::next] and
    [IntoIterator::into_iter]. *)
let declare_missing_method (crate : crate) (option_decl : type_decl)
    (impl : trait_impl) (id : trait_method_id) (name : string)
    (bound : fun_decl_ref binder) :
    [ `Declared | `New of fun_decl | `Unsupported ] =
  let method_id = bound.binder_value.id in
  match FunDeclId.Map.find_opt method_id crate.fun_decls with
  | Some (Ok _) -> `Declared
  | Some (Error { name = full_name; reason = NotUsed })
    when not impl.item_meta.is_local -> (
      let params = impl.generics in
      let region (r : region_param) = RVar (Free r.index) in
      let signature =
        match (name, impl.impl_trait.generics.types, bound.binder_params) with
        | ( ("next" | "next_back"),
            [ self; item ],
            {
              regions = [ r ];
              types = [];
              const_generics = [];
              trait_clauses = [];
              _;
            } ) ->
            let borrow =
              { r with index = RegionId.of_int (List.length params.regions) }
            in
            let output =
              TAdt
                {
                  id = option_decl.def_id;
                  generics = { empty_generic_args with types = [ item ] };
                  builtin = None;
                }
            in
            Some ([ borrow ], [ TRef (region borrow, self, RMut) ], output)
        | ( "into_iter",
            [ self; _; output ],
            {
              regions = [];
              types = [];
              const_generics = [];
              trait_clauses = [];
              _;
            } ) -> Some ([], [ self ], output)
        | _ -> None
      in
      match signature with
      | None -> `Unsupported
      | Some (borrows, inputs, output) ->
          let outlives =
            List.concat_map
              (fun borrow ->
                List.map
                  (fun (r : region_param) ->
                    {
                      binder_regions = [];
                      outlives = [];
                      binder_value = (region r, region borrow);
                    })
                  params.regions)
              borrows
          in
          `New
            {
              def_id = method_id;
              item_meta =
                {
                  impl.item_meta with
                  name = full_name;
                  opacity = ItemOpaque;
                  lang_item = None;
                  diagnostic_item = None;
                };
              generics =
                {
                  params with
                  regions = params.regions @ borrows;
                  outlives = params.outlives @ outlives;
                };
              signature =
                {
                  is_unsafe = false;
                  abi = RustcExternAbiRust;
                  is_variadic = false;
                  inputs;
                  output;
                };
              src =
                TraitImplFun
                  ( {
                      id = impl.def_id;
                      generics =
                        generic_args_of_params impl.item_meta.span params;
                    },
                    impl.impl_trait,
                    id,
                    false );
              body = OpaqueBody;
            })
  | _ -> `Unsupported

(** Add the declarations of {!declare_missing_method} which are used *)
let add_declared_methods (used : FunDeclId.TreeSet.t)
    (declared : fun_decl FunDeclId.TreeMap.t) (crate : crate) : crate =
  let declared =
    FunDeclId.TreeMap.filter
      (fun id _ -> FunDeclId.TreeSet.mem id used)
      declared
    |> FunDeclId.TreeMap.bindings
  in
  let fun_decls =
    FunDeclId.Map.bindings crate.fun_decls
    |> List.filter (fun (id, _) -> not (List.mem_assoc id declared))
    |> List.append (List.map (fun (id, d) -> (id, Ok d)) declared)
    |> FunDeclId.Map.of_list
  in
  { crate with fun_decls }

(** Charon duplicates the code that several branches share, such as the body of
    [if a || b { .. }]. The copies then use the same temporaries. Give a
    temporary another name in each copy, so that the passes can tell which
    statements use it.

    We only do this for the copies of mutable borrows and the results of checked
    operations in MIR from a dependency, if in each copy the first statement
    which mentions the temporary assigns it, and nothing else uses it. *)
let split_duplicated_temporaries (f : fun_decl) : fun_decl =
  let update (body : _ gexpr_body) =
    let is_candidate (l : local) =
      l.name = None
      && LocalId.to_int l.index > body.locals.arg_count
      &&
      match l.local_ty with
      | TRef (_, _, RMut) -> true
      | TAdt { builtin = Some TTuple; generics = { types = [ _; ty ]; _ }; _ }
        -> ty = TScalar TBool
      | _ -> false
    in
    (* The candidates which we assign more than once *)
    let candidates =
      List.filter is_candidate body.locals.locals
      |> List.map (fun (l : local) -> l.index)
      |> LocalId.Set.of_list
    in
    let assigned = ref LocalId.Set.empty in
    let several = ref LocalId.Set.empty in
    let visitor =
      object
        inherit [_] iter_statement as super

        method! visit_statement env st =
          (match st.kind with
          | Assign
              ({ kind = PlaceLocal id; _ }, Use ((Read _ | Copy _), NoRetag))
          | Call (_, { kind = PlaceLocal id; _ }, _)
            when LocalId.Set.mem id candidates ->
              if LocalId.Set.mem id !assigned then
                several := LocalId.Set.add id !several
              else assigned := LocalId.Set.add id !assigned
          | _ -> ());
          super#visit_statement env st
      end
    in
    visitor#visit_block () body.body;
    let extra = ref [] in
    let num_locals = ref (List.length body.locals.locals) in
    let split (block : block) (id : LocalId.id) : block =
      let exception Unsupported in
      let copies = ref 0 in
      let assigns (st : statement) =
        match st.kind with
        | Assign ({ kind = PlaceLocal i; _ }, rv) ->
            i = id
            && not
                 (LocalId.Set.mem id
                    (statement_locals (fun v -> v#visit_rvalue ()) rv))
        | Call (call, { kind = PlaceLocal i; _ }, _) ->
            i = id
            && not
                 (LocalId.Set.mem id
                    (statement_locals (fun v -> v#visit_call ()) call))
        | _ -> false
      in
      let rename (statements : statement list) =
        incr copies;
        if !copies = 1 then statements
        else begin
          let index = LocalId.of_int !num_locals in
          incr num_locals;
          let l =
            List.find (fun (l : local) -> l.index = id) body.locals.locals
          in
          extra := { l with index } :: !extra;
          let visitor =
            object
              inherit [_] map_statement
              method! visit_local_id _ i = if i = id then index else i
            end
          in
          List.map (visitor#visit_statement ()) statements
        end
      in
      let rec go (b : block) : block =
        match List.filter (mentions_local id) b.statements with
        | [] -> b
        | [ ({ kind = Switch (data, bs); _ } as st) ]
          when not (mentions_local id { st with kind = Switch (data, []) }) ->
            replace b st { st with kind = Switch (data, List.map go bs) }
        | [ ({ kind = Loop body; _ } as st) ] ->
            replace b st { st with kind = Loop (go body) }
        | st :: _ when assigns st -> { b with statements = rename b.statements }
        | _ -> raise Unsupported
      and replace b st st' =
        {
          b with
          statements =
            List.map (fun st'' -> if st'' == st then st' else st'') b.statements;
        }
      in
      let saved = (!num_locals, !extra) in
      try go block
      with Unsupported ->
        num_locals := fst saved;
        extra := snd saved;
        block
    in
    let block =
      List.fold_left split body.body (LocalId.Set.elements !several)
    in
    if !extra = [] then body
    else
      {
        body with
        body = block;
        locals =
          { body.locals with locals = body.locals.locals @ List.rev !extra };
      }
  in
  match f.body with
  | StructuredBody b -> { f with body = StructuredBody (update b) }
  | _ -> f

(** The optimizations of rustc replace the reborrows in arguments and in
    captured values with the borrow itself, if nobody uses it afterwards:

    {[
      f = closure { &mut *n }
        ~~>
      f = closure { read n }
    ]}

    We don't support such a copy of a mutable borrow. Put the reborrow back:

    {[
      x = &mut *n;
      f = closure { move x }
    ]} *)
let recover_reborrowed_operands (f : fun_decl) : fun_decl =
  let recover (body : _ gexpr_body) =
    let num_regions = ref body.bound_body_regions in
    let num_locals = ref (List.length body.locals.locals) in
    let extra = ref [] in
    let visitor =
      object (self)
        inherit [_] map_statement

        method! visit_block env block =
          let update (st : statement) =
            let before = ref [] in
            let operand (op : operand) : operand =
              match op with
              | Read ({ ty = TRef (_, ty, RMut); _ } as p) -> (
                  let metadata =
                    match ty with
                    | TSlice _ | TAdt { builtin = Some TStr; _ } ->
                        Some
                          (Read
                             {
                               kind = PlaceProjection (p, PtrMetadata);
                               ty = mk_usize_ty;
                             })
                    | TDynTrait _ -> None
                    | _ -> Some (Constant mk_unit_const)
                  in
                  match metadata with
                  | None -> op
                  | Some metadata ->
                      let region = RBody (RegionId.of_int !num_regions) in
                      incr num_regions;
                      let local_ty = TRef (region, ty, RMut) in
                      let index = LocalId.of_int !num_locals in
                      incr num_locals;
                      extra :=
                        {
                          index;
                          local_ty;
                          name = None;
                          span = st.span;
                          is_mutable = true;
                          borrowck_constraints = [];
                          drop_flag_for = None;
                        }
                        :: !extra;
                      let x = { kind = PlaceLocal index; ty = local_ty } in
                      let target = { kind = PlaceProjection (p, Deref); ty } in
                      before :=
                        {
                          st with
                          kind = Assign (x, RvRef (target, BMut, metadata));
                          comments_before = [];
                        }
                        :: !before;
                      Move x)
              | _ -> op
            in
            let kind =
              match st.kind with
              | Assign (dest, Aggregate (kind, ops)) ->
                  Assign (dest, Aggregate (kind, List.map operand ops))
              | Call (call, dest, unwind) ->
                  Call
                    ( { call with args = List.map operand call.args },
                      dest,
                      unwind )
              | kind -> kind
            in
            List.rev_append !before
              [ self#visit_statement env { st with kind } ]
          in
          { block with statements = List.concat_map update block.statements }
      end
    in
    let block = visitor#visit_block () body.body in
    if !extra = [] then body
    else
      {
        body with
        body = block;
        bound_body_regions = !num_regions;
        locals =
          { body.locals with locals = body.locals.locals @ List.rev !extra };
      }
  in
  match f.body with
  | StructuredBody b -> { f with body = StructuredBody (recover b) }
  | _ -> f

(** The methods of [Iterator] which stop at the first item for which a closure
    returns some value: see {!inline_closures} *)
type search = Try | Any | All | Find | FindMap | Position

(** Do these arguments mention a region which no binder in them binds? The
    arguments in a function's body don't, if they are well-formed. *)
let has_unbound_region (generics : generic_args) : bool =
  let exception Found in
  let visitor =
    object
      inherit [_] iter_statement

      (* The environment: how many regions each binder around us binds *)
      method! visit_binder visit env x =
        visit (List.length x.binder_params.regions :: env) x.binder_value

      method! visit_region_binder visit env x =
        visit (List.length x.binder_regions :: env) x.binder_value

      method! visit_RVar env var =
        match var with
        | Bound (depth, id) -> (
            match List.nth_opt env depth with
            | Some n when RegionId.to_int id < n -> ()
            | _ -> raise Found)
        | Free _ -> ()
    end
  in
  try
    visitor#visit_generic_args [] generics;
    false
  with Found -> true

(** Replace the calls to [Iterator::for_each] with loops.

    {[
      f = closure { move captured };
      x = for_each(move it, move f);

        ~~>

      loop {
        match next(&mut it) {
          None => break,
          Some(arg) => { ... /* inlined body of the closure */ }
        }
      };
      x = ();
    ]}

    We do this for two reasons:
    - [for_each] consumes the closure. If the closure captures mutable borrows,
      we would need to give back what it wrote to them, but a model of
      [for_each] can't do this for an arbitrary closure type.
    - the closure often captures (a mutable borrow to) another closure, which
      itself captures mutable borrows. We do not support the nested borrows in
      closure types, but we do not need them if we inline the closure: we
      directly use the place which was borrowed.

    We only do so if the closure is created in the same block, and if the
    implementation of [for_each] is the one from the standard library: we do not
    unfold [for_each] if a user-defined [fold] may change its behavior.

    We also replace [Option::map], [Option::and_then] and [bool::then] with
    matches, if the closure captures, receives or returns a mutable borrow:

    {[
      x = map(move o, move f);

        ~~>

      match o {
        None => x = None,
        Some(arg) => { ...; /* inlined body of the closure */ x = Some(ret) }
      }
    ]}

    The reason is the same: the models of these functions do not give back what
    is written to the borrows.

    We replace [Entry::or_insert_with] of a [HashMap] in the same case:

    {[
      x = or_insert_with(move e, move f);

        ~~>

      match e {
        Occupied(e) => x = into_mut(e),
        Vacant(e) => { ...; /* inlined body of the closure */ x = insert(e, ret) }
      }
    ]}

    And we replace [Vec::retain] and [Vec::retain_mut]:

    {[
      retain(move v, move f);

        ~~>

      items = Vec::take_all(v); /* leaves the empty vector */
      loop {
        match Vec::take_first(&mut items) {
          None => break,
          Some(x) => { r = &x; ...; /* body */ if ret { push(v, x) } }
        }
      }
    ]}

    The library moves the items inside the vector. Nobody can see this: the
    closure can't use the vector, and we do not model unwinding.

    We also replace [Iterator::map] directly followed by a [collect] into a
    vector, if somebody uses what the closure wrote, or if the elements hold
    mutable borrows:

    {[
      m = map(move it, move f);
      x = collect(move m);

        ~~>

      v = Vec::new();
      loop {
        match next(&mut it) {
          None => break,
          Some(arg) => { ...; /* inlined body of the closure */ push(&mut v, ret) }
        }
      };
      x = move v;
    ]}

    [collect] also calls the closure once for each item and in this order. It
    only reserves memory in another way, which we don't model.

    We also replace [Iterator::try_for_each], if the closure returns an
    [Option<()>], a [Result<(), E>] or a [ControlFlow<B, ()>]:

    {[
      x = try_for_each(move it_ref, move f);

        ~~>

      loop {
        match next(it_ref) {
          None => { x = Ok(()); break },
          Some(arg) => {
            ...; /* inlined body of the closure */
            match ret { Ok(_) => continue, Err(_) => { x = ret; break } }
          }
        }
      }
    ]}

    The library stops at the first such value and returns it. It converts the
    value with [branch] and [from_residual], but both types are the same here,
    so this gives back what the closure returned.

    We do the same for [any], [all], [find] and [find_map], if somebody uses
    what the closure wrote, or if the elements hold mutable borrows: these
    methods also stop at the first item for which the closure returns [true],
    [false], [true] and [Some(_)], respectively. [position] stops as [any] does,
    and counts the items for which it continues. In the same cases, we replace
    [fold]:

    {[
      x = fold(move it, move init, move f);

        ~~>

      acc = move init;
      loop {
        match next(&mut it) {
          None => break,
          Some(arg) => { ...; /* inlined body of the closure */ acc = ret }
        }
      };
      x = move acc;
    ]}

    We then remove the definitions of the closures we inlined. *)
let inline_closures (crate : crate) : crate =
  let searches =
    [
      ("try_for_each", Try);
      ("any", Any);
      ("all", All);
      ("find", Find);
      ("find_map", FindMap);
      ("position", Position);
    ]
  in
  let exception Unsupported in
  let exception Found in
  let require b = if not b then raise Unsupported in
  let unwrap = function
    | Some x -> x
    | None -> raise Unsupported
  in
  let find_type_decl_by_name name =
    let pattern = NameMatcher.parse_pattern name in
    List.find_opt
      (fun (d : type_decl) ->
        ExtractName.match_name crate pattern d.item_meta.name)
      (TypeDecls.values crate.type_decls)
  in
  let iterator_decl =
    let pattern =
      NameMatcher.parse_pattern "core::iter::traits::iterator::Iterator"
    in
    List.find_opt
      (fun (d : trait_decl) ->
        ExtractName.match_name crate pattern d.item_meta.name)
      (TraitDecls.values crate.trait_decls)
  in
  match (iterator_decl, find_type_decl_by_name "core::option::Option") with
  | iterator_decl, Some ({ kind = Enum variants; _ } as option_decl) ->
      let option_variant name =
        VariantId.of_int
          (Option.get
             (List.find_index
                (fun (v : variant) -> v.variant_name = name)
                variants))
      in
      let none, some = (option_variant "None", option_variant "Some") in
      let unfolded_try = ref false in
      (* The implementations of [next] we declared *)
      let declared = ref FunDeclId.TreeMap.empty in
      (* If a function is the method [method_name] of [Iterator], return the
         function to use for [next] *)
      let next_of_method : string -> (unit -> region) -> fn_ptr -> fn_ptr option
          =
        match iterator_decl with
        | None -> fun _ _ _ -> None
        | Some iterator -> (
            let method_id name =
              TraitMethodId.Map.bindings iterator.methods
              |> List.find_map (fun (id, (m : trait_method binder)) ->
                     if m.binder_value.name = name then Some id else None)
            in
            let is_method name id = method_id name = Some id in

            (* Check that an implementation of [Iterator] uses the [for_each] and the
             [fold] from the standard library *)
            let check_impl name (impl : trait_impl) =
              let overrides name =
                match method_id name with
                | None -> false
                | Some id -> (
                    match TraitMethodId.Map.find_opt id impl.methods with
                    | None -> false
                    | Some f ->
                        let default =
                          Option.bind
                            (TraitMethodId.Map.find_opt id iterator.methods)
                            (fun (m : trait_method binder) ->
                              m.binder_value.default)
                        in
                        Some f.binder_value.id
                        <> Option.map (fun (d : fun_decl_ref) -> d.id) default)
              in
              require
                (not
                   (impl.item_meta.is_local
                   && List.exists overrides
                        [ name; "fold"; "for_each"; "try_fold"; "try_for_each" ]
                   ))
            in
            let rec check_iterator name (tr : trait_ref) =
              if tr.trait_decl_ref.id = iterator.def_id then
                match tr.kind with
                | TraitImpl { id; generics } ->
                    let impl =
                      unwrap (TraitImpls.find_opt id crate.trait_impls)
                    in
                    check_impl name impl;
                    if not impl.item_meta.is_local then check_args name generics
                | _ ->
                    (* This can be instantiated with any implementation *)
                    TraitImpls.iter
                      (fun _ (impl : trait_impl) ->
                        if impl.impl_trait.id = iterator.def_id then
                          check_impl name impl)
                      crate.trait_impls
            and check_args name (generics : generic_args) =
              List.iter
                (fun (tr : poly_trait_ref) ->
                  check_iterator name tr.binder_value)
                generics.trait_refs
            in

            let declare_next (impl : trait_impl) (id : trait_method_id)
                (bound : fun_decl_ref binder) : unit =
              match
                declare_missing_method crate option_decl impl id "next" bound
              with
              | `Declared -> ()
              | `New decl ->
                  declared := FunDeclId.TreeMap.add decl.def_id decl !declared
              | `Unsupported -> raise Unsupported
            in

            fun (name : string) (fresh_region : unit -> region) (f : fn_ptr) :
                fn_ptr option ->
              let method_args (params : generic_params) : generic_args =
                {
                  empty_generic_args with
                  regions = List.map (fun _ -> fresh_region ()) params.regions;
                }
              in
              let next_id () = unwrap (method_id "next") in
              let of_impl (r : trait_impl_ref) : fn_ptr =
                let impl =
                  unwrap (TraitImpls.find_opt r.id crate.trait_impls)
                in
                check_impl name impl;
                if not impl.item_meta.is_local then check_args name r.generics;
                let id = next_id () in
                let bound =
                  unwrap (TraitMethodId.Map.find_opt id impl.methods)
                in
                declare_next impl id bound;
                let next =
                  unwrap
                    (Charon.Substitute.lookup_and_subst_trait_impl_method impl
                       id r.generics
                       (method_args bound.binder_params))
                in
                { kind = Fun next.id; generics = next.generics }
              in
              let of_trait_ref (tr : trait_ref) : fn_ptr =
                match tr.kind with
                | TraitImpl r -> of_impl r
                | _ ->
                    check_iterator name tr;
                    let id = next_id () in
                    let bound =
                      unwrap (TraitMethodId.Map.find_opt id iterator.methods)
                    in
                    {
                      kind = TraitMethod (tr, id);
                      generics = method_args bound.binder_params;
                    }
              in
              match f.kind with
              | TraitMethod (tr, id)
                when tr.trait_decl_ref.id = iterator.def_id && is_method name id
                -> Some (of_trait_ref tr)
              | TraitMethod _ -> None
              | Fun id -> (
                  match FunDecls.find_opt id crate.fun_decls with
                  | Some
                      ({ src = TraitImplFun (impl_ref, trait_ref, id, _); _ } as
                       d)
                    when trait_ref.id = iterator.def_id && is_method name id ->
                      let subst =
                        Charon.Substitute.make_subst_from_generics d.generics
                          f.generics Self
                      in
                      let generics =
                        Charon.Substitute.generic_args_substitute subst
                          impl_ref.generics
                      in
                      (* Charon's library shifts too many regions if the
                         proof of a clause itself contains a binder, as in
                         [for<'a> Fn(&'a [u8])] *)
                      if has_unbound_region generics then None
                      else Some (of_impl { impl_ref with generics })
                  | Some { src = TraitDefaultFun (trait_ref, id); _ }
                    when trait_ref.id = iterator.def_id && is_method name id ->
                      let tr =
                        List.find_opt
                          (fun (tr : poly_trait_ref) ->
                            tr.binder_value.trait_decl_ref.id = iterator.def_id)
                          f.generics.trait_refs
                      in
                      Some (of_trait_ref (unwrap tr).binder_value)
                  | _ -> None))
      in

      (* Is a function an implementation of [Iterator::next]? *)
      let is_next (f : fn_ptr) : bool =
        match iterator_decl with
        | None -> false
        | Some iterator -> (
            let is_method id =
              match TraitMethodId.Map.find_opt id iterator.methods with
              | Some m -> m.binder_value.name = "next"
              | None -> false
            in
            match f.kind with
            | TraitMethod (tr, id) ->
                tr.trait_decl_ref.id = iterator.def_id && is_method id
            | Fun id -> (
                let decl =
                  match FunDecls.find_opt id crate.fun_decls with
                  | None -> FunDeclId.TreeMap.find_opt id !declared
                  | d -> d
                in
                match decl with
                | Some { src = TraitImplFun (_, trait_ref, id, _); _ } ->
                    trait_ref.id = iterator.def_id && is_method id
                | _ -> false))
      in

      (* The implementation of [into_iter] for iterators, which returns them *)
      let is_identity_into_iter : fn_ptr -> bool =
        let pattern =
          NameMatcher.parse_pattern
            "core::iter::traits::collect::{core::iter::traits::collect::IntoIterator<@I, \
             @Item, @I>}::into_iter"
        in
        fun f ->
          match f.kind with
          | TraitMethod _ -> false
          | Fun id -> (
              match FunDecls.find_opt id crate.fun_decls with
              | Some d -> ExtractName.match_name crate pattern d.item_meta.name
              | None -> false)
      in

      let next_id =
        lazy
          (ref
             (List.fold_left
                (fun n (id, _) -> max n (FunDeclId.to_int id + 1))
                0
                (FunDeclId.Map.bindings crate.fun_decls)))
      in
      (* Declare a method that is missing in the crate.

         [owner]: the type which has this method
         [impl_params], [self_ty]: the parameters of its [impl], and its type *)
      let declare_method (owner : type_decl) (impl_params : generic_params)
          (self_ty : ty) name (generics : generic_params) inputs output :
          fun_decl =
        let block : ty binder =
          { binder_params = impl_params; binder_value = self_ty }
        in
        let parent =
          match List.rev owner.item_meta.name with
          | _ :: parent -> List.rev parent
          | [] -> raise Unsupported
        in
        let next_id = Lazy.force next_id in
        let d : fun_decl =
          {
            def_id = FunDeclId.of_int !next_id;
            item_meta =
              {
                owner.item_meta with
                name =
                  parent
                  @ [
                      PeImpl (ImplElemTy block);
                      PeIdent (name, Disambiguator.zero);
                    ];
                opacity = ItemOpaque;
                lang_item = None;
                diagnostic_item = None;
              };
            generics;
            signature =
              {
                is_unsafe = false;
                abi = RustcExternAbiRust;
                is_variadic = false;
                inputs;
                output;
              };
            src = InherentImplFun self_ty;
            body = OpaqueBody;
          }
        in
        incr next_id;
        declared := FunDeclId.TreeMap.add d.def_id d !declared;
        d
      in

      (* The functions [Vec::new] and [Vec::push] for elements of a given type:
         declare them if they are missing *)
      let vec_functions : (unit -> region) -> ty -> (string -> fn_ptr) option =
        let find name =
          let pattern = NameMatcher.parse_pattern name in
          List.map snd (FunDeclId.TreeMap.bindings !declared)
          @ FunDecls.values crate.fun_decls
          |> List.find_opt (fun (d : fun_decl) ->
                 ExtractName.match_name crate pattern d.item_meta.name)
        in
        let vec = find_type_decl_by_name "alloc::vec::Vec" in
        let decls =
          lazy
            (let vec = unwrap vec in
             let elem =
               match vec.generics.types with
               | [ p ] -> p
               | _ -> raise Unsupported
             in
             let elem_ty = TVar (Free elem.index) in
             let vec_ty =
               TAdt
                 {
                   id = vec.def_id;
                   generics = { empty_generic_args with types = [ elem_ty ] };
                   builtin = None;
                 }
             in
             let declare name (generics : generic_params) inputs output =
               match find ("alloc::vec::{alloc::vec::Vec<@T>}::" ^ name) with
               | Some d -> d
               | None ->
                   declare_method vec
                     { empty_generic_params with types = [ elem ] }
                     vec_ty name generics inputs output
             in
             let region : region_param =
               {
                 index = RegionId.zero;
                 name = None;
                 variance = Covariant;
                 mutability = LtUnknown;
                 late_bound = true;
               }
             in
             (* The parameter for the allocator *)
             let allocator : type_param =
               {
                 elem with
                 index = TypeVarId.of_int (TypeVarId.to_int elem.index + 1);
                 name = "A";
               }
             in
             let vec_ref = TRef (RVar (Free region.index), vec_ty, RMut) in
             let on_borrow =
               {
                 empty_generic_params with
                 regions = [ region ];
                 types = [ elem; allocator ];
               }
             in
             function
             | "new" ->
                 declare "new"
                   { empty_generic_params with types = [ elem ] }
                   [] vec_ty
             | "push" ->
                 declare "push" on_borrow [ vec_ref; elem_ty ] mk_unit_ty
             (* The library doesn't have these two: see [retain] *)
             | "take_all" -> declare "take_all" on_borrow [ vec_ref ] vec_ty
             | "take_first" ->
                 declare "take_first" on_borrow [ vec_ref ]
                   (TAdt
                      {
                        id = option_decl.def_id;
                        generics =
                          { empty_generic_args with types = [ elem_ty ] };
                        builtin = None;
                      })
             | _ -> raise Unsupported)
        in
        let global =
          lazy
            (* Charon keeps this type even if no declaration uses it. Then we have
               no information about it, and any other type does, as we ignore the
               allocators. *)
            (let is_declared (d : type_decl) =
               List.exists
                 (function
                   | TypeGroup (NonRecGroup id) -> id = d.def_id
                   | _ -> false)
                 (Option.value crate.declarations ~default:[])
             in
             match find_type_decl_by_name "alloc::alloc::Global" with
             | Some d when is_declared d ->
                 TAdt
                   {
                     id = d.def_id;
                     generics = empty_generic_args;
                     builtin = None;
                   }
             | _ -> mk_unit_ty)
        in
        (* The parameters are the elements and the allocator *)
        let instantiate fresh_region (elem : ty) (d : fun_decl) : fn_ptr =
          let types =
            match d.generics.types with
            | [ _ ] -> [ elem ]
            | [ _; _ ] -> [ elem; Lazy.force global ]
            | _ -> raise Unsupported
          in
          let trait_refs =
            List.map
              (fun (c : trait_param) ->
                let global = Lazy.force global in
                let id = c.trait.binder_value.id in
                (* The only clause left is about the allocator: dropping it
                   does nothing *)
                let decl = unwrap (TraitDecls.find_opt id crate.trait_decls) in
                require
                  (global <> mk_unit_ty
                  && ExtractName.match_name crate
                       (NameMatcher.parse_pattern "core::marker::Destruct")
                       decl.item_meta.name
                  && c.trait.binder_value.generics.types
                     = (List.filteri (fun i _ -> i = 1) d.generics.types
                       |> List.map (fun (p : type_param) -> TVar (Free p.index))
                       ));
                let binder_value : trait_ref =
                  {
                    kind =
                      BuiltinOrAuto
                        (BuiltinNoopDestruct, [], AssocTypeId.Map.empty, None);
                    trait_decl_ref =
                      {
                        id;
                        generics =
                          { empty_generic_args with types = [ global ] };
                      };
                  }
                in
                { binder_regions = []; outlives = []; binder_value })
              d.generics.trait_clauses
          in
          {
            kind = Fun d.def_id;
            generics =
              {
                empty_generic_args with
                regions = List.map (fun _ -> fresh_region ()) d.generics.regions;
                types;
                trait_refs;
              };
          }
        in
        fun fresh_region ty ->
          match (ty, vec) with
          | ( TAdt { id; generics = { types = [ elem ]; _ }; builtin = None },
              Some vec )
            when id = vec.def_id ->
              let known = Hashtbl.create 4 in
              Some
                (fun name ->
                  match Hashtbl.find_opt known name with
                  | Some f -> f
                  | None ->
                      let f =
                        instantiate fresh_region elem (Lazy.force decls name)
                      in
                      Hashtbl.add known name f;
                      f)
          | _ -> None
      in

      (* If a function is [Option::map], [Option::and_then] or [bool::then],
         return whether we need to wrap the output of the closure in [Some] *)
      let option_function : fn_ptr -> bool option =
        let find (name, wrap) =
          let pattern = NameMatcher.parse_pattern name in
          FunDecls.values crate.fun_decls
          |> List.filter_map (fun (d : fun_decl) ->
                 if ExtractName.match_name crate pattern d.item_meta.name then
                   Some (d.def_id, wrap)
                 else None)
        in
        let functions =
          List.concat_map find
            [
              ("core::option::{core::option::Option<@T>}::map", true);
              ("core::option::{core::option::Option<@T>}::and_then", false);
              ("core::bool::{bool}::then", true);
            ]
        in
        fun f ->
          match f.kind with
          | Fun id -> List.assoc_opt id functions
          | TraitMethod _ -> None
      in

      let is_retain : fn_ptr -> bool =
        let patterns =
          List.map
            (fun name ->
              NameMatcher.parse_pattern
                ("alloc::vec::{alloc::vec::Vec<@T>}::" ^ name))
            [ "retain"; "retain_mut" ]
        in
        let functions =
          FunDecls.values crate.fun_decls
          |> List.filter_map (fun (d : fun_decl) ->
                 if
                   List.exists
                     (fun p -> ExtractName.match_name crate p d.item_meta.name)
                     patterns
                 then Some d.def_id
                 else None)
        in
        fun f ->
          match f.kind with
          | Fun id -> List.mem id functions
          | TraitMethod _ -> false
      in

      (* If a function is [Entry::or_insert_with] of a map, return the variants
         [Occupied] and [Vacant] and the functions [OccupiedEntry::into_mut] and
         [VacantEntry::insert]: declare those if they are missing *)
      let entry_functions :
          fn_ptr -> ((variant_id * fn_ptr) * (variant_id * fn_ptr)) option =
        let map = "std::collections::hash::map::" in
        let find name =
          let pattern = NameMatcher.parse_pattern name in
          FunDecls.values crate.fun_decls
          |> List.find_opt (fun (d : fun_decl) ->
                 ExtractName.match_name crate pattern d.item_meta.name)
        in
        let method_name ty name =
          map ^ "{" ^ map ^ ty ^ "<'a, @K, @V, @A>}::" ^ name
        in
        let or_insert_with = find (method_name "Entry" "or_insert_with") in
        let decls =
          lazy
            (let entry = unwrap (find_type_decl_by_name (map ^ "Entry")) in
             let region, value =
               match entry.generics with
               | { regions = [ region ]; types = [ _; value; _ ]; _ } ->
                   (region, value)
               | _ -> raise Unsupported
             in
             let value_ty = TVar (Free value.index) in
             let output = TRef (RVar (Free region.index), value_ty, RMut) in
             let get variant_name type_name name inputs =
               let variants =
                 match entry.kind with
                 | Enum variants -> variants
                 | _ -> raise Unsupported
               in
               let id =
                 unwrap
                   (List.find_index
                      (fun (v : variant) -> v.variant_name = variant_name)
                      variants)
               in
               let self_ty =
                 match (List.nth variants id).fields with
                 | [ field ] -> field.field_ty
                 | _ -> raise Unsupported
               in
               let owner = unwrap (find_type_decl_by_name (map ^ type_name)) in
               let decl =
                 match find (method_name type_name name) with
                 | Some d -> d
                 | None ->
                     declare_method owner entry.generics self_ty name
                       entry.generics (self_ty :: inputs) output
               in
               (VariantId.of_int id, decl)
             in
             ( get "Occupied" "OccupiedEntry" "into_mut" [],
               get "Vacant" "VacantEntry" "insert" [ value_ty ] ))
        in
        fun f ->
          match (f.kind, or_insert_with) with
          | Fun id, Some d when id = d.def_id ->
              let types, regions =
                match f.generics with
                | { types = [ k; v; a; _ ]; regions = region :: _; _ } ->
                    ([ k; v; a ], [ region ])
                | _ -> raise Unsupported
              in
              let instantiate (variant, (d : fun_decl)) =
                require
                  (d.generics.trait_clauses = []
                  && List.length d.generics.types = 3
                  && List.length d.generics.regions = 1);
                ( variant,
                  {
                    kind = Fun d.def_id;
                    generics = { empty_generic_args with types; regions };
                  } )
              in
              let occupied, vacant = Lazy.force decls in
              Some (instantiate occupied, instantiate vacant)
          | _ -> None
      in

      let contains_mut_borrow ?(behind_shared = true) (ty : ty) : bool =
        let visitor =
          object
            inherit [_] iter_ty as super

            method! visit_TRef env r ty kind =
              if kind = RMut then raise Found;
              if behind_shared then super#visit_TRef env r ty kind

            method! visit_type_decl_ref env (r : type_decl_ref) =
              (match TypeDecls.find_opt r.id crate.type_decls with
              | Some d ->
                  if
                    List.exists
                      (fun (p : region_param) -> p.mutability = LtMutable)
                      d.generics.regions
                  then raise Found
              | None -> ());
              super#visit_type_decl_ref env r
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in

      (* Does a type contain a closure which captures mutable borrows? *)
      let rec has_mut_closure (ty : ty) : bool =
        let visitor =
          object
            inherit [_] iter_ty as super

            method! visit_type_decl_ref env (r : type_decl_ref) =
              (match TypeDecls.find_opt r.id crate.type_decls with
              | Some { src = ClosureType _; kind = Struct fields; _ } ->
                  if
                    List.exists
                      (fun (f : field) ->
                        contains_mut_borrow f.field_ty
                        || has_mut_closure f.field_ty)
                      fields
                  then raise Found
              | _ -> ());
              super#visit_type_decl_ref env r
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in

      (* The closures we inlined *)
      let inlined = ref TypeDeclId.TreeSet.empty in
      (* The functions we now call *)
      let callees = ref FunDeclId.TreeMap.empty in

      let update_body (fun_decls : fun_decl FunDecls.t) (caller : fun_decl_id)
          (body : expr_body) : expr_body option =
        let changed = ref false in
        (* The cleanup blocks drop the values that we get rid of *)
        let body = { body with body = remove_cleanups body.body } in
        let num_regions = ref body.bound_body_regions in
        let fresh_region () : region =
          let r = RBody (RegionId.of_int !num_regions) in
          incr num_regions;
          r
        in
        let extra = ref [] in
        (* The locals we do not use anymore *)
        let unused = ref [] in
        let num_locals = ref (List.length body.locals.locals) in
        let fresh_local span ?(name = None) local_ty : place =
          let index = LocalId.of_int !num_locals in
          incr num_locals;
          extra :=
            {
              index;
              local_ty;
              name;
              span;
              is_mutable = true;
              borrowck_constraints = [];
              drop_flag_for = None;
            }
            :: !extra;
          { kind = PlaceLocal index; ty = local_ty }
        in
        let place_id (p : place) =
          match p.kind with
          | PlaceLocal id -> id
          | _ -> raise Unsupported
        in
        (* The number of times a local is used *)
        let count_uses ?(ignore_drops = false) visit =
          let m = ref LocalId.Map.empty in
          let visitor =
            object
              inherit [_] iter_statement as super
              method! visit_StorageLive _ _ = ()
              method! visit_StorageDead _ _ = ()
              method! visit_Borrowck _ _ = ()

              method! visit_Drop env p f k u =
                if not ignore_drops then super#visit_Drop env p f k u

              method! visit_local_id _ id =
                m :=
                  LocalId.Map.update id
                    (fun n -> Some (Option.value n ~default:0 + 1))
                    !m
            end
          in
          visit visitor;
          fun id -> Option.value (LocalId.Map.find_opt id !m) ~default:0
        in
        let uses = count_uses (fun v -> v#visit_block () body.body) in
        let uses_without_drops =
          count_uses ~ignore_drops:true (fun v -> v#visit_block () body.body)
        in
        let add_callees (fs : fn_ptr list) =
          List.iter
            (fun (f : fn_ptr) ->
              match f.kind with
              | Fun id ->
                  callees :=
                    FunDeclId.TreeMap.update caller
                      (fun ids ->
                        Some
                          (FunDeclId.TreeSet.add id
                             (Option.value ids ~default:FunDeclId.TreeSet.empty)))
                      !callees
              | TraitMethod _ -> ())
            fs
        in
        let uses_in (sts : statement list) =
          count_uses ~ignore_drops:true (fun v ->
              List.iter (v#visit_statement ()) sts)
        in
        let is_borrowck_of id (st : statement) =
          match st.kind with
          | Borrowck (FakeRead { kind = PlaceLocal id'; _ }) -> id = id'
          | _ -> false
        in

        (* Inline a call.

           [before]: the statements before the call, in reverse order.
           [used_after]: is a local used after the call? *)
        let inline_call ?(in_adapter = false) (before : statement list)
            (st : statement) (call : call) (dest : place) (unwind : block)
            (used_after : local_id -> bool)
            (target :
              [ `ForEach of fn_ptr
              | `Fold of fn_ptr
              | `Search of search * fn_ptr
              | `MapNext of fn_ptr
              | `Collect of fn_ptr * (fn_ptr * fn_ptr)
              | `Entry of (variant_id * fn_ptr) * (variant_id * fn_ptr)
              | `Retain of string -> fn_ptr
              | `Option of bool ]) : statement list =
          let span = st.span in
          let mk kind = { st with kind; comments_before = [] } in
          (* [Iterator::for_each] or [Iterator::map] followed by [collect] *)
          let is_for_each =
            match target with
            | `ForEach _
            | `Fold _
            | `Search _
            | `MapNext _
            | `Retain _
            | `Collect _ -> true
            | `Entry _ | `Option _ -> false
          in
          let arg, init, closure =
            match (target, call.args) with
            | `Fold _, [ arg; init; Move { kind = PlaceLocal id; _ } ] ->
                (arg, Some init, id)
            | `Fold _, _ -> raise Unsupported
            | _, [ arg; Move { kind = PlaceLocal id; _ } ] -> (arg, None, id)
            | _ -> raise Unsupported
          in
          (* [try_for_each], [any], etc. borrow the iterator. If the borrow was created just
             for the call we directly use the iterator, as for the captured
             values below. *)
          let borrowed_iterator =
            match (target, arg) with
            | `Search _, Move { kind = PlaceLocal id; _ }
              when in_adapter || uses id = 2 ->
                List.find_map
                  (fun (st : statement) ->
                    match st.kind with
                    | Assign
                        ( { kind = PlaceLocal id'; _ },
                          RvRef (p, (BMut | BTwoPhaseMut), _) )
                      when id = id' -> Some (id, p)
                    | _ -> None)
                  before
            | _ -> None
          in
          (* We only use the closure for this call *)
          require (uses closure = 2);
          (* The closure may come from a variable, as in
             [let f = |x| ..; xs.for_each(f)]: directly create it in the
             argument if this is the only use of the variable. The captured
             values don't change in between: [f] borrowed or copied them. *)
          let variable =
            List.find_map
              (fun (st : statement) ->
                match st.kind with
                | Assign
                    ( { kind = PlaceLocal id; _ },
                      Use
                        ( ( Move { kind = PlaceLocal f; _ }
                          | Copy ({ kind = PlaceLocal f; _ }, _) ),
                          _ ) )
                  when id = closure && uses f = 2 -> Some f
                | _ -> None)
              before
          in
          let before =
            match variable with
            | None -> before
            | Some f ->
                List.filter_map
                  (fun (st : statement) ->
                    match st.kind with
                    | Assign ({ kind = PlaceLocal id; _ }, _) when id = closure
                      -> None
                    | Assign (({ kind = PlaceLocal id; _ } as p), rv)
                      when id = f ->
                        Some
                          {
                            st with
                            kind =
                              Assign ({ p with kind = PlaceLocal closure }, rv);
                          }
                    | _ when is_borrowck_of f st -> None
                    | _ -> Some st)
                  before
          in
          let closure_ref, operands =
            unwrap
              (List.find_map
                 (fun (st : statement) ->
                   match st.kind with
                   | Assign
                       ( { kind = PlaceLocal id; _ },
                         Aggregate (AggregatedAdt (r, None, None), args) )
                     when id = closure -> Some (r, args)
                   | _ -> None)
                 before)
          in
          let decl =
            unwrap (TypeDecls.find_opt closure_ref.id crate.type_decls)
          in
          let info =
            match decl.src with
            | ClosureType info -> info
            | _ -> raise Unsupported
          in
          let callee =
            unwrap (FunDecls.find_opt info.closure_body.id fun_decls)
            (* In MIR from a dependency, [*n ^= x] first copies the captured
               borrow. We can only replace the captured places themselves. *)
            |> inline_mutable_dereferences crate
          in
          let callee_body =
            match callee.body with
            | StructuredBody body -> body
            | _ -> raise Unsupported
          in

          let callee_body =
            let f =
              match call.func with
              | FnOpRegular f -> f
              | _ -> raise Unsupported
            in
            instantiate_closure_body num_regions f decl closure_ref info callee
              callee_body
          in

          (* The captured values.

             If we capture a mutable borrow that we just created, we get rid of
             the borrow and directly use the borrowed place. This is correct
             because the place is borrowed until the end of the loop: nothing
             else can use it or change its path. We don't do it for the methods
             of [Option], as the closure can return the borrow. *)
          let captured =
            List.map
              (fun (op : operand) ->
                let borrowed =
                  match op with
                  | Move { kind = PlaceLocal id; _ }
                    when is_for_each && uses id = 2 ->
                      List.find_map
                        (fun (st : statement) ->
                          match st.kind with
                          | Assign
                              ( { kind = PlaceLocal id'; _ },
                                RvRef
                                  ( p,
                                    (BMut | BTwoPhaseMut | BUniqueImmutable),
                                    _ ) )
                            when id = id' -> Some (id, p)
                          | _ -> None)
                        before
                  | _ -> None
                in
                match borrowed with
                | Some (id, p) -> `Place (id, p)
                | None ->
                    let ty =
                      match op with
                      | Copy (p, _) | Move p | Read p -> p.ty
                      | Constant c -> c.ty
                    in
                    `Local (op, fresh_local span ty))
              operands
          in

          let locals = callee_body.locals.locals in
          let arg_ty =
            match arg with
            | Copy (p, _) | Move p | Read p -> p.ty
            | Constant c -> c.ty
          in
          let gets_mut_borrow =
            match List.nth_opt locals 2 with
            | Some
                {
                  local_ty =
                    TAdt
                      {
                        builtin = Some TTuple;
                        generics = { types = [ TRef (_, _, RMut) ]; _ };
                        _;
                      };
                  _;
                } -> true
            | _ -> false
          in
          (let is_useful =
             match target with
             | `Search (Try, _) -> true
             | `Search _ -> in_adapter
             | `Fold _ | `Entry _ | `Option _ -> false
             (* The closure of [retain_mut]: its dictionary can't give back what
                it writes to the item *)
             | `Retain _ -> gets_mut_borrow
             | `ForEach _ | `MapNext _ | `Collect _ -> true
           in
           let arg_ty =
             match (target, arg_ty) with
             | `Search _, TRef (_, ty, RMut) -> ty
             | (`Entry _ | `Retain _), _ ->
                 mk_unit_ty (* always a mutable borrow *)
             | _ -> arg_ty
           in
           let captures_place =
             is_for_each
             && List.exists
                  (function
                    | `Place _ -> true
                    | `Local _ -> false)
                  captured
           in
           if not (is_useful || captures_place) then
             let output = (List.hd locals).local_ty in
             let captured =
               List.filter_map
                 (function
                   | `Local (_, (p : place)) -> Some p.ty
                   | `Place _ -> None)
                 captured
             in
             match target with
             | `Search (Position, _) | `Fold _ ->
                 (* The models of the library work if the closure can only read
                    mutable borrows *)
                 let items = (List.nth locals 2).local_ty in
                 require
                   (has_mut_closure arg_ty
                   || List.exists
                        (contains_mut_borrow ~behind_shared:false)
                        (output :: items :: captured))
             | _ ->
                 require
                   (has_mut_closure arg_ty
                   || List.exists contains_mut_borrow
                        (output :: arg_ty :: captured)));
          (match target with
          | `Collect _ | `Retain _ ->
              (* The library has a model for the closures which only return
                 values, and whose state nobody uses afterwards *)
              let used_later (p : place) =
                let rec root (p : place) =
                  match p.kind with
                  | PlaceLocal id -> Some id
                  (* Somebody else can read what is behind a borrow *)
                  | PlaceProjection (_, Deref) | PlaceGlobal _ -> None
                  | PlaceProjection (p, _) -> root p
                in
                match root p with
                | None -> true
                | Some id -> used_after id
              in
              require
                (contains_mut_borrow (List.hd locals).local_ty
                || (match target with
                   | `Retain _ -> gets_mut_borrow
                   | _ -> contains_mut_borrow arg_ty)
                || List.exists
                     (function
                       | `Local (_, (p : place)) -> contains_mut_borrow p.ty
                       | `Place (_, p) -> used_later p)
                     captured)
          | _ -> ());
          let collected =
            match target with
            | `Collect _ -> Some (fresh_local span dest.ty)
            | _ -> None
          in
          require (callee_body.locals.arg_count = 2);
          let ret, self, args_tuple, others =
            match locals with
            | ret :: self :: args :: others -> (ret, self, args, others)
            | _ -> raise Unsupported
          in
          let new_local (l : local) =
            fresh_local span ~name:l.name l.local_ty
          in
          let ret' = new_local ret in
          (* For [try_for_each]: the type which the closure returns, the variant
             with which we continue, and the one with which we stop *)
          let try_variants () =
            match ret'.ty with
            | TAdt ({ generics = { types = output :: _; _ }; _ } as r) -> (
                let is name =
                  match find_type_decl_by_name name with
                  | Some d -> d.def_id = r.id
                  | None -> false
                in
                let variants continue stop =
                  match TypeDecls.find_opt r.id crate.type_decls with
                  | Some { kind = Enum variants; _ } ->
                      let find name =
                        VariantId.of_int
                          (unwrap
                             (List.find_index
                                (fun (v : variant) -> v.variant_name = name)
                                variants))
                      in
                      (r, find continue, find stop)
                  | _ -> raise Unsupported
                in
                match r.generics.types with
                | _ when r.builtin <> None -> raise Unsupported
                | [ _ ] when output = mk_unit_ty && is "core::option::Option" ->
                    variants "Some" "None"
                | [ _; _ ] when output = mk_unit_ty && is "core::result::Result"
                  -> variants "Ok" "Err"
                | [ _; output ]
                  when output = mk_unit_ty
                       && is "core::ops::control_flow::ControlFlow" ->
                    variants "Continue" "Break"
                | _ -> raise Unsupported)
            | _ -> raise Unsupported
          in
          let option_variants (ty : ty) =
            match ty with
            | TAdt ({ builtin = None; _ } as r) when r.id = option_decl.def_id
              -> (r, none, some)
            | _ -> raise Unsupported
          in
          let args' = new_local args_tuple in
          let others' = List.map new_local others in
          let renamed =
            List.fold_left2
              (fun m (l : local) p -> LocalId.Map.add l.index (place_id p) m)
              LocalId.Map.empty
              (ret :: args_tuple :: others)
              (ret' :: args' :: others')
          in

          (* The locals which are only used during one iteration *)
          let is_bool = arg_ty = TScalar TBool in
          let is_entry =
            match target with
            | `Entry _ -> true
            | _ -> false
          in
          let item_ty =
            match args_tuple.local_ty with
            | TAdt
                { builtin = Some TTuple; generics = { types = [ ty ]; _ }; _ }
              -> ty
            | TAdt { builtin = Some TTuple; generics = { types = []; _ }; _ }
              when is_bool || is_entry -> mk_unit_ty
            | TAdt
                {
                  builtin = Some TTuple;
                  generics = { types = [ _; ty ]; _ };
                  _;
                }
              when init <> None -> ty
            | _ -> raise Unsupported
          in
          (* The closures of [find] and [retain] only borrow the items *)
          let item_borrow, item_ty =
            match (target, item_ty) with
            | `Search (Find, _), TRef (_, ty, RShared) -> (Some RShared, ty)
            | `Retain _, TRef (_, ty, kind) -> (Some kind, ty)
            | (`Search (Find, _) | `Retain _), _ -> raise Unsupported
            | _ -> (None, item_ty)
          in
          let option_ref : type_decl_ref =
            {
              id = option_decl.def_id;
              generics = { empty_generic_args with types = [ item_ty ] };
              builtin = None;
            }
          in
          require (option_decl.generics.trait_clauses = []);
          let it = fresh_local span arg_ty in
          (* [fold]: the accumulator *)
          let acc = Option.map (fun _ -> fresh_local span dest.ty) init in
          (* [position]: the number of items for which we continued *)
          let count =
            match target with
            | `Search (Position, _) -> Some (fresh_local span mk_usize_ty)
            | _ -> None
          in
          let item =
            if is_for_each then fresh_local span (TAdt option_ref) else it
          in
          (* The two cases of the entry of a map *)
          let occupied, vacant =
            match (target, arg_ty) with
            | `Entry ((occupied, _), (vacant, _)), TAdt r ->
                let decl = unwrap (TypeDecls.find_opt r.id crate.type_decls) in
                let payload variant =
                  let fields =
                    Charon.Substitute.type_decl_get_instantiated_field_types
                      decl (Some variant) r.generics
                  in
                  match fields with
                  | [ ty ] ->
                      ( fresh_local span ty,
                        {
                          kind =
                            PlaceProjection
                              (item, Field (Some variant, FieldId.zero));
                          ty;
                        } )
                  | _ -> raise Unsupported
                in
                (Some (payload occupied), Some (payload vacant))
            | _ -> (None, None)
          in
          let dead ps = List.map (fun p -> mk (StorageDead (place_id p))) ps in
          let cleanup = dead (item :: ret' :: args' :: others') in
          let usize n : operand =
            Constant
              {
                kind = CInteger (UnsignedInteger (Usize, Z.of_int n));
                ty = mk_usize_ty;
              }
          in
          (* What to do before the next item *)
          let next_item =
            match count with
            | Some n ->
                mk (Assign (n, BinaryOp (Add OPanic, Read n, usize 1)))
                :: cleanup
            | None -> cleanup
          in

          (* Update the body of the closure *)
          let visitor =
            let is_self_field (p : place) =
              match p.kind with
              | PlaceProjection ({ kind = PlaceLocal id; _ }, Field (None, fid))
                when id = self.index ->
                  (* The closure is consumed by the call *)
                  Some (List.nth captured (FieldId.to_int fid))
              | PlaceProjection
                  ( {
                      kind = PlaceProjection ({ kind = PlaceLocal id; _ }, Deref);
                      _;
                    },
                    Field (None, fid) )
                when id = self.index ->
                  Some (List.nth captured (FieldId.to_int fid))
              | _ -> None
            in
            object
              inherit [_] map_statement as super

              method! visit_place env p =
                match is_self_field p with
                | Some (`Local (_, p)) -> p
                | Some (`Place _) -> raise Unsupported
                | None -> (
                    let ty = p.ty in
                    match p.kind with
                    | PlaceProjection (p', proj) -> (
                        match (is_self_field p', proj) with
                        | Some (`Place (_, p)), Deref -> p
                        | ( Some
                              (`Place
                                 (_, { kind = PlaceProjection (p, Deref); _ })),
                            PtrMetadata ) ->
                            { kind = PlaceProjection (p, PtrMetadata); ty }
                        | _ -> super#visit_place env p)
                    | _ -> super#visit_place env p)

              method! visit_local_id _ id =
                match LocalId.Map.find_opt id renamed with
                | Some id -> id
                | None -> raise Unsupported
            end
          in
          (* Remove the storage statements for the closure itself, and replace the
             [return]s: we either continue the loop, or assign the output and
             leave the block which contains the body (see
             {!resolve_forward_breaks}) *)
          (* How to look at the output of the closure, and the values for which we
             continue and stop *)
          let search_cases search :
              switch_scrutinee * constant_expr * constant_expr =
            let bools continue stop =
              let case b : constant_expr =
                { kind = CBool b; ty = TScalar TBool }
              in
              require (ret'.ty = TScalar TBool);
              (SwitchValue (Move ret'), case continue, case stop)
            in
            let variants (r, continue, stop) =
              let case v : constant_expr =
                { kind = CDiscriminant (r, v); ty = ret'.ty }
              in
              (SwitchDiscriminant ret', case continue, case stop)
            in
            match search with
            | Try -> variants (try_variants ())
            | FindMap -> variants (option_variants ret'.ty)
            | Any | Find | Position -> bools false true
            | All -> bools true false
          in
          let bool_value b : rvalue =
            Use (Constant { kind = CBool b; ty = TScalar TBool }, NoRetag)
          in
          (* The result if the closure stops the loop *)
          let found = function
            | Try | FindMap -> Use (Move ret', NoRetag)
            | Any -> bool_value true
            | All -> bool_value false
            | Find -> Use (Move item, NoRetag)
            | Position ->
                let r, _, some = option_variants dest.ty in
                Aggregate
                  (AggregatedAdt (r, Some some, None), [ Read (unwrap count) ])
          in
          (* The result if there are no more items *)
          let not_found search : rvalue =
            let none () =
              let r, none, _ = option_variants dest.ty in
              Aggregate (AggregatedAdt (r, Some none, None), [])
            in
            match search with
            | Try ->
                let r, continue, _ = try_variants () in
                Aggregate
                  ( AggregatedAdt (r, Some continue, None),
                    [ Constant mk_unit_const ] )
            | Any -> bool_value false
            | All -> bool_value true
            | Find | FindMap | Position -> none ()
          in
          (* [retain]: put the item back into the vector *)
          let keep_item functions =
            let vec_ty =
              match arg_ty with
              | TRef (_, ty, RMut) -> ty
              | _ -> raise Unsupported
            in
            let vec_ref =
              fresh_local span (TRef (fresh_region (), vec_ty, RMut))
            in
            let unit = fresh_local span mk_unit_ty in
            let value =
              {
                kind = PlaceProjection (item, Field (Some some, FieldId.zero));
                ty = item_ty;
              }
            in
            ( vec_ref,
              [
                mk
                  (Assign
                     ( vec_ref,
                       RvRef
                         ( { kind = PlaceProjection (it, Deref); ty = vec_ty },
                           BMut,
                           Constant mk_unit_const ) ));
                mk
                  (Call
                     ( {
                         call with
                         func = FnOpRegular (functions "push");
                         args = [ Move vec_ref; Move value ];
                       },
                       unit,
                       unwind ));
              ] )
          in
          let exit_closure depth (st : statement) : statement list =
            match (target, dest.ty) with
            | `ForEach _, _ -> cleanup @ [ { st with kind = Continue depth } ]
            | `Fold _, _ ->
                (mk (Assign (unwrap acc, Use (Move ret', NoRetag))) :: cleanup)
                @ [ { st with kind = Continue depth } ]
            | `Search (search, _), _ ->
                let block statements : block =
                  { span; block_id = BlockId.zero; statements }
                in
                let scrutinee, continue, stop = search_cases search in
                [
                  mk
                    (Switch
                       ( {
                           scrutinee;
                           branches =
                             [
                               (continue, BranchId.of_int 0);
                               (stop, BranchId.of_int 1);
                             ];
                           fallback = None;
                         },
                         [
                           block (next_item @ [ mk (Continue depth) ]);
                           block
                             ((mk (Assign (dest, found search)) :: cleanup)
                             @ [ mk (Break depth) ]);
                         ] ));
                ]
            | `Retain functions, _ ->
                let block statements : block =
                  { span; block_id = BlockId.zero; statements }
                in
                let case b : constant_expr =
                  { kind = CBool b; ty = TScalar TBool }
                in
                require (ret'.ty = TScalar TBool);
                let vec_ref, push = keep_item functions in
                [
                  mk
                    (Switch
                       ( {
                           scrutinee = SwitchValue (Move ret');
                           branches =
                             [
                               (case false, BranchId.of_int 0);
                               (case true, BranchId.of_int 1);
                             ];
                           fallback = None;
                         },
                         [
                           block (cleanup @ [ mk (Continue depth) ]);
                           block
                             (push @ dead [ vec_ref ] @ cleanup
                             @ [ mk (Continue depth) ]);
                         ] ));
                ]
            | `Collect (_, (_, push)), _ ->
                let vec = Option.get collected in
                let vec_ref =
                  fresh_local span (TRef (fresh_region (), vec.ty, RMut))
                in
                let unit = fresh_local span mk_unit_ty in
                [
                  mk
                    (Assign (vec_ref, RvRef (vec, BMut, Constant mk_unit_const)));
                  mk
                    (Call
                       ( {
                           call with
                           func = FnOpRegular push;
                           args = [ Move vec_ref; Move ret' ];
                         },
                         unit,
                         unwind ));
                  mk (StorageDead (place_id vec_ref));
                ]
                @ cleanup
                @ [ { st with kind = Continue depth } ]
            | `Entry (_, (_, insert)), _ ->
                let vacant, _ = unwrap vacant in
                [
                  mk
                    (Call
                       ( {
                           call with
                           func = FnOpRegular insert;
                           args = [ Move vacant; Move ret' ];
                         },
                         dest,
                         unwind ));
                  mk (Break depth);
                ]
            | (`Option true | `MapNext _), TAdt output ->
                [
                  mk
                    (Assign
                       ( dest,
                         Aggregate
                           ( AggregatedAdt (output, Some some, None),
                             [ Move ret' ] ) ));
                  mk (Break depth);
                ]
            | `Option false, _ ->
                [
                  mk (Assign (dest, Use (Move ret', NoRetag))); mk (Break depth);
                ]
            | _ -> raise Unsupported
          in
          (* [try_for_each], [any], etc.: does a statement give the closure an
             output for which we know whether to stop? This is the case for
             [Ok(())], [Err(x)], [true] and the operator [?], which only returns
             failures. Then we directly jump and don't look at the output, which
             other paths may not have. *)
          let known_output (st : statement) : [ `Continue | `Stop ] option =
            let search =
              match target with
              | `Search (search, _) -> search
              | _ -> raise Unsupported
            in
            let of_kind kind =
              let _, continue, stop = search_cases search in
              if kind = continue.kind then Some `Continue
              else if kind = stop.kind then Some `Stop
              else None
            in
            match st.kind with
            | Assign ({ kind = PlaceLocal id; _ }, rv) when id = ret.index -> (
                match (rv, ret'.ty) with
                | Aggregate (AggregatedAdt (_, Some v, None), _), TAdt r ->
                    of_kind (CDiscriminant (r, v))
                | Use (Constant { kind = CBool b; _ }, _), _ ->
                    of_kind (CBool b)
                | _ -> None)
            | Call
                ( { func = FnOpRegular { kind = Fun fid; _ }; _ },
                  { kind = PlaceLocal id; _ },
                  _ )
              when id = ret.index -> (
                match FunDecls.find_opt fid crate.fun_decls with
                | Some { src = TraitImplFun (_, trait_ref, _, _); _ } -> (
                    match
                      TraitDecls.find_opt trait_ref.id crate.trait_decls
                    with
                    | Some d
                      when ExtractName.match_name crate
                             (NameMatcher.parse_pattern
                                "core::ops::try_trait::FromResidual")
                             d.item_meta.name -> (
                        match search with
                        | Try -> Some `Stop
                        | FindMap -> Some `Continue
                        | _ -> None)
                    | _ -> None)
                | _ -> None)
            | _ -> None
          in
          let rec known_exit after (before : statement list) =
            match before with
            | ({ kind = StorageDead _ | StorageLive _ | Borrowck _; _ } as st)
              :: before -> known_exit (st :: after) before
            | st :: before ->
                Option.map
                  (fun v -> (List.rev before, v, st, after))
                  (known_output st)
            | [] -> None
          in
          let rec update_block depth (b : block) : block =
            let known =
              match (target, List.rev b.statements) with
              | `Search _, ({ kind = Return; _ } as jump) :: before ->
                  Option.map (fun x -> (jump, x)) (known_exit [] before)
              | _ -> None
            in
            let update = List.concat_map (update_statement depth) in
            let statements =
              match known with
              | None -> update b.statements
              | Some (jump, (before, `Continue, _, after)) ->
                  update (before @ after)
                  @ next_item
                  @ [ { jump with kind = Continue depth } ]
              | Some (jump, (before, `Stop, st, after)) ->
                  let set_dest (st : statement) =
                    match (target, st.kind) with
                    | `Search ((Try | FindMap), _), Assign (_, rv) ->
                        { st with kind = Assign (dest, rv) }
                    | `Search ((Try | FindMap), _), Call (c, _, u) ->
                        { st with kind = Call (c, dest, u) }
                    | `Search (search, _), _ ->
                        { st with kind = Assign (dest, found search) }
                    | _ -> raise Unsupported
                  in
                  update before
                  @ List.map set_dest (update_statement depth st)
                  @ update after @ cleanup
                  @ [ { jump with kind = Break depth } ]
            in
            { b with statements }
          and update_statement depth (st : statement) : statement list =
            match st.kind with
            | (StorageLive id | StorageDead id) when id = self.index -> []
            | Borrowck _ -> []
            | Return -> exit_closure depth st
            | Loop b -> [ { st with kind = Loop (update_block (depth + 1) b) } ]
            | Switch (data, bs) ->
                (* The visitor updates the scrutinee *)
                let data =
                  match
                    visitor#visit_statement ()
                      { st with kind = Switch (data, []) }
                  with
                  | { kind = Switch (data, _); _ } -> data
                  | _ -> raise Unsupported
                in
                [
                  {
                    st with
                    kind = Switch (data, List.map (update_block depth) bs);
                  };
                ]
            | InlineAsm _ -> raise Unsupported
            | _ ->
                (* The interpreter ignores the unwind blocks *)
                let strip (b : block) =
                  { b with statements = [ { st with kind = UnwindResume } ] }
                in
                let kind =
                  match st.kind with
                  | Call (c, p, u) -> Call (c, p, strip u)
                  | Assert (a, e, u) -> Assert (a, e, strip u)
                  | Drop (p, g, k, u) -> Drop (p, g, k, strip u)
                  | DropEmptyBox (p, u) -> DropEmptyBox (p, strip u)
                  | Panic (c, u) -> Panic (c, strip u)
                  | k -> k
                in
                [ visitor#visit_statement () { st with kind } ]
          in
          let closure_body = update_block 0 callee_body.body in

          (* Generate the loop *)
          let mk_block statements : block =
            { span; block_id = BlockId.zero; statements }
          in
          let item_value =
            {
              kind = PlaceProjection (item, Field (Some some, FieldId.zero));
              ty = item_ty;
            }
          in
          let scrutinee, none_value, some_value =
            if is_bool then
              let case b : constant_expr =
                { kind = CBool b; ty = TScalar TBool }
              in
              (SwitchValue (Move item), case false, case true)
            else
              let case v : constant_expr =
                { kind = CDiscriminant (option_ref, v); ty = item.ty }
              in
              (SwitchDiscriminant item, case none, case some)
          in
          let tuple_ref =
            match args'.ty with
            | TAdt r -> r
            | _ -> raise Unsupported
          in
          let match_item none_case some_case =
            mk
              (Switch
                 ( {
                     scrutinee;
                     branches =
                       [
                         (none_value, BranchId.of_int 0);
                         (some_value, BranchId.of_int 1);
                       ];
                     fallback = None;
                   },
                   [ mk_block none_case; mk_block some_case ] ))
          in
          let borrow_item, closure_args =
            match item_borrow with
            | Some kind ->
                let borrow =
                  fresh_local span (TRef (fresh_region (), item_ty, kind))
                in
                let kind =
                  match kind with
                  | RShared -> BShared
                  | RMut -> BMut
                in
                ( [
                    mk
                      (Assign
                         ( borrow,
                           RvRef (item_value, kind, Constant mk_unit_const) ));
                  ],
                  [ Move borrow ] )
            | _ when is_bool || is_entry -> ([], [])
            | _ ->
                ( [],
                  List.map (fun acc -> Move acc) (Option.to_list acc)
                  @ [ Move item_value ] )
          in
          let call_closure =
            borrow_item
            @ mk
                (Assign
                   ( args',
                     Aggregate
                       (AggregatedAdt (tuple_ref, None, None), closure_args) ))
              :: closure_body.statements
          in
          let unit_ref =
            match mk_unit_ty with
            | TAdt r -> r
            | _ -> raise Unsupported
          in
          let locals =
            List.filter_map
              (function
                | `Local (_, p) -> Some p
                | `Place _ -> None)
              captured
          in
          let after =
            match (target, dest.ty) with
            | ( ( `ForEach next
                | `Fold next
                | `Search (_, next)
                | `Collect (next, _) ),
                _ ) -> (
                let iterator =
                  match (target, borrowed_iterator, arg_ty) with
                  | `Search _, Some (_, p), _ -> p
                  | `Search _, None, TRef (_, ty, RMut) ->
                      { kind = PlaceProjection (it, Deref); ty }
                  | `Search _, _, _ -> raise Unsupported
                  | _ -> it
                in
                let it_ref =
                  fresh_local span (TRef (fresh_region (), iterator.ty, RMut))
                in
                (* What to do when there are no more items *)
                let finish =
                  match target with
                  | `Search (search, _) ->
                      [ mk (Assign (dest, not_found search)) ]
                  | _ -> []
                in
                let loop =
                  [
                    mk
                      (Assign
                         (it_ref, RvRef (iterator, BMut, Constant mk_unit_const)));
                    mk
                      (Call
                         ( {
                             call with
                             func = FnOpRegular next;
                             args = [ Move it_ref ];
                           },
                           item,
                           unwind ));
                    mk (StorageDead (place_id it_ref));
                    match_item (finish @ cleanup @ [ mk (Break 0) ]) [];
                  ]
                  @ call_closure
                in
                (match (collected, target) with
                | Some vec, `Collect (_, (new_, _)) ->
                    [
                      mk
                        (Call
                           ( { call with func = FnOpRegular new_; args = [] },
                             vec,
                             unwind ));
                    ]
                | _ -> [])
                @ (if borrowed_iterator = None then
                     [ mk (Assign (it, Use (arg, NoRetag))) ]
                   else [])
                @ (match (acc, init, count) with
                  | Some acc, Some init, _ ->
                      [ mk (Assign (acc, Use (init, NoRetag))) ]
                  | _, _, Some n -> [ mk (Assign (n, Use (usize 0, NoRetag))) ]
                  | _ -> [])
                @ [ { st with kind = Loop (mk_block loop) } ]
                @ dead ((it :: Option.to_list count) @ locals)
                @
                match (collected, target) with
                | Some vec, _ -> [ mk (Assign (dest, Use (Move vec, NoRetag))) ]
                | None, `Search _ -> []
                | None, `Fold _ ->
                    [ mk (Assign (dest, Use (Move (unwrap acc), NoRetag))) ]
                | None, _ ->
                    [
                      mk
                        (Assign
                           ( dest,
                             Aggregate (AggregatedAdt (unit_ref, None, None), [])
                           ));
                    ])
            | `Retain functions, _ ->
                let vec_ty =
                  match arg_ty with
                  | TRef (_, ty, RMut) -> ty
                  | _ -> raise Unsupported
                in
                let vec = { kind = PlaceProjection (it, Deref); ty = vec_ty } in
                let items = fresh_local span vec_ty in
                (* Call a method with a mutable borrow of a vector *)
                let on_borrow name p dest =
                  let vec_ref =
                    fresh_local span (TRef (fresh_region (), vec_ty, RMut))
                  in
                  [
                    mk
                      (Assign (vec_ref, RvRef (p, BMut, Constant mk_unit_const)));
                    mk
                      (Call
                         ( {
                             call with
                             func = FnOpRegular (functions name);
                             args = [ Move vec_ref ];
                           },
                           dest,
                           unwind ));
                    mk (StorageDead (place_id vec_ref));
                  ]
                in
                let loop =
                  on_borrow "take_first" items item
                  @ [ match_item (cleanup @ [ mk (Break 0) ]) [] ]
                  @ call_closure
                in
                mk (Assign (it, Use (arg, NoRetag)))
                :: on_borrow "take_all" vec items
                @ [ { st with kind = Loop (mk_block loop) } ]
                @ dead (items :: it :: locals)
                @ [
                    mk
                      (Assign
                         ( dest,
                           Aggregate (AggregatedAdt (unit_ref, None, None), [])
                         ));
                  ]
            | `Entry ((occupied_id, into_mut), (vacant_id, _)), _ ->
                let entry_ref =
                  match arg_ty with
                  | TAdt r -> r
                  | _ -> raise Unsupported
                in
                let case v : constant_expr =
                  { kind = CDiscriminant (entry_ref, v); ty = arg_ty }
                in
                let take payload =
                  let p, value = unwrap payload in
                  (p, mk (Assign (p, Use (Move value, NoRetag))))
                in
                let occupied, take_occupied = take occupied in
                let vacant, take_vacant = take vacant in
                [
                  mk (Assign (it, Use (arg, NoRetag)));
                  mk
                    (Switch
                       ( {
                           scrutinee = SwitchDiscriminant it;
                           branches =
                             [
                               (case occupied_id, BranchId.of_int 0);
                               (case vacant_id, BranchId.of_int 1);
                             ];
                           fallback = None;
                         },
                         [
                           mk_block
                             [
                               take_occupied;
                               mk
                                 (Call
                                    ( {
                                        call with
                                        func = FnOpRegular into_mut;
                                        args = [ Move occupied ];
                                      },
                                      dest,
                                      unwind ));
                             ];
                           mk_block
                             [
                               take_vacant;
                               { st with kind = Loop (mk_block call_closure) };
                             ];
                         ] ));
                ]
                @ cleanup
                @ dead (occupied :: vacant :: locals)
            | (`Option _ | `MapNext _), TAdt output ->
                let get_item =
                  match target with
                  | `MapNext next ->
                      [
                        mk
                          (Call
                             ( {
                                 call with
                                 func = FnOpRegular next;
                                 args = [ Move it ];
                               },
                               item,
                               unwind ));
                      ]
                  | _ -> []
                in
                let none_case =
                  [
                    mk
                      (Assign
                         ( dest,
                           Aggregate
                             (AggregatedAdt (output, Some none, None), []) ));
                  ]
                in
                (mk (Assign (it, Use (arg, NoRetag))) :: get_item)
                @ [
                    match_item none_case
                      [ { st with kind = Loop (mk_block call_closure) } ];
                  ]
                @ cleanup @ dead locals
            | _ -> raise Unsupported
          in

          (* Remove the closure and the borrows we don't need *)
          let removed =
            List.filter_map
              (function
                | `Place (id, _) -> Some id
                | `Local _ -> None)
              captured
            @ List.map fst (Option.to_list borrowed_iterator)
          in
          let before =
            List.concat_map
              (fun (st : statement) ->
                match st.kind with
                | Assign ({ kind = PlaceLocal id; _ }, _) when id = closure ->
                    List.filter_map
                      (function
                        | `Local (op, p) ->
                            Some (mk (Assign (p, Use (op, NoRetag))))
                        | `Place _ -> None)
                      captured
                    |> List.rev
                | Assign ({ kind = PlaceLocal id; _ }, _)
                  when List.mem id removed -> []
                | _ when is_borrowck_of closure st -> []
                | _ -> [ st ])
              before
          in
          changed := true;
          (match target with
          | `Search (Try, _) -> unfolded_try := true
          | _ -> ());
          unused := (closure :: Option.to_list variable) @ removed @ !unused;
          inlined := TypeDeclId.TreeSet.add decl.def_id !inlined;
          List.rev_append before after
        in

        (* If a call is [collect] and its argument comes from [map], just
           before: return the call to [map], the statements before it, the
           variable that we don't need anymore and the statements between the
           two calls *)
        let find_map_collect (before : statement list) (f : fn_ptr)
            (call : call) (dest : place) =
          match (next_of_method "collect" fresh_region f, call.args) with
          | exception Unsupported -> None
          | None, _ -> None
          | Some _, [ Move { kind = PlaceLocal id; _ } ] when uses id = 2 -> (
              let rec find between (sts : statement list) =
                match sts with
                | ({ kind = StorageLive _ | StorageDead _ | Borrowck _; _ } as
                   st)
                  :: sts -> find (st :: between) sts
                | {
                    kind =
                      Call
                        ( ({ func = FnOpRegular f; _ } as call),
                          { kind = PlaceLocal id'; _ },
                          _ );
                    _;
                  }
                  :: sts
                  when id' = id -> Some (f, call, between, sts)
                | _ -> None
              in
              match find [] before with
              | None -> None
              | Some (map, call, between, before) -> (
                  match next_of_method "map" fresh_region map with
                  | None -> None
                  | Some next ->
                      Option.map
                        (fun vec ->
                          (`Collect (next, vec), before, call, Some id, between))
                        (Option.map
                           (fun f -> (f "new", f "push"))
                           (vec_functions fresh_region dest.ty))))
          | _ -> None
        in

        (* A lazy adapter with a closure:
           {[
             a = filter(move it, move f); iter = move a;
             loop { .. x = next(&mut iter); .. }
           ]}

           The library defines [next] of [Filter], [FilterMap] and [Map] as
           [it.find(&mut f)], [it.find_map(&mut f)] and [it.next().map(&mut f)].
           If there is only one call to [next], we inline the closure there:
           {[
             it' = move it;
             loop { .. x = find(&mut it', f); .. }
           ]}

           We then evaluate the captured borrows for each item, instead of once
           for all. This makes no difference: nothing else can change what they
           borrow while the adapter lives, and we check that nobody assigns the
           pointers on the path to it. We don't support other captured values:
           the closure could change them from one item to the next one.

           We return the statements before the call to [filter], and those which
           replace it and what comes after it. *)
        let expose_adapter (before : statement list) (st : statement)
            (f : fn_ptr) (call : call) (dest : place) (after : statement list) :
            (statement list * statement list) option =
          let kinds =
            [
              ("filter", fun next -> `Search (Find, next));
              ("filter_map", fun next -> `Search (FindMap, next));
              ("map", fun next -> `MapNext next);
            ]
          in
          match (call.args, dest.kind) with
          | [ arg; Move { kind = PlaceLocal closure; _ } ], PlaceLocal adapter
            when has_mut_closure dest.ty -> (
              let target =
                List.find_map
                  (fun (name, kind) ->
                    Option.map
                      (fun next -> (next, kind next))
                      (next_of_method name fresh_region f))
                  kinds
              in
              match target with
              | None -> None
              | Some (next, target) ->
                  let used_twice id = uses_without_drops id = 2 in
                  let is_def id (st : statement) =
                    match st.kind with
                    | Assign ({ kind = PlaceLocal id'; _ }, _) -> id = id'
                    | _ -> false
                  in
                  (* Take the definitions of the closure and of what it captures *)
                  let take id =
                    require (used_twice id);
                    unwrap (List.find_opt (is_def id) before)
                  in
                  let closure_def = take closure in
                  let borrows =
                    match closure_def.kind with
                    | Assign (_, Aggregate (AggregatedAdt (_, None, None), ops))
                      ->
                        List.map
                          (function
                            | Move { kind = PlaceLocal id; _ } -> take id
                            | _ -> raise Unsupported)
                          ops
                    | _ -> raise Unsupported
                  in
                  let rec prefixes (p : place) =
                    p
                    ::
                    (match p.kind with
                    | PlaceProjection (p, (Deref | Field _)) -> prefixes p
                    | PlaceLocal _ -> []
                    | _ -> raise Unsupported)
                  in
                  let rec same_place (p : place) (p' : place) =
                    match (p.kind, p'.kind) with
                    | PlaceLocal id, PlaceLocal id' -> id = id'
                    | PlaceProjection (p, e), PlaceProjection (p', e') ->
                        e = e' && same_place p p'
                    | _ -> false
                  in
                  let paths =
                    List.concat_map
                      (fun (st : statement) ->
                        match st.kind with
                        | Assign (_, RvRef (p, _, Constant _)) -> prefixes p
                        | Assign
                            ( _,
                              RvRef
                                ( p,
                                  _,
                                  ( Copy
                                      ( {
                                          kind =
                                            PlaceProjection (p', PtrMetadata);
                                          _;
                                        },
                                        _ )
                                  | Read
                                      {
                                        kind = PlaceProjection (p', PtrMetadata);
                                        _;
                                      } ) ) ) -> prefixes p @ prefixes p'
                        | _ -> raise Unsupported)
                      borrows
                  in
                  let check_assigned =
                    object
                      inherit [_] iter_statement as super

                      method! visit_statement env st =
                        (match st.kind with
                        | Assign (p, _) | Call (_, p, _) ->
                            require (not (List.exists (same_place p) paths))
                        | InlineAsm _ -> raise Unsupported
                        | _ -> ());
                        super#visit_statement env st
                    end
                  in
                  List.iter (check_assigned#visit_statement ()) after;
                  let arg_ty =
                    match arg with
                    | Copy (p, _) | Move p | Read p -> p.ty
                    | Constant c -> c.ty
                  in
                  let inner = fresh_local st.span arg_ty in
                  let mk kind = { st with kind; comments_before = [] } in
                  let gone = ref [ adapter ] in
                  let found = ref false in
                  (* Replace the call to [next] *)
                  let site (next_st : statement) opt unwind =
                    require (not !found);
                    found := true;
                    let inner_ref =
                      fresh_local st.span
                        (TRef (fresh_region (), inner.ty, RMut))
                    in
                    let borrow =
                      mk
                        (Assign
                           ( inner_ref,
                             RvRef (inner, BMut, Constant mk_unit_const) ))
                    in
                    let before = borrow :: closure_def :: List.rev borrows in
                    let call =
                      {
                        call with
                        args =
                          [
                            Move inner_ref;
                            Move { kind = PlaceLocal closure; ty = mk_unit_ty };
                          ];
                      }
                    in
                    inline_call ~in_adapter:true before next_st call opt unwind
                      (fun _ -> true)
                      target
                  in
                  let rec replace iter (ss : statement list) =
                    match ss with
                    | [] -> []
                    | { kind = Drop ({ kind = PlaceLocal id; _ }, _, _, _); _ }
                      :: ss
                      when id = iter -> replace iter ss
                    | {
                        kind =
                          Assign
                            ( { kind = PlaceLocal r; _ },
                              RvRef
                                ( { kind = PlaceLocal id; _ },
                                  (BMut | BTwoPhaseMut),
                                  _ ) );
                        _;
                      }
                      :: ss
                      when id = iter -> replace_call iter r ss
                    | ({ kind = Loop b; _ } as st) :: ss ->
                        let b =
                          { b with statements = replace iter b.statements }
                        in
                        { st with kind = Loop b } :: replace iter ss
                    | ({ kind = Switch (data, bs); _ } as st) :: ss ->
                        let bs =
                          List.map
                            (fun (b : block) ->
                              { b with statements = replace iter b.statements })
                            bs
                        in
                        { st with kind = Switch (data, bs) } :: replace iter ss
                    | st :: ss -> st :: replace iter ss
                  and replace_call iter r (ss : statement list) =
                    require (used_twice r);
                    gone := r :: !gone;
                    match ss with
                    | ({ kind = StorageLive _ | StorageDead _ | Borrowck _; _ }
                       as st)
                      :: ss -> st :: replace_call iter r ss
                    | {
                        kind =
                          Assign
                            ( { kind = PlaceLocal r'; _ },
                              ( RvRef
                                  ( {
                                      kind =
                                        PlaceProjection
                                          ({ kind = PlaceLocal id; _ }, Deref);
                                      _;
                                    },
                                    (BMut | BTwoPhaseMut),
                                    _ )
                              | Use (Move { kind = PlaceLocal id; _ }, _) ) );
                        _;
                      }
                      :: ss
                      when id = r -> replace_call iter r' ss
                    | ({
                         kind =
                           Call
                             ( {
                                 func = FnOpRegular f;
                                 args = [ Move { kind = PlaceLocal id; _ } ];
                                 _;
                               },
                               opt,
                               unwind );
                         _;
                       } as st)
                      :: ss
                      when id = r && is_next f ->
                        site st opt unwind @ replace iter ss
                    | _ -> raise Unsupported
                  in
                  (* Follow the adapter until it reaches the variable of the loop *)
                  let rec follow iter (ss : statement list) =
                    match ss with
                    | {
                        kind =
                          Assign
                            ( { kind = PlaceLocal id'; _ },
                              Use (Move { kind = PlaceLocal id; _ }, _) );
                        _;
                      }
                      :: ss
                      when id = iter ->
                        gone := id' :: !gone;
                        follow id' ss
                    | {
                        kind =
                          Call
                            ( {
                                func = FnOpRegular f;
                                args = [ Move { kind = PlaceLocal id; _ } ];
                                _;
                              },
                              { kind = PlaceLocal id'; _ },
                              _ );
                        _;
                      }
                      :: ss
                      when id = iter && is_identity_into_iter f ->
                        gone := id' :: !gone;
                        follow id' ss
                    | ({ kind = StorageLive _ | StorageDead _ | Borrowck _; _ }
                       as st)
                      :: ss -> st :: follow iter ss
                    | st :: ss when uses_in [ st ] iter = 0 ->
                        st :: follow iter ss
                    | _ ->
                        require (used_twice iter);
                        replace iter ss
                  in
                  let after = follow adapter after in
                  require !found;
                  let removed = closure_def :: borrows in
                  let before =
                    List.filter (fun st -> not (List.memq st removed)) before
                  in
                  add_callees [ next ];
                  unused := !gone @ !unused;
                  Some (before, mk (Assign (inner, Use (arg, NoRetag))) :: after)
              )
          | _ -> None
        in

        (* Collect the items of an adapter with such a closure into a vector: call
           [next] in a loop, for {!expose_adapter} *)
        let extend_functions (f : fn_ptr) (collection : ty) (it : ty) =
          match (f.kind, iterator_decl) with
          | Fun id, Some iterator -> (
              let trait_name (id : trait_decl_id) =
                match TraitDecls.find_opt id crate.trait_decls with
                | Some d -> (
                    match List.rev d.item_meta.name with
                    | PeIdent (name, _) :: _ -> name
                    | _ -> "")
                | None -> ""
              in
              match FunDecls.find_opt id crate.fun_decls with
              | Some
                  { src = TraitImplFun (_, { id = trait; _ }, _, _); item_meta; _ }
                when trait_name trait = "Extend"
                     && not item_meta.is_local -> (
                  match List.rev item_meta.name with
                  | PeIdent ("extend", _) :: _ ->
                      (* The iterator is its own [IntoIterator] *)
                      let next =
                        List.find_map
                          (fun (tr : poly_trait_ref) ->
                            match tr.binder_value.kind with
                            | TraitImpl
                                { generics = { types = ty :: _; trait_refs; _ }; _ }
                              when trait_name tr.binder_value.trait_decl_ref.id
                                   = "IntoIterator"
                                   && ty_erase_regions ty = ty_erase_regions it
                              ->
                                List.find_map
                                  (fun (tr : poly_trait_ref) ->
                                    let tr = tr.binder_value in
                                    if tr.trait_decl_ref.id = iterator.def_id
                                    then
                                      TraitMethodId.Map.bindings iterator.methods
                                      |> List.find_map
                                           (fun (id, (m : trait_method binder)) ->
                                             if m.binder_value.name = "next" then
                                               next_of_method "next" fresh_region
                                                 {
                                                   kind = TraitMethod (tr, id);
                                                   generics = empty_generic_args;
                                                 }
                                             else None)
                                    else None)
                                  trait_refs
                            | _ -> None)
                          f.generics.trait_refs
                        |> unwrap
                      in
                      (match vec_functions fresh_region collection with
                      | Some vec -> Some (next, vec "push", mk_unit_ty, false)
                      | None ->
                          let id, args =
                            match collection with
                            | TAdt { id; generics; builtin = None } ->
                                (id, generics)
                            | _ -> raise Unsupported
                          in
                          let is_std =
                            match TypeDecls.find_opt id crate.type_decls with
                            | Some { item_meta = { name; _ }; _ } -> (
                                match (name, List.rev name) with
                                | ( PeIdent (("std" | "hashbrown"), _) :: _,
                                    PeIdent (("HashSet" | "HashMap"), _) :: _ )
                                  -> true
                                | _ -> false)
                            | None -> false
                          in
                          require is_std;
                          (* The function [insert] of the same type *)
                          let d =
                            FunDecls.values crate.fun_decls
                            |> List.find_opt (fun (d : fun_decl) ->
                                   match
                                     (List.rev d.item_meta.name, d.src,
                                      d.signature.inputs)
                                   with
                                   | ( PeIdent ("insert", _) :: _,
                                       InherentImplFun _,
                                       TRef (_, TAdt { id = id'; _ }, RMut) :: _
                                     ) -> id' = id
                                   | _ -> false)
                            |> unwrap
                          in
                          let params = d.generics.types in
                          require
                            (List.length params >= List.length args.types);
                          (* The associated types of the bounds are parameters
                             of their own. We find them in the bounds of
                             [extend], which has the same ones. *)
                          let bound =
                            ref
                              (List.filteri
                                 (fun i _ -> i < List.length args.types)
                                 params
                              |> List.map (fun (p : type_param) -> p.index)
                              |> fun ids -> List.combine ids args.types)
                          in
                          List.iter
                            (fun (c : trait_param) ->
                              let r = c.trait.binder_value in
                              let matches (tr : poly_trait_ref) =
                                let r' = tr.binder_value.trait_decl_ref in
                                if
                                  r'.id = r.id
                                  && List.compare_lengths r.generics.types
                                       r'.generics.types
                                     = 0
                                then
                                  let pairs =
                                    List.combine r.generics.types
                                      r'.generics.types
                                  in
                                  let known, unknown =
                                    List.partition
                                      (function
                                        | TVar (Free id), _ ->
                                            List.mem_assoc id !bound
                                        | _ -> true)
                                      pairs
                                  in
                                  if
                                    known <> []
                                    && List.for_all
                                         (function
                                           | TVar (Free id), ty ->
                                               ty_erase_regions
                                                 (List.assoc id !bound)
                                               = ty_erase_regions ty
                                           | _ -> false)
                                         known
                                  then
                                    Some
                                      (List.filter_map
                                         (function
                                           | TVar (Free id), ty -> Some (id, ty)
                                           | _ -> None)
                                         unknown)
                                  else None
                                else None
                              in
                              match
                                List.find_map matches f.generics.trait_refs
                              with
                              | Some found -> bound := found @ !bound
                              | None -> ())
                            d.generics.trait_clauses;
                          let of_types =
                            {
                              empty_generic_args with
                              types =
                                List.map
                                  (fun (p : type_param) ->
                                    unwrap (List.assoc_opt p.index !bound))
                                  params;
                              regions =
                                List.map
                                  (fun _ -> fresh_region ())
                                  d.generics.regions;
                            }
                          in
                          let subst =
                            Charon.Substitute.make_subst_from_generics
                              { d.generics with trait_clauses = [] }
                              of_types Self
                          in
                          let trait_refs =
                            List.map
                              (fun (c : trait_param) ->
                                let expected =
                                  Charon.Substitute.st_substitute_visitor
                                    #visit_trait_decl_ref subst
                                    c.trait.binder_value
                                in
                                List.find_opt
                                  (fun (tr : poly_trait_ref) ->
                                    let r = tr.binder_value.trait_decl_ref in
                                    r.id = expected.id
                                    && List.map ty_erase_regions
                                         r.generics.types
                                       = List.map ty_erase_regions
                                           expected.generics.types)
                                  f.generics.trait_refs
                                |> unwrap)
                              d.generics.trait_clauses
                          in
                          let insert =
                            {
                              kind = Fun d.def_id;
                              generics = { of_types with trait_refs };
                            }
                          in
                          let output =
                            Charon.Substitute.st_substitute_visitor#visit_ty
                              subst d.signature.output
                          in
                          Some
                            ( next,
                              insert,
                              output,
                              List.length d.signature.inputs = 3 ))
                  | _ -> None)
              | _ -> None)
          | _ -> None
        in

        (* The same for [extend] of a vector, a hash set or a hash map, which adds
           the items in order:
           {[
             extend(move v, move it);

               ~~>

             loop {
               match next(&mut it) { None => break, Some(x) => push(v, x) }
             }
           ]} *)
        let extend_from_adapter (st : statement) (f : fn_ptr) (call : call)
            (dest : place) (unwind : block) : statement list option =
          match call.args with
          | [ (Move { ty = TRef (_, collection, RMut); _ } as target);
              (Move { ty; _ } as arg) ]
            when has_mut_closure ty -> (
              match extend_functions f collection ty with
              | None -> None
              | Some (next, insert, output, is_map) ->
                  let next_out =
                    match (is_map, collection) with
                    | true, TAdt { generics = { types = k :: v :: _; _ }; _ } ->
                        mk_tuple_ty [ k; v ]
                    | false, TAdt { generics = { types = x :: _; _ }; _ } -> x
                    | _ -> raise Unsupported
                  in
                  let option_ref : type_decl_ref =
                    {
                      id = option_decl.def_id;
                      generics = { empty_generic_args with types = [ next_out ] };
                      builtin = None;
                    }
                  in
                  let local ty = fresh_local st.span ty in
                  let borrow (p : place) =
                    local (TRef (fresh_region (), p.ty, RMut))
                  in
                  let it = local ty in
                  let it_ref = borrow it in
                  let item = local (TAdt option_ref) in
                  let to_ =
                    local (TRef (fresh_region (), collection, RMut))
                  in
                  let all =
                    { kind = PlaceProjection (to_, Deref); ty = collection }
                  in
                  let to_ref = borrow all in
                  let result = local output in
                  let mk kind = { st with kind; comments_before = [] } in
                  let mk_block statements : block =
                    { span = st.span; block_id = BlockId.zero; statements }
                  in
                  let set p rv = mk (Assign (p, rv)) in
                  let borrow_mut p = RvRef (p, BMut, Constant mk_unit_const) in
                  let call_fn f args dest =
                    mk
                      (Call
                         ({ call with func = FnOpRegular f; args }, dest, unwind))
                  in
                  let dead ps =
                    List.map (fun p -> mk (StorageDead (place_id p))) ps
                  in
                  let case v : constant_expr =
                    { kind = CDiscriminant (option_ref, v); ty = item.ty }
                  in
                  let value =
                    {
                      kind =
                        PlaceProjection (item, Field (Some some, FieldId.zero));
                      ty = next_out;
                    }
                  in
                  let values =
                    match next_out with
                    | TAdt { builtin = Some TTuple; generics = { types; _ }; _ }
                      when is_map ->
                        List.mapi
                          (fun i ty ->
                            Move
                              {
                                kind =
                                  PlaceProjection
                                    (value, Field (None, FieldId.of_int i));
                                ty;
                              })
                          types
                    | _ -> [ Move value ]
                  in
                  let loop =
                    [
                      set it_ref (borrow_mut it);
                      call_fn next [ Move it_ref ] item;
                      mk
                        (Switch
                           ( {
                               scrutinee = SwitchDiscriminant item;
                               branches =
                                 [
                                   (case none, BranchId.of_int 0);
                                   (case some, BranchId.of_int 1);
                                 ];
                               fallback = None;
                             },
                             [
                               mk_block (dead [ item ] @ [ mk (Break 0) ]);
                               mk_block [];
                             ] ));
                      set to_ref (borrow_mut all);
                      call_fn insert (Move to_ref :: values) result;
                    ]
                    @ dead [ to_ref; result; item ]
                    @ [ mk (Continue 0) ]
                  in
                  add_callees [ next; insert ];
                  Some
                    ([
                       set it (Use (arg, NoRetag));
                       set to_ (Use (target, NoRetag));
                       mk (Loop (mk_block loop));
                     ]
                    @ dead [ it; to_ ]
                    @ [ set dest (Use (Constant mk_unit_const, NoRetag)) ]))
          | _ -> None
        in

        let collect_adapter (st : statement) (f : fn_ptr) (call : call)
            (dest : place) (unwind : block) : statement list option =
          match call.args with
          | [ (Move { ty; _ } as arg) ] when has_mut_closure ty -> (
              match next_of_method "collect" fresh_region f with
              | None -> None
              | Some next ->
                  let new_, push =
                    let f = unwrap (vec_functions fresh_region dest.ty) in
                    (f "new", f "push")
                  in
                  let item_ty =
                    match dest.ty with
                    | TAdt { generics = { types = elem :: _; _ }; _ } -> elem
                    | _ -> raise Unsupported
                  in
                  let option_ref : type_decl_ref =
                    {
                      id = option_decl.def_id;
                      generics = { empty_generic_args with types = [ item_ty ] };
                      builtin = None;
                    }
                  in
                  let local ty = fresh_local st.span ty in
                  let borrow (p : place) =
                    local (TRef (fresh_region (), p.ty, RMut))
                  in
                  let it = local ty in
                  let it_ref = borrow it in
                  let item = local (TAdt option_ref) in
                  let vec = local dest.ty in
                  let vec_ref = borrow vec in
                  let unit = local mk_unit_ty in
                  let mk kind = { st with kind; comments_before = [] } in
                  let mk_block statements : block =
                    { span = st.span; block_id = BlockId.zero; statements }
                  in
                  let set p rv = mk (Assign (p, rv)) in
                  let borrow_mut p = RvRef (p, BMut, Constant mk_unit_const) in
                  let call_fn f args dest =
                    mk
                      (Call
                         ({ call with func = FnOpRegular f; args }, dest, unwind))
                  in
                  let dead ps =
                    List.map (fun p -> mk (StorageDead (place_id p))) ps
                  in
                  let case v : constant_expr =
                    { kind = CDiscriminant (option_ref, v); ty = item.ty }
                  in
                  let value =
                    {
                      kind =
                        PlaceProjection (item, Field (Some some, FieldId.zero));
                      ty = item_ty;
                    }
                  in
                  let loop =
                    [
                      set it_ref (borrow_mut it);
                      call_fn next [ Move it_ref ] item;
                      mk
                        (Switch
                           ( {
                               scrutinee = SwitchDiscriminant item;
                               branches =
                                 [
                                   (case none, BranchId.of_int 0);
                                   (case some, BranchId.of_int 1);
                                 ];
                               fallback = None;
                             },
                             [
                               mk_block (dead [ item ] @ [ mk (Break 0) ]);
                               mk_block [];
                             ] ));
                      set vec_ref (borrow_mut vec);
                      call_fn push [ Move vec_ref; Move value ] unit;
                    ]
                    @ dead [ vec_ref; item ]
                    @ [ mk (Continue 0) ]
                  in
                  add_callees [ next; new_; push ];
                  Some
                    ([
                       set it (Use (arg, NoRetag));
                       call_fn new_ [] vec;
                       mk (Loop (mk_block loop));
                     ]
                    @ dead [ it ]
                    @ [ set dest (Use (Move vec, NoRetag)) ]))
          | _ -> None
        in

        let rec update_block (used_after : local_id -> bool) (b : block) : block
            =
          let rec go before (ss : statement list) =
            match ss with
            | [] -> List.rev before
            | st :: ss -> (
                let used_after =
                  let uses = lazy (uses_in ss) in
                  fun id -> Lazy.force uses id > 0 || used_after id
                in
                match st.kind with
                | Loop b ->
                    (* The next iteration uses the locals which don't belong to
                       the loop *)
                    let used_after =
                      let uses = lazy (uses_in b.statements) in
                      let declared = ref LocalId.Set.empty in
                      let visitor =
                        object
                          inherit [_] iter_statement

                          method! visit_StorageLive _ id =
                            declared := LocalId.Set.add id !declared
                        end
                      in
                      visitor#visit_block () b;
                      let is_local id = LocalId.Set.mem id !declared in
                      fun id ->
                        used_after id
                        || (Lazy.force uses id > 0 && not (is_local id))
                    in
                    go
                      ({ st with kind = Loop (update_block used_after b) }
                      :: before)
                      ss
                | Switch (data, bs) ->
                    go
                      ({
                         st with
                         kind =
                           Switch (data, List.map (update_block used_after) bs);
                       }
                      :: before)
                      ss
                | Call (({ func = FnOpRegular f; _ } as call), dest, unwind)
                  -> (
                    let saved = (!num_regions, !num_locals, !extra) in
                    try
                      match expose_adapter before st f call dest ss with
                      | Some (before, ss) -> go before ss
                      | None -> (
                          let target =
                            match option_function f with
                            | Some wrap ->
                                Some (`Option wrap, before, call, None, [])
                            | None when is_retain f ->
                                let vec_ty =
                                  match call.args with
                                  | [ Move { ty = TRef (_, ty, RMut); _ }; _ ]
                                    -> ty
                                  | _ -> raise Unsupported
                                in
                                let functions =
                                  unwrap (vec_functions fresh_region vec_ty)
                                in
                                Some (`Retain functions, before, call, None, [])
                            | None when entry_functions f <> None ->
                                let occupied, vacant =
                                  Option.get (entry_functions f)
                                in
                                Some
                                  ( `Entry (occupied, vacant),
                                    before,
                                    call,
                                    None,
                                    [] )
                            | None -> (
                                match
                                  next_of_method "for_each" fresh_region f
                                with
                                | Some next ->
                                    Some (`ForEach next, before, call, None, [])
                                | None -> (
                                    match
                                      List.find_map
                                        (fun (name, search) ->
                                          Option.map
                                            (fun next -> `Search (search, next))
                                            (next_of_method name fresh_region f))
                                        searches
                                    with
                                    | Some target ->
                                        Some (target, before, call, None, [])
                                    | None -> (
                                        match
                                          next_of_method "fold" fresh_region f
                                        with
                                        | Some next ->
                                            Some
                                              ( `Fold next,
                                                before,
                                                call,
                                                None,
                                                [] )
                                        | None ->
                                            find_map_collect before f call dest)
                                    ))
                          in
                          match target with
                          | None -> (
                              match
                                match collect_adapter st f call dest unwind with
                                | Some sts -> Some sts
                                | None ->
                                    extend_from_adapter st f call dest unwind
                              with
                              | Some sts ->
                                  changed := true;
                                  go (List.rev_append sts before) ss
                              | None -> go (st :: before) ss)
                          | Some (target, before, call, removed, between) ->
                              let before =
                                inline_call before st call dest unwind
                                  used_after target
                              in
                              let used =
                                match target with
                                | `ForEach next | `Fold next | `Search (_, next)
                                  -> [ next ]
                                | `Collect (next, (new_, push)) ->
                                    [ next; new_; push ]
                                | `Retain functions ->
                                    List.map functions
                                      [ "take_all"; "take_first"; "push" ]
                                | `Entry ((_, into_mut), (_, insert)) ->
                                    [ into_mut; insert ]
                                | `Option _ -> []
                              in
                              add_callees used;
                              unused := Option.to_list removed @ !unused;
                              go (List.rev before) (between @ ss))
                    with Unsupported ->
                      let r, l, e = saved in
                      num_regions := r;
                      num_locals := l;
                      extra := e;
                      go (st :: before) ss)
                | _ -> go (st :: before) ss)
          in
          { b with statements = go [] b.statements }
        in
        let block = update_block (fun _ -> false) body.body in
        if !changed then
          Some
            {
              body with
              body = block;
              bound_body_regions = !num_regions;
              locals =
                {
                  body.locals with
                  locals =
                    List.map
                      (fun (l : local) ->
                        (* The types of the closures must not appear anymore *)
                        if List.mem l.index !unused then
                          { l with local_ty = mk_unit_ty }
                        else l)
                      (body.locals.locals @ List.rev !extra);
                };
            }
        else None
      in

      (* The body of a closure can itself contain such calls: repeat until we reach a fixed point. This terminates because
         a closure can only be defined inside the closures which contain it. *)
      let rec update_decls fun_decls =
        let changed = ref false in
        let fun_decls' =
          FunDecls.map
            (fun (f : fun_decl) ->
              match f.body with
              | StructuredBody body -> (
                  match update_body fun_decls f.def_id body with
                  | None -> f
                  | Some body ->
                      changed := true;
                      { f with body = StructuredBody body })
              | _ -> f)
            fun_decls
        in
        if !changed then update_decls fun_decls' else fun_decls
      in
      let fun_decls = update_decls crate.fun_decls in
      (* We may have unfolded again some of the calls we introduced *)
      let callees =
        FunDeclId.TreeMap.mapi
          (fun caller ids ->
            let called = ref FunDeclId.TreeSet.empty in
            let visitor =
              object
                inherit [_] iter_statement

                method! visit_fun_decl_id _ id =
                  called := FunDeclId.TreeSet.add id !called
              end
            in
            (match FunDecls.find_opt caller fun_decls with
            | Some { body = StructuredBody body; _ } ->
                visitor#visit_block () body.body
            | _ -> ());
            FunDeclId.TreeSet.inter ids !called)
          !callees
      in
      if TypeDeclId.TreeSet.is_empty !inlined then crate
      else
        let used =
          FunDeclId.TreeMap.fold
            (fun _ -> FunDeclId.TreeSet.union)
            callees FunDeclId.TreeSet.empty
        in
        { crate with fun_decls }
        |> add_declared_methods used !declared
        |> remove_unused_closures !inlined
        |> (match iterator_decl with
           | Some trait when !unfolded_try ->
               remove_unused_method trait "try_for_each"
           | _ -> fun crate -> crate)
        |> reorder_new_callees
             (FunDeclId.TreeMap.map
                (fun ids ->
                  List.map (fun id -> IdFun id) (FunDeclId.TreeSet.elements ids))
                callees)
  | _ -> crate

(** Select another model of [Option::as_deref_mut] for an option which holds a
    mutable borrow:

    {[
      // [T] is instantiated with [&'a mut U]
      fn as_deref_mut<'b, T: DerefMut>(x: &'b mut Option<T>) -> Option<&'b mut T::Target>

        ~~>

      fn as_deref_mut_borrowed<'b, 'a, U>(x: &'b mut Option<&'a mut U>) -> Option<&'b mut U>
    ]}

    The implementation of [DerefMut] for [&'a mut U] returns the borrow itself,
    so the function reborrows what is in the option. The model has to return a
    backward function for ['a] too, and it doesn't need the dictionary for
    [DerefMut], which doesn't type-check because the trait doesn't know ['a]. *)
let select_borrowed_as_deref_mut (crate : crate) : crate =
  let pattern =
    NameMatcher.parse_pattern
      "core::option::{core::option::Option<@T>}::as_deref_mut"
  in
  let original =
    FunDecls.values crate.fun_decls
    |> List.find_opt (fun (d : fun_decl) ->
           ExtractName.match_name crate pattern d.item_meta.name)
  in
  match original with
  | Some
      ({
         signature =
           { inputs = [ TRef (_, TAdt { id = option_id; _ }, RMut) ]; _ };
         generics = { types = param :: _; _ };
         _;
       } as original) ->
      let id =
        FunDeclId.of_int
          (List.fold_left
             (fun n (id, _) -> max n (FunDeclId.to_int id + 1))
             0
             (FunDeclId.Map.bindings crate.fun_decls))
      in
      let callers = ref FunDeclId.TreeMap.empty in
      let update (caller : fun_decl) : fun_decl =
        let changed = ref false in
        let visitor =
          object
            inherit [_] map_statement as super

            method! visit_fn_ptr env f =
              match (f.kind, f.generics.types) with
              | Fun id', TRef (_, ty, RMut) :: _ when id' = original.def_id ->
                  changed := true;
                  {
                    kind = Fun id;
                    generics =
                      {
                        empty_generic_args with
                        regions = [ RErased; RErased ];
                        types = [ ty ];
                      };
                  }
              | _ -> super#visit_fn_ptr env f
          end
        in
        match caller.body with
        | StructuredBody body ->
            let block = visitor#visit_block () body.body in
            if !changed then (
              callers :=
                FunDeclId.TreeMap.add caller.def_id [ IdFun id ] !callers;
              { caller with body = StructuredBody { body with body = block } })
            else caller
        | _ -> caller
      in
      let fun_decls = FunDecls.map update crate.fun_decls in
      if FunDeclId.TreeMap.is_empty !callers then crate
      else
        let region i : region_param =
          {
            index = RegionId.of_int i;
            name = None;
            variance = VaUnknown;
            mutability = LtUnknown;
            late_bound = true;
          }
        in
        let outer, inner = (region 0, region 1) in
        let var (r : region_param) = RVar (Free r.index) in
        let elem = TVar (Free param.index) in
        let option ty : ty =
          TAdt
            {
              id = option_id;
              generics = { empty_generic_args with types = [ ty ] };
              builtin = None;
            }
        in
        let name =
          match List.rev original.item_meta.name with
          | PeIdent (_, d) :: name ->
              List.rev (PeIdent ("as_deref_mut_borrowed", d) :: name)
          | _ -> original.item_meta.name
        in
        let decl : fun_decl =
          {
            original with
            def_id = id;
            item_meta =
              {
                original.item_meta with
                name;
                lang_item = None;
                diagnostic_item = None;
              };
            generics =
              {
                empty_generic_params with
                regions = [ outer; inner ];
                types = [ param ];
                outlives =
                  [
                    {
                      binder_regions = [];
                      outlives = [];
                      binder_value = (var inner, var outer);
                    };
                  ];
              };
            signature =
              {
                original.signature with
                inputs =
                  [
                    TRef (var outer, option (TRef (var inner, elem, RMut)), RMut);
                  ];
                output = option (TRef (var outer, elem, RMut));
              };
            body = OpaqueBody;
          }
        in
        {
          crate with
          fun_decls =
            FunDeclId.Map.of_list
              ((id, Ok decl) :: FunDeclId.Map.bindings fun_decls);
        }
        |> reorder_new_callees !callers
  | _ -> crate

(** Does a type contain a mutable borrow, without looking into the definitions
    of structures? *)
let mentions_mut_borrow (ty : ty) : bool =
  let exception Found in
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_TRef env r ty kind =
        if kind = RMut then raise Found;
        super#visit_TRef env r ty kind
    end
  in
  try
    visitor#visit_ty () ty;
    false
  with Found -> true

(** The same, looking also into the fields of structures and enumerations:
    [Rows<'a>] holds a mutable borrow if its declaration has one. *)
let holds_mut_borrow (crate : crate) (ty : ty) : bool =
  let exception Found in
  let visited = ref TypeDeclId.TreeSet.empty in
  let visitor =
    object (self)
      inherit [_] iter_ty as super

      method! visit_TRef env r ty kind =
        if kind = RMut then raise Found;
        super#visit_TRef env r ty kind

      method! visit_TAdt env r =
        super#visit_TAdt env r;
        if not (TypeDeclId.TreeSet.mem r.id !visited) then (
          visited := TypeDeclId.TreeSet.add r.id !visited;
          match TypeDecls.find_opt r.id crate.type_decls with
          | Some { kind = Struct fields; _ } ->
              List.iter (fun (f : field) -> self#visit_ty env f.field_ty) fields
          | Some { kind = Enum variants; _ } ->
              List.iter
                (fun (v : variant) ->
                  List.iter
                    (fun (f : field) -> self#visit_ty env f.field_ty)
                    v.fields)
                variants
          | _ -> ())
    end
  in
  try
    visitor#visit_ty () ty;
    false
  with Found -> true

(** What a callback leaves behind the mutable borrows that it receives must go
    back to its caller. Can the Lean structure for its trait express this?

    [FnOnce] can if the only argument is a mutable borrow, or if the arguments
    are two of them and there is a result (see {!ExtractTypes.updating_fn_once}
    and {!ExtractTypes.updating_fn_pair}). [FnMut] only can in the second case.

    [args]: the arguments of the trait, after the type of the callback. *)
let callback_gives_updates (crate : crate) (trait : trait_decl_id)
    (args : ty list) : bool =
  let is_simple = function
    | TRef (_, ty, RMut) -> not (holds_mut_borrow crate ty)
    | _ -> false
  in
  let has_result =
    match args with
    | [ _; output ] -> output <> mk_unit_ty
    | _ -> true
  in
  match (TraitDecls.find_opt trait crate.trait_decls, args) with
  | Some d, TAdt { builtin = Some TTuple; generics = { types; _ }; _ } :: _ -> (
      match (d.item_meta.lang_item, types) with
      | Some RustcLangItemFnOnce, [ TRef (_, _, RMut) ] -> true
      | Some (RustcLangItemFnOnce | RustcLangItemFnMut), [ ty0; ty1 ] ->
          is_simple ty0 && is_simple ty1 && has_result
      | _ -> false)
  | _ -> false

(** Is [trait] one of [FnOnce], [FnMut] and [Fn], for a callback that can write
    to its arguments, without giving back what it wrote? *)
let is_lossy_callback (crate : crate) (trait : trait_decl_id) (args : ty list) :
    bool =
  (match TraitDecls.find_opt trait crate.trait_decls with
  | Some d -> (
      match d.item_meta.lang_item with
      | Some (RustcLangItemFnOnce | RustcLangItemFnMut | RustcLangItemFn) ->
          true
      | _ -> false)
  | None -> false)
  && List.exists (holds_mut_borrow crate) args
  && not (callback_gives_updates crate trait args)

(** Leave out the implementations of [FnOnce], [FnMut] and [Fn] that nothing
    uses, if their Lean structures can't give back what the callback writes to
    its arguments (see {!callback_gives_updates}): Lean rejects them.

    Charon generates them for each closure and for each function which is used
    as a value. We only remove them from the list of the declarations that we
    translate, because their methods are named after them. *)
let skip_unused_callback_impls (crate : crate) : crate =
  let is_callback (ty : ty) =
    match ty with
    | TFnDef _ -> true
    | TAdt r -> (
        match TypeDecls.find_opt r.id crate.type_decls with
        | Some { src = ClosureType _; _ } -> true
        | _ -> false)
    | _ -> false
  in
  let candidates =
    TraitImpls.values crate.trait_impls
    |> List.filter (fun (d : trait_impl) ->
           match d.impl_trait.generics.types with
           | self :: args ->
               is_callback self && is_lossy_callback crate d.impl_trait.id args
           | [] -> false)
  in
  (* The implementations that an item uses. The source of a method and the one
     of the type of a closure mention implementations without using them. *)
  let uses = ref [] in
  let visitor =
    object
      inherit [_] iter_crate
      method! visit_fun_source _ _ = ()
      method! visit_ClosureType _ _ = ()
      method! visit_trait_impl_id _ id = uses := id :: !uses
    end
  in
  let used_by visit =
    uses := [];
    visit ();
    TraitImplId.TreeSet.of_list !uses
  in
  let by_others =
    used_by (fun () ->
        FunDecls.iter (fun _ d -> visitor#visit_fun_decl () d) crate.fun_decls;
        TypeDecls.iter
          (fun _ d -> visitor#visit_type_decl () d)
          crate.type_decls;
        TraitDecls.iter
          (fun _ d -> visitor#visit_trait_decl () d)
          crate.trait_decls;
        GlobalDecls.iter
          (fun _ d -> visitor#visit_global_decl () d)
          crate.global_decls)
  in
  let by_impls =
    TraitImpls.values crate.trait_impls
    |> List.map (fun (d : trait_impl) ->
           ( d.def_id,
             TraitImplId.TreeSet.remove d.def_id
               (used_by (fun () -> visitor#visit_trait_impl () d)) ))
  in
  (* An implementation of [Fn] uses the one of [FnMut]: repeat until we don't
     make any progress *)
  let rec skip (skipped : TraitImplId.TreeSet.t) =
    let is_unused (d : trait_impl) =
      (not (TraitImplId.TreeSet.mem d.def_id skipped))
      && (not (TraitImplId.TreeSet.mem d.def_id by_others))
      && not
           (List.exists
              (fun (id, used) ->
                (not (TraitImplId.TreeSet.mem id skipped))
                && TraitImplId.TreeSet.mem d.def_id used)
              by_impls)
    in
    match List.find_opt is_unused candidates with
    | Some d -> skip (TraitImplId.TreeSet.add d.def_id skipped)
    | None -> skipped
  in
  let skipped = skip TraitImplId.TreeSet.empty in
  if TraitImplId.TreeSet.is_empty skipped then crate
  else
    let impls = crate.trait_impls in
    let crate =
      remove_items crate (function
        | IdTraitImpl id -> TraitImplId.TreeSet.mem id skipped
        | _ -> false)
    in
    { crate with trait_impls = impls }

(** Inline some calls which receive a closure that captures mutable borrows:

    {[
      fn once(f: impl FnOnce(u32)) { f(3) }

      fn last() -> u32 {
        let mut n = 0;
        once(|x| n = x);
        n
      }

        ~~>

      fn last() -> u32 {
        let mut n = 0;
        let f = |x| n = x;
        f(3);
        n
      }
    ]}

    [once] consumes the closure. Its translation doesn't return the final state
    of an arbitrary type [F], but [last] needs what the closure wrote. Once the
    call is inlined, the closure is a variable of [last]: we know how to
    translate its calls, or inline them too (see {!inline_closure_calls}).

    A parameter which gets the closure, or a mutable borrow of it, becomes
    another name of the variable: nothing else can use it during the call.

    We prefer to keep the calls, because the function can then have its own
    theorem. A function which takes [&mut impl FnMut] gives the state of the
    closure back, and {!NestedClosures.borrow_closure_params} turns a parameter
    [impl FnMut] into such a borrow if the function only calls it. So we only
    inline a call if:
    - the function does something else with the closure
    - the function takes [impl FnMut] and receives [&mut f]
    - the function takes [&mut dyn FnMut]: we replace the dynamic type by the
      type of the closure
    - the closure belongs to a generic function and captured one of its
      parameters, which is itself a closure
    - the function passes mutable borrows to the closure, whatever the closure
      captured, and the translated trait does not return what it leaves in them
      (see {!callback_gives_updates}). We also do this for a function that is
      given as a value, like [each(xs, clear)].
    - it is in a loop which would have to carry the closure

    We do not inline functions without a body, nor recursive functions. *)
let inline_closure_users (crate : crate) : crate =
  let exception Unsupported in
  let exception Found in
  let require b = if not b then raise Unsupported in
  let recursive =
    List.fold_left
      (fun ids (g : declaration_group) ->
        match g with
        | FunGroup (RecGroup l) ->
            List.fold_left (fun ids id -> FunDeclId.TreeSet.add id ids) ids l
        | MixedGroup g ->
            let l =
              match g with
              | NonRecGroup id -> [ id ]
              | RecGroup l -> l
            in
            List.fold_left
              (fun ids (id : item_id) ->
                match id with
                | IdFun id -> FunDeclId.TreeSet.add id ids
                | _ -> ids)
              ids l
        | _ -> ids)
      FunDeclId.TreeSet.empty
      (Option.value crate.declarations ~default:[])
  in
  (* The types of the values that a closure captured *)
  let captured_tys (ty : ty) : ty list option =
    match ty with
    | TAdt ({ builtin = None; _ } as r) -> (
        match TypeDecls.find_opt r.id crate.type_decls with
        | Some ({ src = ClosureType _; kind = Struct fields; _ } as d) ->
            let subst =
              Charon.Substitute.make_subst_from_generics d.generics r.generics
                Self
            in
            Some
              (List.map
                 (fun (f : field) ->
                   Charon.Substitute.ty_substitute subst f.field_ty)
                 fields)
        | _ -> None)
    | _ -> None
  in
  (* Is it the type of a closure which captured a mutable borrow? *)
  let is_mut_closure (ty : ty) : bool =
    match captured_tys ty with
    | Some tys -> List.exists mentions_mut_borrow tys
    | None -> false
  in
  let is_ty_var = function
    | TVar _ -> true
    | _ -> false
  in
  let is_closure (ty : ty) : bool = captured_tys ty <> None in
  let is_callback (ty : ty) : bool =
    match ty with
    | TFnDef _ -> true
    | _ -> is_closure ty
  in
  (* Did a closure of a generic function capture a closure that the function
     received? {!NestedClosures.copy_captured_closures} can't handle it, because
     it only knows a type variable. *)
  let captured_param (ty : ty) : bool =
    match (ty, captured_tys ty) with
    | TAdt r, Some tys -> (
        match TypeDecls.find_opt r.id crate.type_decls with
        | Some { kind = Struct fields; _ } ->
            List.exists2
              (fun (f : field) ty ->
                match (f.field_ty, ty) with
                | TRef (_, TVar _, RMut), TRef (_, ty, RMut) ->
                    is_mut_closure ty
                | _ -> false)
              fields tys
        | _ -> false)
    | _ -> false
  in
  let is_dyn = function
    | TDynTrait _ -> true
    | _ -> false
  in
  (* The type of the parameters [&mut dyn FnMut] *)
  let as_dyn_param = function
    | TRef (_, (TDynTrait _ as ty), RMut) -> Some (ty_erase_regions ty)
    | _ -> None
  in
  (* Does a function pass mutable borrows to a closure? *)
  let has_mut_callback (d : fun_decl) =
    List.exists (fun ty -> as_dyn_param ty <> None) d.signature.inputs
    || List.exists
         (fun (c : trait_param) ->
           match c.trait.binder_value.generics.types with
           | TVar _ :: args -> List.exists mentions_mut_borrow args
           | _ -> false)
         d.generics.trait_clauses
  in
  (* The same if the trait can't return what the closure leaves in its
     arguments *)
  let has_lossy_callback (d : fun_decl) =
    List.exists
      (fun (c : trait_param) ->
        let c = c.trait.binder_value in
        match c.generics.types with
        | TVar _ :: args -> is_lossy_callback crate c.id args
        | _ -> false)
      d.generics.trait_clauses
  in
  (* Does nothing happen when we drop the closure? *)
  let drops_nothing (ty : ty) : bool =
    match captured_tys ty with
    | Some tys ->
        List.for_all
          (function
            | TRef _ | TScalar _ -> true
            | _ -> false)
          tys
    | None -> false
  in
  (* The implementation of [FnMut] for the type of a closure *)
  let fn_mut_impl (ty : ty) : trait_impl_ref option =
    match ty with
    | TAdt r -> (
        match TypeDecls.find_opt r.id crate.type_decls with
        | Some ({ src = ClosureType { fn_mut_impl = Some impl; _ }; _ } as d) ->
            (* We erase the lifetimes of the arguments *)
            let erase =
              object
                inherit [_] map_ty

                method! visit_RVar _ r =
                  match r with
                  | Bound (0, _) -> RErased
                  | _ -> RVar r
              end
            in
            let impl =
              {
                impl.binder_value with
                generics =
                  erase#visit_generic_args () impl.binder_value.generics;
              }
            in
            let subst =
              Charon.Substitute.make_subst_from_generics d.generics r.generics
                Self
            in
            Some
              {
                impl with
                generics =
                  Charon.Substitute.generic_args_substitute subst impl.generics;
              }
        | _ -> None)
    | _ -> None
  in
  (* Call the methods of the closures directly *)
  let resolve_calls (caller : fun_decl_id) (b : block) : block =
    let resolve (f : fn_ptr) : fn_ptr =
      match f.kind with
      | TraitMethod
          ({ kind = TraitImpl r; trait_decl_ref = { generics; _ }; _ }, id)
        when match generics.types with
             | ty :: args ->
                 is_mut_closure ty
                 || (is_callback ty && List.exists (holds_mut_borrow crate) args)
             | [] -> false -> (
          match TraitImpls.find_opt r.id crate.trait_impls with
          | None -> f
          | Some impl -> (
              match
                Charon.Substitute.lookup_and_subst_trait_impl_method impl id
                  r.generics f.generics
              with
              | Some m -> { kind = Fun m.id; generics = m.generics }
              | None -> f))
      (* We replaced a type [dyn FnMut] by a type parameter of the caller *)
      | TraitMethod
          ( ({
               kind = Dyn;
               trait_decl_ref =
                 { generics = { types = TVar (Free v) :: _; _ }; _ };
             } as tr),
            id ) -> (
          let clause =
            Option.bind (FunDecls.find_opt caller crate.fun_decls)
              (fun (d : fun_decl) ->
                List.find_opt
                  (fun (c : trait_param) ->
                    c.trait.binder_value.id = tr.trait_decl_ref.id
                    &&
                    match c.trait.binder_value.generics.types with
                    | TVar (Free v') :: _ -> v = v'
                    | _ -> false)
                  d.generics.trait_clauses)
          in
          match clause with
          | None -> raise Unsupported
          | Some c ->
              {
                f with
                kind =
                  TraitMethod
                    ( {
                        tr with
                        kind =
                          Clause
                            ( Free c.clause_id,
                              {
                                regions =
                                  List.map
                                    (fun _ -> RErased)
                                    c.trait.binder_regions;
                              } );
                      },
                      id );
              })
      (* We replaced a type [dyn FnMut] by the type of a closure *)
      | TraitMethod
          ( {
              kind = Dyn;
              trait_decl_ref = { generics = { types = ty :: _; _ }; _ };
              _;
            },
            id )
        when is_closure ty -> (
          match fn_mut_impl ty with
          | None -> raise Unsupported
          | Some r -> (
              match TraitImpls.find_opt r.id crate.trait_impls with
              | None -> raise Unsupported
              | Some impl -> (
                  match
                    Charon.Substitute.lookup_and_subst_trait_impl_method impl id
                      r.generics f.generics
                  with
                  | Some m -> { kind = Fun m.id; generics = m.generics }
                  | None -> raise Unsupported)))
      | _ -> f
    in
    let visitor =
      object
        inherit [_] map_statement as super
        method! visit_fn_ptr env f = resolve (super#visit_fn_ptr env f)
      end
    in
    visitor#visit_block () b
  in
  (* The functions we inlined *)
  let inlined = ref FunDeclId.TreeSet.empty in
  let update_body (caller : fun_decl_id) (body : expr_body) : expr_body option =
    let num_regions = ref body.bound_body_regions in
    let extra = ref [] in
    let unused = ref [] in
    let num_locals = ref (List.length body.locals.locals) in
    let fresh_local span ?(name = None) local_ty : place =
      let index = LocalId.of_int !num_locals in
      incr num_locals;
      extra :=
        {
          index;
          local_ty;
          name;
          span;
          is_mutable = true;
          borrowck_constraints = [];
          drop_flag_for = None;
        }
        :: !extra;
      { kind = PlaceLocal index; ty = local_ty }
    in
    let place_id (p : place) =
      match p.kind with
      | PlaceLocal id -> id
      | _ -> raise Unsupported
    in
    let uses =
      let m = ref LocalId.Map.empty in
      let visitor =
        object
          inherit [_] iter_statement
          method! visit_StorageLive _ _ = ()
          method! visit_StorageDead _ _ = ()
          method! visit_Borrowck _ _ = ()

          method! visit_local_id _ id =
            m :=
              LocalId.Map.update id
                (fun n -> Some (Option.value n ~default:0 + 1))
                !m
        end
      in
      visitor#visit_block () body.body;
      fun id -> Option.value (LocalId.Map.find_opt id !m) ~default:0
    in

    let is_created (before : statement list) (c : local_id) =
      List.exists
        (fun (st : statement) ->
          match st.kind with
          | Assign ({ kind = PlaceLocal id; _ }, _) -> id = c
          | _ -> false)
        before
    in

    (* [before]: the statements before the call, in reverse order.

       Return the same without the borrows we don't need, and what replaces the
       call. *)
    let inline_call (in_loop : bool) (before : statement list) (st : statement)
        (f : fn_ptr) (id : fun_decl_id) (args : operand list) (dest : place) :
        statement list * statement list =
      let callee =
        match FunDecls.find_opt id crate.fun_decls with
        | Some d -> d
        | None -> raise Unsupported
      in
      let callee_body =
        match callee.body with
        | StructuredBody body -> { body with body = remove_cleanups body.body }
        | _ -> raise Unsupported
      in
      require (id <> caller && not (FunDeclId.TreeSet.mem id recursive));
      (* The methods of the closures are for {!inline_closure_calls} *)
      (match callee.src with
      | TraitImplFun (_, { generics = { types = TAdt r :: _; _ }; _ }, _, _) ->
          require
            (match TypeDecls.find_opt r.id crate.type_decls with
            | Some { src = ClosureType _; _ } -> false
            | _ -> true)
      | _ -> ());
      require (callee_body.locals.arg_count = List.length args);
      require (block_size callee_body.body + block_size body.body <= 5000);
      (* The place that a local borrows, and the borrows on the way there *)
      let rec borrowed r =
        let q =
          List.find_map
            (fun (st : statement) ->
              match st.kind with
              | Assign
                  ( { kind = PlaceLocal r'; _ },
                    RvRef (q, (BMut | BTwoPhaseMut), _) )
                when r = r' -> Some q
              | _ -> None)
            before
        in
        let cast =
          List.find_map
            (fun (st : statement) ->
              match st.kind with
              | Assign
                  ( { kind = PlaceLocal r'; _ },
                    ( UnaryOp
                        ( Cast (CastUnsize _),
                          Move { kind = PlaceLocal r0; ty = TRef (_, ty, RMut) }
                        )
                    | Use
                        ( Move { kind = PlaceLocal r0; ty = TRef (_, ty, RMut) },
                          _ ) ) )
                when r = r' && (is_closure ty || is_ty_var ty) && uses r0 = 2 ->
                  Some r0
              | _ -> None)
            before
        in
        match q with
        | None when cast <> None ->
            Option.map
              (fun (p, rs) -> (p, r :: rs))
              (borrowed (Option.get cast))
        | Some ({ kind = PlaceLocal _; _ } as p) -> Some (p, [ r ])
        | Some
            { kind = PlaceProjection ({ kind = PlaceLocal r'; _ }, Deref); _ }
          when uses r' = 2 ->
            Option.map (fun (p, rs) -> (p, r :: rs)) (borrowed r')
        | _ -> None
      in
      (* The type parameters which are instantiated with a mutable borrow of a
         closure, if a parameter of this type gets one:
         {[
           fn each(xs: &[u32], mut f: impl FnMut(u32)) { ... }
           each(xs, &mut put);
         ]}
         The implementation of [FnMut] for [&mut F] calls the closure. We use
         the type of the closure instead, so that [f] becomes another name of
         [put]. *)
      let by_borrow =
        List.filteri
          (fun i _ -> i < List.length args)
          (List.tl callee_body.locals.locals)
        |> List.map2
             (fun op (l : local) ->
               match (l.local_ty, op) with
               | ( TVar (Free v),
                   Move { kind = PlaceLocal r; ty = TRef (_, ty, RMut) } )
                 when (is_mut_closure ty || is_ty_var ty) && uses r = 2 ->
                   Option.map
                     (fun (p, rs) -> (l.index, v, ty, p, rs))
                     (borrowed r)
               | _ -> None)
             args
        |> List.filter_map (fun x -> x)
      in
      (* The parameters [&mut dyn FnMut] which get a closure: we use the type of
         the closure instead of the dynamic type *)
      let by_dyn =
        List.filteri
          (fun i _ -> i < List.length args)
          (List.tl callee_body.locals.locals)
        |> List.map2
             (fun op (l : local) ->
               match (as_dyn_param l.local_ty, op) with
               | Some dyn, Move { kind = PlaceLocal r; _ } when uses r = 2 -> (
                   match borrowed r with
                   | Some (p, rs) when is_closure p.ty || is_ty_var p.ty ->
                       Some (l.index, dyn, p, rs)
                   | _ -> None)
               | _ -> None)
             args
        |> List.filter_map (fun x -> x)
      in
      (* We can't tell them apart *)
      require
        (List.length by_dyn <= 1
        || List.length
             (List.sort_uniq compare (List.map (fun (_, d, _, _) -> d) by_dyn))
           = List.length by_dyn);
      let generics =
        let closure_of (p : type_param) =
          List.find_map
            (fun (_, v, ty, _, _) -> if v = p.index then Some ty else None)
            by_borrow
        in
        let types =
          List.map2
            (fun p ty -> Option.value (closure_of p) ~default:ty)
            callee.generics.types f.generics.types
        in
        let trait_refs =
          List.map2
            (fun (c : trait_param) (tr : poly_trait_ref) ->
              let self =
                match c.trait.binder_value.generics.types with
                | TVar (Free v) :: _ ->
                    List.exists (fun (_, v', _, _, _) -> v = v') by_borrow
                | _ -> false
              in
              match tr.binder_value.kind with
              | TraitImpl r when self -> (
                  (* The implementation for [&mut F] *)
                  match
                    ( TraitImpls.find_opt r.id crate.trait_impls,
                      List.filter
                        (fun (tr' : poly_trait_ref) ->
                          tr'.binder_value.trait_decl_ref.id
                          = tr.binder_value.trait_decl_ref.id)
                        r.generics.trait_refs )
                  with
                  | Some impl, [ tr' ]
                    when (not impl.item_meta.is_local)
                         &&
                         match impl.impl_trait.generics.types with
                         | TRef (_, TVar _, RMut) :: _ -> true
                         | _ -> false -> tr'
                  | _ -> raise Unsupported)
              | BuiltinOrAuto _ -> tr
              | _ when self -> raise Unsupported
              | _ -> tr)
            callee.generics.trait_clauses f.generics.trait_refs
        in
        let only_called = NestedClosures.closure_params crate callee in
        let params =
          List.filteri
            (fun i _ -> i < List.length args)
            (List.tl callee_body.locals.locals)
        in
        require
          (by_borrow <> [] || by_dyn <> []
          || List.exists2
               (fun op (l : local) ->
                 match op with
                 | Move { ty = TRef (_, ty, RMut); kind = PlaceLocal r } ->
                     (is_closure ty && has_lossy_callback callee)
                     || is_mut_closure ty
                        && (has_mut_callback callee
                           || in_loop
                              &&
                              match borrowed r with
                              | Some ({ kind = PlaceLocal c; _ }, _) ->
                                  not (is_created before c)
                              | _ -> false)
                 | Constant { ty = TFnDef _; _ } -> has_lossy_callback callee
                 | Copy ({ ty; _ }, _) ->
                     is_callback ty && has_lossy_callback callee
                 | Move { ty; _ } ->
                     (is_callback ty && has_lossy_callback callee)
                     || is_mut_closure ty
                        && (has_mut_callback callee || captured_param ty
                           || not (List.mem_assoc l.index only_called))
                 | Constant _ | Read _ -> false)
               args params);
        if by_borrow = [] then f.generics
        else { f.generics with types; trait_refs }
      in
      let callee_body =
        instantiate_fun_body num_regions callee generics callee_body
      in
      let callee_body =
        if by_dyn = [] then callee_body
        else
          let closure_of (ty : ty) =
            if is_dyn ty then
              let ty = ty_erase_regions ty in
              List.find_map
                (fun (_, dyn, (p : place), _) ->
                  if dyn = ty then Some p.ty else None)
                by_dyn
            else None
          in
          let visitor =
            object (self)
              inherit [_] map_statement as super

              method! visit_ty env ty =
                match closure_of ty with
                | Some ty -> ty
                | None -> super#visit_ty env ty

              method! visit_rvalue env rv =
                match rv with
                (* The closure has no metadata *)
                | RvRef (p, kind, _) when closure_of p.ty <> None ->
                    RvRef (self#visit_place env p, kind, Constant mk_unit_const)
                (* We already replaced the type *)
                | UnaryOp
                    ( Cast (CastUnsize (TRef (_, dst, RMut), _, _)),
                      (Move { ty = TRef (_, src, RMut); _ } as op) )
                  when closure_of src <> None && closure_of dst <> None ->
                    Use (self#visit_operand env op, NoRetag)
                | _ -> super#visit_rvalue env rv
            end
          in
          {
            callee_body with
            body = visitor#visit_block () callee_body.body;
            locals =
              {
                callee_body.locals with
                locals =
                  List.map
                    (fun (l : local) ->
                      { l with local_ty = visitor#visit_ty () l.local_ty })
                    callee_body.locals.locals;
              };
          }
      in
      let ret, params, others =
        match callee_body.locals.locals with
        | ret :: locals ->
            let n = callee_body.locals.arg_count in
            ( ret,
              List.filteri (fun i _ -> i < n) locals,
              List.filteri (fun i _ -> i >= n) locals )
        | _ -> raise Unsupported
      in
      let mk kind = { st with kind; comments_before = [] } in
      let removed = ref [] in
      let new_local (l : local) = fresh_local st.span ~name:l.name l.local_ty in
      let ret' = new_local ret in
      let params =
        List.map2
          (fun (l : local) (op : operand) ->
            let binding =
              match op with
              | _
                when List.exists
                       (fun (id, _, _, _, _) -> id = l.index)
                       by_borrow ->
                  let p, rs =
                    List.find_map
                      (fun (id, _, _, p, rs) ->
                        if id = l.index then Some (p, rs) else None)
                      by_borrow
                    |> Option.get
                  in
                  removed := rs @ !removed;
                  `Alias p
              | _ when List.exists (fun (id, _, _, _) -> id = l.index) by_dyn ->
                  let p, rs =
                    List.find_map
                      (fun (id, _, p, rs) ->
                        if id = l.index then Some (p, rs) else None)
                      by_dyn
                    |> Option.get
                  in
                  removed := rs @ !removed;
                  `Borrow p
              | Move ({ kind = PlaceLocal c; _ } as p)
                when is_closure p.ty && uses c = 2 -> `Alias p
              | Move { kind = PlaceLocal r; ty = TRef (_, ty, RMut) }
                when is_closure ty && uses r = 2 -> (
                  match borrowed r with
                  | Some (p, rs) ->
                      removed := rs @ !removed;
                      `Borrow p
                  | None -> `Local (op, new_local l))
              | _ -> `Local (op, new_local l)
            in
            (l.index, binding))
          params args
      in
      let others =
        List.map (fun (l : local) -> (l.index, new_local l)) others
      in
      let renamed id : place =
        if id = ret.index then ret'
        else
          match (List.assoc_opt id params, List.assoc_opt id others) with
          | Some (`Alias p | `Local (_, p)), _ | None, Some p -> p
          | _ -> raise Unsupported
      in
      let visitor =
        object
          inherit [_] map_statement as super

          method! visit_place env p =
            match p.kind with
            | PlaceProjection ({ kind = PlaceLocal id; _ }, Deref) -> (
                match List.assoc_opt id params with
                | Some (`Borrow p) -> p
                | _ -> super#visit_place env p)
            | _ -> super#visit_place env p

          method! visit_local_id _ id = place_id (renamed id)
        end
      in
      (* The storage of the closure doesn't belong to the callee *)
      let is_param_storage id =
        match List.assoc_opt id params with
        | Some (`Alias _ | `Borrow _) -> true
        | _ -> false
      in
      let result = mk (Assign (dest, Use (Move ret', NoRetag))) in
      (* A [return] inside a loop leaves several blocks at once. The interpreter
         joins this path with the others, on which the result has no value yet:
         give it one. Nobody reads it, as every [return] comes after an
         assignment to the result. *)
      let rec placeholder (parents : type_decl_id list) (ty : ty) :
          statement list * operand =
        let const kind = ([], Constant ({ kind; ty } : constant_expr)) in
        let aggregate variant (r : type_decl_ref) tys =
          let sts, ops =
            List.split (List.map (placeholder (r.id :: parents)) tys)
          in
          let p = fresh_local st.span ty in
          ( List.concat sts
            @ [
                mk
                  (Assign (p, Aggregate (AggregatedAdt (r, variant, None), ops)));
              ],
            Move p )
        in
        match ty with
        | TScalar TBool -> const (CBool false)
        | TScalar (TInteger (Unsigned ty)) ->
            const (CInteger (UnsignedInteger (ty, Z.zero)))
        | TScalar (TInteger (Signed ty)) ->
            const (CInteger (SignedInteger (ty, Z.zero)))
        | TAdt ({ builtin = Some TTuple; _ } as r) ->
            aggregate None r r.generics.types
        | TAdt ({ builtin = None; _ } as r) when not (List.mem r.id parents)
          -> (
            let decl =
              match TypeDecls.find_opt r.id crate.type_decls with
              | Some d -> d
              | None -> raise Unsupported
            in
            let subst =
              Charon.Substitute.make_subst_from_generics decl.generics
                r.generics Self
            in
            let tys fields =
              List.map
                (fun (f : field) ->
                  Charon.Substitute.ty_substitute subst f.field_ty)
                fields
            in
            match decl.kind with
            | Struct fields -> aggregate None r (tys fields)
            | Enum variants ->
                let rec find i = function
                  | [] -> raise Unsupported
                  | (v : variant) :: variants -> (
                      try aggregate (Some (VariantId.of_int i)) r (tys v.fields)
                      with Unsupported -> find (i + 1) variants)
                in
                find 0 variants
            | _ -> raise Unsupported)
        | _ -> raise Unsupported
      in
      let returns_in_loop =
        let visitor =
          object
            inherit [_] iter_statement as super
            method! visit_Loop _ b = super#visit_Loop true b
            method! visit_Return in_loop = if in_loop then raise Found
          end
        in
        try
          visitor#visit_block false callee_body.body;
          false
        with Found -> true
      in
      let init =
        if not returns_in_loop then []
        else
          try
            let sts, op = placeholder [] ret'.ty in
            sts @ [ mk (Assign (ret', Use (op, NoRetag))) ]
          with Unsupported -> []
      in
      (* If the only [return] is at the end we don't need a label *)
      let count_returns (b : block) =
        let n = ref 0 in
        let visitor =
          object
            inherit [_] iter_statement
            method! visit_Return _ = incr n
          end
        in
        visitor#visit_block () b;
        !n
      in
      let is_straight =
        count_returns callee_body.body = 1
        &&
        match List.rev callee_body.body.statements with
        | { kind = Return; _ } :: _ -> true
        | _ -> false
      in
      let rec update_block depth (b : block) : block =
        {
          b with
          statements = List.concat_map (update_statement depth) b.statements;
        }
      and update_statement depth (st' : statement) : statement list =
        match st'.kind with
        | (StorageLive id | StorageDead id) when is_param_storage id -> []
        | Drop ({ kind = PlaceLocal id; ty }, _, _, _)
          when is_param_storage id
               && (drops_nothing ty
                  || List.exists (fun (id', _, _, _, _) -> id' = id) by_borrow)
          -> []
        | Borrowck _ -> []
        | Return -> if is_straight then [] else [ mk (Break depth) ]
        | Loop b -> [ { st' with kind = Loop (update_block (depth + 1) b) } ]
        | Switch (data, bs) ->
            let data =
              match
                visitor#visit_statement () { st' with kind = Switch (data, []) }
              with
              | { kind = Switch (data, _); _ } -> data
              | _ -> raise Unsupported
            in
            [
              {
                st' with
                kind = Switch (data, List.map (update_block depth) bs);
              };
            ]
        | InlineAsm _ -> raise Unsupported
        | _ -> [ visitor#visit_statement () st' ]
      in
      let block = resolve_calls caller (update_block 0 callee_body.body) in
      let assign =
        List.filter_map
          (fun (_, b) ->
            match b with
            | `Local (op, p) -> Some (mk (Assign (p, Use (op, NoRetag))))
            | `Alias _ | `Borrow _ -> None)
          params
      in
      let dead =
        List.map
          (fun p -> mk (StorageDead (place_id p)))
          ((ret' :: List.map snd others)
          @ List.filter_map
              (fun (_, b) ->
                match b with
                | `Local (_, p) -> Some p
                | `Alias _ | `Borrow _ -> None)
              params)
      in
      let before =
        List.filter
          (fun (st : statement) ->
            match st.kind with
            | Assign ({ kind = PlaceLocal id; _ }, _) ->
                not (List.mem id !removed)
            | _ -> true)
          before
      in
      unused := !removed @ !unused;
      ( before,
        assign @ init
        @ (if is_straight then block.statements
           else [ { st with kind = Loop block } ])
        @ (result :: dead) )
    in

    let changed = ref false in
    let rec update_block (in_loop : bool) (b : block) : block =
      let rec go before (ss : statement list) =
        match ss with
        | [] -> List.rev before
        | st :: ss -> (
            match st.kind with
            | _ when !changed -> List.rev_append before (st :: ss)
            | Loop b ->
                go ({ st with kind = Loop (update_block true b) } :: before) ss
            | Switch (data, bs) ->
                let bs = List.map (update_block in_loop) bs in
                go ({ st with kind = Switch (data, bs) } :: before) ss
            | Call
                ( { func = FnOpRegular ({ kind = Fun id; _ } as f); args; _ },
                  dest,
                  _ )
              when List.exists
                     (function
                       | Move { ty = TRef (_, ty, RMut); _ } ->
                           is_mut_closure ty || is_ty_var ty || is_dyn ty
                           || is_closure ty
                       | Move { ty; _ } | Copy ({ ty; _ }, _) -> is_callback ty
                       | Constant { ty; _ } -> is_callback ty
                       | Read _ -> false)
                     args -> (
                let saved = (!num_regions, !num_locals, !extra, !unused) in
                try
                  let before, sts =
                    inline_call in_loop before st f id args dest
                  in
                  changed := true;
                  inlined := FunDeclId.TreeSet.add id !inlined;
                  List.rev_append before (sts @ ss)
                with Unsupported ->
                  let r, l, e, u = saved in
                  num_regions := r;
                  num_locals := l;
                  extra := e;
                  unused := u;
                  go (st :: before) ss)
            | _ -> go (st :: before) ss)
      in
      { b with statements = go [] b.statements }
    in
    let block = update_block false body.body in
    if !changed then
      Some
        {
          body with
          body = block;
          bound_body_regions = !num_regions;
          locals =
            {
              body.locals with
              locals =
                List.map
                  (fun (l : local) ->
                    if List.mem l.index !unused then
                      { l with local_ty = mk_unit_ty }
                    else l)
                  (body.locals.locals @ List.rev !extra);
            };
        }
    else None
  in
  (* We inline one call at a time, as the uses change. This terminates because
     we don't inline recursive functions. *)
  let rec update (f : fun_decl) : fun_decl =
    match f.body with
    | StructuredBody body -> (
        let body = { body with body = remove_cleanups body.body } in
        match update_body f.def_id body with
        | None -> f
        | Some body -> update { f with body = StructuredBody body })
    | _ -> f
  in
  let crate = { crate with fun_decls = FunDecls.map update crate.fun_decls } in
  (* Remove the functions which were only there for the calls we inlined. Also
     remove the private ones which pass mutable borrows to the closure: a
     dictionary for [FnMut] doesn't give back what the closure writes to its
     arguments, so Lean would reject them. *)
  let rec remove (crate : crate) : crate =
    let is_unused id =
      match FunDecls.find_opt id crate.fun_decls with
      | Some d ->
          ((not d.item_meta.started_from)
          || (not d.item_meta.attr_info.public)
             && (has_mut_callback d || has_lossy_callback d))
          && not (is_item_used crate (fun id' -> id' = IdFun id))
      | None -> false
    in
    match List.find_opt is_unused (FunDeclId.TreeSet.elements !inlined) with
    | Some id -> remove (remove_items crate (fun id' -> id' = IdFun id))
    | None -> crate
  in
  remove crate

(** Inline the calls of a closure which captures mutable borrows, if a loop
    calls it and if nothing else uses it:

    {[
      let mut first = None;
      let mut put = |x| { if first.is_some() { return false; } first = Some(x); true };
      for &x in xs { if !put(x) { return None; } }
    ]}

    The closure is alive during the whole loop, so the loop has to carry a value
    whose type contains mutable borrows, which we often can't join.

    A captured place is borrowed as long as the closure is used: nothing else
    can use it. So the body of the closure can use the place directly. The path
    of the place must not change in the meantime: Rust allows to assign to [r]
    while [*r] is borrowed. We give up in this case. The values that the closure
    owns become local variables, which we initialize where the closure was
    created: they keep their values between the calls.

    We then remove the definitions of the closures we inlined. *)
let inline_closure_calls (called : TypeDeclId.TreeSet.t) (crate : crate) : crate
    =
  let exception Unsupported in
  let exception Found in
  let require b = if not b then raise Unsupported in
  let unwrap = function
    | Some x -> x
    | None -> raise Unsupported
  in
  let inlined = ref TypeDeclId.TreeSet.empty in
  let update_body (body : expr_body) : expr_body option =
    let changed = ref false in
    let num_regions = ref body.bound_body_regions in
    let num_locals = ref (List.length body.locals.locals) in
    let extra = ref [] in
    let unused = ref [] in
    let fresh_local span ?(name = None) local_ty : place =
      let index = LocalId.of_int !num_locals in
      incr num_locals;
      extra :=
        {
          index;
          local_ty;
          name;
          span;
          is_mutable = true;
          borrowck_constraints = [];
          drop_flag_for = None;
        }
        :: !extra;
      { kind = PlaceLocal index; ty = local_ty }
    in
    let is_local id (p : place) = p.kind = PlaceLocal id in
    (* The number of times a block uses a local *)
    let count_uses id (b : block) : int =
      let n = ref 0 in
      let visitor =
        object
          inherit [_] iter_statement
          method! visit_StorageLive _ _ = ()
          method! visit_StorageDead _ _ = ()
          method! visit_Borrowck _ _ = ()
          method! visit_local_id _ id' = if id = id' then incr n
        end
      in
      visitor#visit_block () b;
      !n
    in
    (* The places whose value we use to find [p]: assigning to one of them (or
       to a place which contains it) changes the path of [p] *)
    let rec path_values (p : place) : place list =
      match p.kind with
      | PlaceLocal _ -> []
      | PlaceProjection (p, Deref) -> p :: path_values p
      | PlaceProjection (p, Field _) -> path_values p
      | _ -> raise Unsupported
    in
    let rec is_prefix (p : place) (q : place) : bool =
      p.kind = q.kind
      ||
      match q.kind with
      | PlaceProjection (q, _) -> is_prefix p q
      | _ -> false
    in
    let assigns_to (ps : place list) (b : block) : bool =
      let check p = if List.exists (is_prefix p) ps then raise Found in
      let visitor =
        object
          inherit [_] iter_statement as super

          method! visit_Assign env p rv =
            check p;
            super#visit_Assign env p rv

          method! visit_Call env c p u =
            check p;
            super#visit_Call env c p u
        end
      in
      try
        visitor#visit_block () b;
        false
      with Found -> true
    in

    (* [before]: the statements before the creation of the closure, in reverse
       order. [after]: the statements after it, in the same block. *)
    let inline (before : statement list) (st : statement) (closure : local_id)
        (closure_ref : type_decl_ref) (operands : operand list)
        (after : statement list) : statement list * statement list =
      let mk_block statements : block =
        { span = st.span; block_id = BlockId.zero; statements }
      in
      let decl = unwrap (TypeDecls.find_opt closure_ref.id crate.type_decls) in
      let info =
        match decl.src with
        | ClosureType info -> info
        | _ -> raise Unsupported
      in
      let callee =
        unwrap (FunDecls.find_opt info.closure_body.id crate.fun_decls)
      in
      let callee_body =
        match callee.body with
        | StructuredBody body -> body
        | _ -> raise Unsupported
      in
      require (callee_body.locals.arg_count = 2);
      let after_block = mk_block after in
      (* The mutable borrows of the closure: we must use each of them for a call,
         and the closure for nothing else *)
      let borrows = ref [] in
      let calls = ref 0 in
      let calls_in_loops = ref 0 in
      (* The calls which consume the closure *)
      let direct_calls = ref 0 in
      let find =
        object
          inherit [_] iter_statement as super
          method! visit_Loop _ b = super#visit_Loop true b

          method! visit_Assign in_loop p rv =
            (match (p.kind, rv) with
            | PlaceLocal id, RvRef (q, (BMut | BTwoPhaseMut | BShared), _)
              when is_local closure q -> borrows := id :: !borrows
            | _ -> ());
            super#visit_Assign in_loop p rv

          method! visit_Call in_loop call p u =
            (match call with
            | {
             func = FnOpRegular { kind = Fun id; _ };
             args = [ Move { kind = PlaceLocal r; _ }; Move _ ];
             _;
            }
              when id = callee.def_id && (r = closure || List.mem r !borrows) ->
                incr calls;
                if r = closure then incr direct_calls;
                if in_loop then incr calls_in_loops
            | _ -> ());
            super#visit_Call in_loop call p u
        end
      in
      find#visit_block false after_block;
      let borrows = !borrows in
      if TypeDeclId.TreeSet.mem decl.def_id called then
        require (!calls > 0 && !calls <= 8)
      else require (!calls_in_loops > 0 && !calls <= 4);
      require (List.length borrows + !direct_calls = !calls);
      require (count_uses closure body.body = !calls + 1);
      require (List.for_all (fun r -> count_uses r body.body = 2) borrows);

      (* The captured values *)
      let captured_borrow = ref false in
      let captured =
        List.map
          (fun (op : operand) ->
            let borrowed =
              match op with
              | Move { kind = PlaceLocal id; _ }
                when count_uses id body.body = 2 ->
                  List.find_map
                    (fun (st : statement) ->
                      match st.kind with
                      | Assign
                          ( { kind = PlaceLocal id'; _ },
                            RvRef
                              (p, (BMut | BTwoPhaseMut | BUniqueImmutable), _)
                          )
                        when id = id' -> Some (id, p)
                      | _ -> None)
                    before
              | _ -> None
            in
            match borrowed with
            | Some (id, p) ->
                captured_borrow := true;
                require (not (assigns_to (path_values p) after_block));
                `Place (id, p)
            | None ->
                let ty =
                  match op with
                  | Copy (p, _) | Move p | Read p -> p.ty
                  | Constant c -> c.ty
                in
                (match ty with
                | TRef (_, _, RMut) -> captured_borrow := true
                | _ -> ());
                `Local (op, fresh_local st.span ty))
          operands
      in
      (* Lean rejects the dictionary of a closure which gets mutable borrows, as
         it doesn't return what the closure leaves in them *)
      let gets_borrow =
        match callee.signature.inputs with
        | [ _; args ] -> mentions_mut_borrow args
        | _ -> false
      in
      require (!captured_borrow || gets_borrow);

      let inline_call (st : statement) (f : fn_ptr) (args : operand)
          (dest : place) : statement list =
        let mk kind = { st with kind; comments_before = [] } in
        let callee_body =
          instantiate_closure_body num_regions f decl closure_ref info callee
            callee_body
        in
        let ret, self, others =
          match callee_body.locals.locals with
          | ret :: self :: others -> (ret, self, others)
          | _ -> raise Unsupported
        in
        let renamed =
          List.map
            (fun (l : local) ->
              (l.index, fresh_local st.span ~name:l.name l.local_ty))
            (ret :: others)
        in
        let place_id (p : place) =
          match p.kind with
          | PlaceLocal id -> id
          | _ -> raise Unsupported
        in
        let ret' = List.assoc ret.index renamed in
        let args' =
          match others with
          | args :: _ -> List.assoc args.index renamed
          | [] -> raise Unsupported
        in
        let self_field (p : place) =
          match p.kind with
          | PlaceProjection ({ kind = PlaceLocal id; _ }, Field (None, fid))
            when id = self.index ->
              Some (List.nth captured (FieldId.to_int fid))
          | PlaceProjection
              ( {
                  kind = PlaceProjection ({ kind = PlaceLocal id; _ }, Deref);
                  _;
                },
                Field (None, fid) )
            when id = self.index ->
              Some (List.nth captured (FieldId.to_int fid))
          | _ -> None
        in
        let visitor =
          object
            inherit [_] map_statement as super

            method! visit_place env p =
              match self_field p with
              | Some (`Local (_, p)) -> p
              | Some (`Place _) -> raise Unsupported
              | None -> (
                  let ty = p.ty in
                  match p.kind with
                  | PlaceProjection (p', proj) -> (
                      match (self_field p', proj) with
                      | Some (`Place (_, p)), Deref -> p
                      | ( Some
                            (`Place (_, { kind = PlaceProjection (p, Deref); _ })),
                          PtrMetadata ) ->
                          { kind = PlaceProjection (p, PtrMetadata); ty }
                      | _ -> super#visit_place env p)
                  | _ -> super#visit_place env p)

            method! visit_local_id _ id =
              match List.assoc_opt id renamed with
              | Some p -> place_id p
              | None -> raise Unsupported
          end
        in
        (* We replace the [return]s: we assign the output and leave the block
           which contains the body (see {!resolve_forward_breaks}) *)
        let rec update_block depth (b : block) : block =
          {
            b with
            statements = List.concat_map (update_statement depth) b.statements;
          }
        and update_statement depth (st : statement) : statement list =
          match st.kind with
          | (StorageLive id | StorageDead id) when id = self.index -> []
          | Borrowck _ -> []
          | Return ->
              (* TODO: we can't join the output for a jump out of several loops *)
              require (depth = 0);
              [ mk (Assign (dest, Use (Move ret', NoRetag))); mk (Break depth) ]
          | Loop b -> [ { st with kind = Loop (update_block (depth + 1) b) } ]
          | Switch (data, bs) ->
              let data =
                match
                  visitor#visit_statement ()
                    { st with kind = Switch (data, []) }
                with
                | { kind = Switch (data, _); _ } -> data
                | _ -> raise Unsupported
              in
              [
                {
                  st with
                  kind = Switch (data, List.map (update_block depth) bs);
                };
              ]
          | InlineAsm _ -> raise Unsupported
          | _ ->
              (* The interpreter ignores the unwind blocks *)
              let strip (b : block) =
                { b with statements = [ { st with kind = UnwindResume } ] }
              in
              let kind =
                match st.kind with
                | Call (c, p, u) -> Call (c, p, strip u)
                | Assert (a, e, u) -> Assert (a, e, strip u)
                | Drop (p, g, k, u) -> Drop (p, g, k, strip u)
                | DropEmptyBox (p, u) -> DropEmptyBox (p, strip u)
                | Panic (c, u) -> Panic (c, strip u)
                | k -> k
              in
              [ visitor#visit_statement () { st with kind } ]
        in
        let callee_block = update_block 0 callee_body.body in
        mk (Assign (args', Use (args, NoRetag)))
        :: { st with kind = Loop callee_block }
        :: List.map (fun (_, p) -> mk (StorageDead (place_id p))) renamed
      in

      (* Inline the calls, and remove the borrows of the closure *)
      let rec update_block (b : block) : block =
        { b with statements = List.concat_map update_statement b.statements }
      and update_statement (st : statement) : statement list =
        match st.kind with
        | Loop b -> [ { st with kind = Loop (update_block b) } ]
        | Switch (data, bs) ->
            [ { st with kind = Switch (data, List.map update_block bs) } ]
        | Assign ({ kind = PlaceLocal id; _ }, _) when List.mem id borrows -> []
        | Borrowck (FakeRead p) when is_local closure p -> []
        | Call
            ( {
                func = FnOpRegular f;
                args = [ Move { kind = PlaceLocal id; _ }; args ];
                _;
              },
              dest,
              _ )
          when id = closure || List.mem id borrows ->
            inline_call st f args dest
        | _ -> [ st ]
      in
      let after = List.concat_map update_statement after in

      (* Remove the closure and the borrows we don't need *)
      let removed =
        List.filter_map
          (function
            | `Place (id, _) -> Some id
            | `Local _ -> None)
          captured
      in
      let before =
        List.filter
          (fun (st : statement) ->
            match st.kind with
            | Assign ({ kind = PlaceLocal id; _ }, _) ->
                not (List.mem id removed)
            | _ -> true)
          before
      in
      let captures =
        List.filter_map
          (function
            | `Local (op, p) ->
                Some { st with kind = Assign (p, Use (op, NoRetag)) }
            | `Place _ -> None)
          captured
      in
      changed := true;
      unused := (closure :: borrows) @ removed @ !unused;
      inlined := TypeDeclId.TreeSet.add decl.def_id !inlined;
      (List.rev_append captures before, after)
    in

    let rec update_block (b : block) : block =
      let rec go before (ss : statement list) =
        match ss with
        | [] -> List.rev before
        | st :: ss -> (
            match st.kind with
            | Loop b ->
                go ({ st with kind = Loop (update_block b) } :: before) ss
            | Switch (data, bs) ->
                let bs = List.map update_block bs in
                go ({ st with kind = Switch (data, bs) } :: before) ss
            | Assign
                ( { kind = PlaceLocal id; _ },
                  Aggregate (AggregatedAdt (r, None, None), args) )
              when not !changed -> (
                let saved = (!num_regions, !num_locals, !extra) in
                try
                  let before, ss = inline before st id r args ss in
                  go before ss
                with Unsupported ->
                  let r, l, e = saved in
                  num_regions := r;
                  num_locals := l;
                  extra := e;
                  go (st :: before) ss)
            | _ -> go (st :: before) ss)
      in
      { b with statements = go [] b.statements }
    in
    let block = update_block body.body in
    if !changed then
      Some
        {
          body with
          body = block;
          bound_body_regions = !num_regions;
          locals =
            {
              body.locals with
              locals =
                List.map
                  (fun (l : local) ->
                    (* The types of the closures must not appear anymore *)
                    if List.mem l.index !unused then
                      { l with local_ty = mk_unit_ty }
                    else l)
                  (body.locals.locals @ List.rev !extra);
            };
        }
    else None
  in
  (* We inline one closure at a time, as the uses change. This terminates because
     every step removes the creation of a closure, and the calls that a body adds
     are those of closures which it creates itself. *)
  let rec update (f : fun_decl) : fun_decl =
    match f.body with
    | StructuredBody body -> (
        match update_body body with
        | None -> f
        | Some body -> update { f with body = StructuredBody body })
    | _ -> f
  in
  let fun_decls = FunDecls.map update crate.fun_decls in
  if TypeDeclId.TreeSet.is_empty !inlined then crate
  else remove_unused_closures !inlined { crate with fun_decls }

let closure_regions (fields : field list) (params : generic_params) =
  let used = ref RegionSet.empty in
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_region env r =
        used := RegionSet.add r !used;
        super#visit_region env r
    end
  in
  List.iter (fun f -> visitor#visit_ty () f.field_ty) fields;
  visitor#visit_generic_params () params;
  !used

(** Split [Zip] and [Enumerate] over iterators of mutable borrows.

    {[
      it = zip(move a, move b);
      loop {
        r = &mut it;
        o = next(move r);
        match o { None => break, Some => () };
        ...
      }

        ~~>

      it_a = move a;
      it_b = move b;
      loop {
        ra = &mut it_a;
        oa = next(move ra);
        match oa { None => break, Some => () };
        x = move (oa as Some).0;
        rb = &mut it_b;
        ob = next(move rb);
        match ob { None => break, Some => () };
        y = move (ob as Some).0;
        o = Some((x, y));
        ...
      }
    ]}

    [Enumerate] becomes the iterator and a counter in the same way.

    This is how the standard library defines [next] for these types. It has a
    second definition of [Zip::next] for iterators with random access, which
    differs in what remains in the iterators when one of them is exhausted. We
    can't observe this: we only split iterators which are used by [next], and
    only accept iterators that have no side effects and that don't start again
    after they returned [None].

    We do so because the models of these functions would have to give back the
    borrows of every iterator inside, and there is one backward function for
    each of them. The library has models for the simplest cases,
    [a.iter_mut().enumerate()] and [a.iter_mut().zip(b)] where the items of [b]
    aren't mutable borrows: we leave a function as it is if it only uses these.
    We also leave it if it uses one of the iterators in another way. *)
let split_iterators (crate : crate) : crate =
  let exception Unsupported in
  let exception Found in
  let require b = if not b then raise Unsupported in
  let unwrap = function
    | Some x -> x
    | None -> raise Unsupported
  in
  let type_ids names =
    let patterns = List.map NameMatcher.parse_pattern names in
    TypeDecls.values crate.type_decls
    |> List.filter_map (fun (d : type_decl) ->
           if
             List.exists
               (fun p -> ExtractName.match_name crate p d.item_meta.name)
               patterns
           then Some d.def_id
           else None)
  in
  let trait name =
    let pattern = NameMatcher.parse_pattern name in
    TraitDecls.values crate.trait_decls
    |> List.find_opt (fun (d : trait_decl) ->
           ExtractName.match_name crate pattern d.item_meta.name)
  in
  let zips = type_ids [ "core::iter::adapters::zip::Zip" ] in
  let enumerates = type_ids [ "core::iter::adapters::enumerate::Enumerate" ] in
  let options =
    match type_ids [ "core::option::Option" ] with
    | [ id ] -> TypeDecls.find_opt id crate.type_decls
    | _ -> None
  in
  match
    ( zips @ enumerates,
      trait "core::iter::traits::iterator::Iterator",
      trait "core::iter::traits::collect::IntoIterator",
      options )
  with
  | ( _ :: _,
      Some iterator,
      into_iterator,
      Some ({ kind = Enum variants; _ } as option_decl) ) ->
      let mut_leaves =
        type_ids
          [
            "core::slice::iter::IterMut";
            "core::slice::iter::ChunksMut";
            "core::slice::iter::ChunksExactMut";
          ]
      in
      (* Iterators without side effects, if the iterators in their arguments
         have none *)
      let shared_leaves =
        type_ids
          [
            "core::slice::iter::Iter";
            "core::slice::iter::Chunks";
            "core::slice::iter::ChunksExact";
            "core::slice::iter::Windows";
            "core::iter::adapters::copied::Copied";
            "core::iter::adapters::rev::Rev";
          ]
        @ zips @ enumerates
      in
      let ranges = type_ids [ "core::ops::range::Range" ] in
      let option_variant name =
        VariantId.of_int
          (Option.get
             (List.find_index
                (fun (v : variant) -> v.variant_name = name)
                variants))
      in
      let none, some = (option_variant "None", option_variant "Some") in
      let is_option (ty : ty) =
        match ty with
        | TAdt { id; builtin = None; _ } -> id = option_decl.def_id
        | _ -> false
      in
      let has_mut_borrow (ty : ty) : bool =
        let visitor =
          object
            inherit [_] iter_ty as super

            method! visit_TRef env r ty kind =
              if kind = RMut then raise Found;
              super#visit_TRef env r ty kind

            method! visit_type_decl_ref env (r : type_decl_ref) =
              if List.mem r.id mut_leaves then raise Found;
              super#visit_type_decl_ref env r
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      (* An iterator which we can use as it is *)
      let rec is_shared_leaf (ty : ty) : bool =
        match ty with
        | TAdt { id; builtin = None; generics } ->
            List.mem id shared_leaves
            && List.for_all is_shared_leaf
                 (if
                    List.mem id zips || List.mem id enumerates
                    || List.length generics.regions = 0
                  then generics.types
                  else [])
            || List.mem id ranges
               && List.for_all
                    (function
                      | TScalar (TInteger _) -> true
                      | _ -> false)
                    generics.types
        | _ -> false
      in
      let is_leaf (ty : ty) : bool =
        match ty with
        | TAdt { id; builtin = None; _ } when List.mem id mut_leaves -> true
        | _ -> (not (has_mut_borrow ty)) && is_shared_leaf ty
      in
      (* How we split the type of an iterator *)
      let rec shape (ty : ty) =
        match ty with
        | _ when is_leaf ty -> Some (`Leaf ty)
        | TAdt { id; generics = { types = [ a; b ]; _ }; builtin = None }
          when List.mem id zips -> (
            match (shape a, shape b) with
            | Some a, Some b -> Some (`Zip (a, b))
            | _ -> None)
        | TAdt { id; generics = { types = [ a ]; _ }; builtin = None }
          when List.mem id enumerates ->
            Option.map (fun a -> `Enumerate a) (shape a)
        | _ -> None
      in
      let is_mut_leaf = function
        | `Leaf ty -> has_mut_borrow ty
        | _ -> false
      in
      (* The library has models for these *)
      let has_model = function
        | `Leaf _ -> true
        | `Enumerate a -> is_mut_leaf a
        | `Zip (a, `Leaf b) -> is_mut_leaf a && not (has_mut_borrow b)
        | `Zip _ -> false
      in
      let method_name (d : trait_decl) id =
        Option.map
          (fun (m : trait_method binder) -> m.binder_value.name)
          (TraitMethodId.Map.find_opt id d.methods)
      in
      (* If a function is a method of a trait: the name of the method, and the
         implementation if there is one *)
      let method_of (d : trait_decl) (f : fn_ptr) :
          (string * trait_impl_ref option) option =
        let name impl id = Option.map (fun n -> (n, impl)) (method_name d id) in
        match f.kind with
        | TraitMethod (({ kind = TraitImpl r; _ } as tr), id)
          when tr.trait_decl_ref.id = d.def_id -> name (Some r) id
        | TraitMethod _ -> None
        | Fun id -> (
            match FunDecls.find_opt id crate.fun_decls with
            | Some { src = TraitDefaultFun (tr, id); _ } when tr.id = d.def_id
              -> name None id
            | Some ({ src = TraitImplFun (impl, tr, id, _); _ } as decl)
              when tr.id = d.def_id ->
                let subst =
                  Charon.Substitute.make_subst_from_generics decl.generics
                    f.generics Self
                in
                name
                  (Some
                     {
                       impl with
                       generics =
                         Charon.Substitute.generic_args_substitute subst
                           impl.generics;
                     })
                  id
            | _ -> None)
      in
      let refs_of (d : trait_decl) (generics : generic_args) : trait_ref list =
        List.filter_map
          (fun (tr : poly_trait_ref) ->
            if tr.binder_value.trait_decl_ref.id = d.def_id then
              Some tr.binder_value
            else None)
          generics.trait_refs
      in
      let declared = ref FunDeclId.TreeMap.empty in
      let callees = ref FunDeclId.TreeMap.empty in

      let update_body (caller : fun_decl_id) (body : expr_body) : expr_body =
        let num_regions = ref body.bound_body_regions in
        let fresh_region () : region =
          let r = RBody (RegionId.of_int !num_regions) in
          incr num_regions;
          r
        in
        let extra = ref [] in
        let num_locals = ref (List.length body.locals.locals) in
        let fresh_local span ?(name = None) local_ty : place =
          let index = LocalId.of_int !num_locals in
          incr num_locals;
          extra :=
            {
              index;
              local_ty;
              name;
              span;
              is_mutable = true;
              borrowck_constraints = [];
              drop_flag_for = None;
            }
            :: !extra;
          { kind = PlaceLocal index; ty = local_ty }
        in
        let used = ref FunDeclId.TreeSet.empty in
        (* The method of an implementation from the standard library *)
        let impl_method (d : trait_decl) name (tr : trait_ref) : fn_ptr =
          let r =
            match tr.kind with
            | TraitImpl r -> r
            | _ -> raise Unsupported
          in
          let impl = unwrap (TraitImpls.find_opt r.id crate.trait_impls) in
          require (not impl.item_meta.is_local);
          let id =
            unwrap
              (TraitMethodId.Map.bindings d.methods
              |> List.find_map (fun (id, (m : trait_method binder)) ->
                     if m.binder_value.name = name then Some id else None))
          in
          let bound = unwrap (TraitMethodId.Map.find_opt id impl.methods) in
          (match
             declare_missing_method crate option_decl impl id name bound
           with
          | `Declared -> ()
          | `New decl ->
              declared := FunDeclId.TreeMap.add decl.def_id decl !declared
          | `Unsupported -> raise Unsupported);
          let f =
            unwrap
              (Charon.Substitute.lookup_and_subst_trait_impl_method impl id
                 r.generics
                 {
                   empty_generic_args with
                   regions =
                     List.map
                       (fun _ -> fresh_region ())
                       bound.binder_params.regions;
                 })
          in
          used := FunDeclId.TreeSet.add f.id !used;
          { kind = Fun f.id; generics = f.generics }
        in

        (* The parts of the iterators we split *)
        let split =
          List.fold_left
            (fun m (l : local) ->
              match shape l.local_ty with
              | None | Some (`Leaf _) -> m
              | Some s ->
                  let rec locals = function
                    | `Leaf ty -> `Leaf (fresh_local l.span ~name:l.name ty)
                    | `Zip (a, b) ->
                        let a = locals a in
                        `Zip (a, locals b)
                    | `Enumerate a ->
                        let a = locals a in
                        `Enumerate (a, fresh_local l.span mk_usize_ty)
                  in
                  LocalId.Map.add l.index (locals s) m)
            LocalId.Map.empty body.locals.locals
        in
        let is_split id = LocalId.Map.mem id split in
        let rec places = function
          | `Leaf p -> [ p ]
          | `Zip (a, b) -> places a @ places b
          | `Enumerate (a, n) -> places a @ [ n ]
        in
        let place_id (p : place) =
          match p.kind with
          | PlaceLocal id -> id
          | _ -> raise Unsupported
        in
        (* The number of times a local is used *)
        let uses =
          let m = ref LocalId.Map.empty in
          let visitor =
            object
              inherit [_] iter_statement
              method! visit_StorageLive _ _ = ()
              method! visit_StorageDead _ _ = ()
              method! visit_Borrowck _ _ = ()

              method! visit_local_id _ id =
                m :=
                  LocalId.Map.update id
                    (fun n -> Some (Option.value n ~default:0 + 1))
                    !m
            end
          in
          visitor#visit_block () body.body;
          fun id -> Option.value (LocalId.Map.find_opt id !m) ~default:0
        in
        (* The borrows of the iterators we split, for the calls to [next] *)
        let borrows = ref LocalId.Map.empty in
        let is_borrow id = LocalId.Map.mem id !borrows in

        let mk (st : statement) kind = { st with kind; comments_before = [] } in
        let move st (x : place) (y : place) =
          mk st (Assign (x, Use (Move y, NoRetag)))
        in
        let option_ty (item : ty) : type_decl_ref =
          {
            id = option_decl.def_id;
            generics = { empty_generic_args with types = [ item ] };
            builtin = None;
          }
        in
        let tuple st (dest : place) args =
          match dest.ty with
          | TAdt ({ builtin = Some TTuple; _ } as r) ->
              mk st
                (Assign (dest, Aggregate (AggregatedAdt (r, None, None), args)))
          | _ -> raise Unsupported
        in

        (* Generate a call to [next].

           Return the statements, and the place with the item. *)
        let rec next (st : statement) (call : call) (unwind : block)
            (none_case : block) it (tr : trait_ref) : statement list * place =
          let item_ty =
            match tr.trait_decl_ref.generics.types with
            | [ _; item ] -> item
            | _ -> raise Unsupported
          in
          let inner n =
            match tr.kind with
            | TraitImpl r ->
                let refs = refs_of iterator r.generics in
                require (List.length refs = n);
                refs
            | _ -> raise Unsupported
          in
          match it with
          | `Leaf (it : place) ->
              let f = impl_method iterator "next" tr in
              let it_ref =
                fresh_local st.span (TRef (fresh_region (), it.ty, RMut))
              in
              let option_ref = option_ty item_ty in
              let o = fresh_local st.span (TAdt option_ref) in
              let item = fresh_local st.span item_ty in
              let case v : constant_expr =
                { kind = CDiscriminant (option_ref, v); ty = o.ty }
              in
              let empty : block =
                { span = st.span; block_id = BlockId.zero; statements = [] }
              in
              let value =
                {
                  kind = PlaceProjection (o, Field (Some some, FieldId.zero));
                  ty = item_ty;
                }
              in
              ( [
                  mk st
                    (Assign (it_ref, RvRef (it, BMut, Constant mk_unit_const)));
                  mk st
                    (Call
                       ( {
                           call with
                           func = FnOpRegular f;
                           args = [ Move it_ref ];
                         },
                         o,
                         unwind ));
                  mk st (StorageDead (place_id it_ref));
                  mk st
                    (Switch
                       ( {
                           scrutinee = SwitchDiscriminant o;
                           branches =
                             [
                               (case none, BranchId.of_int 0);
                               (case some, BranchId.of_int 1);
                             ];
                           fallback = None;
                         },
                         [ none_case; empty ] ));
                  move st item value;
                  mk st (StorageDead (place_id o));
                ],
                item )
          | `Zip (a, b) ->
              let ta, tb =
                match inner 2 with
                | [ a; b ] -> (a, b)
                | _ -> raise Unsupported
              in
              let sa, a = next st call unwind none_case a ta in
              let sb, b = next st call unwind none_case b tb in
              let item = fresh_local st.span item_ty in
              ( sa @ sb
                @ [
                    tuple st item [ Move a; Move b ];
                    mk st (StorageDead (place_id a));
                    mk st (StorageDead (place_id b));
                  ],
                item )
          | `Enumerate (a, (n : place)) ->
              let sa, a = next st call unwind none_case a (List.hd (inner 1)) in
              let i = fresh_local st.span mk_usize_ty in
              let item = fresh_local st.span item_ty in
              let one : constant_expr =
                { kind = CInteger (UnsignedInteger (Usize, Z.one)); ty = n.ty }
              in
              ( sa
                @ [
                    mk st (Assign (i, Use (Read n, NoRetag)));
                    mk st
                      (Assign (n, BinaryOp (Add OPanic, Read n, Constant one)));
                    tuple st item [ Move i; Move a ];
                    mk st (StorageDead (place_id a));
                  ],
                item )
        in

        (* Assign the parts of an iterator. The items and the kinds of the
           iterators are the same by typing *)
        let rec assign st dest src : statement list =
          match (dest, src) with
          | `Leaf d, `Leaf s -> [ move st d s ]
          | `Zip (a, b), `Zip (a', b') -> assign st a a' @ assign st b b'
          | `Enumerate (a, n), `Enumerate (a', n') ->
              assign st a a' @ [ move st n n' ]
          | _ -> raise Unsupported
        in
        let operand st dest (op : operand) : statement list =
          match (dest, op) with
          | _, Move { kind = PlaceLocal id; _ } when is_split id ->
              assign st dest (LocalId.Map.find id split)
          | `Leaf (d : place), _ -> [ mk st (Assign (d, Use (op, NoRetag))) ]
          | _ -> raise Unsupported
        in
        let operand_ty (op : operand) =
          match op with
          | Copy (p, _) | Move p | Read p -> p.ty
          | Constant c -> c.ty
        in
        (* We duplicate this block *)
        let leaves (b : block) =
          match List.rev b.statements with
          | { kind = Break _ | Continue _ | Return; _ } :: _ -> true
          | _ -> false
        in
        let is_iterator_borrow (p : place) =
          match p.kind with
          | PlaceLocal id when is_split id -> Some id
          | PlaceProjection ({ kind = PlaceLocal id; _ }, Deref) ->
              LocalId.Map.find_opt id !borrows
          | _ -> None
        in

        (* If the [match] on [o] is at the beginning of a label (see
           {!is_label}), return what comes before the label, the label, its
           body, and what follows. A label runs once (nothing continues it, and
           its end isn't reached), so the call to [next] can be inside of it. *)
        let rec enter_label (o : local_id) (ss : statement list) =
          let rec skip before (ss : statement list) =
            match ss with
            | ({ kind = StorageDead id; _ } as st) :: ss when id <> o ->
                skip (st :: before) ss
            | { kind = Borrowck _; _ } :: ss -> skip before ss
            | _ -> (List.rev before, ss)
          in
          match skip [] ss with
          | between, ({ kind = Loop b; _ } as label) :: ss
            when is_label b && leaves b -> (
              match skip [] b.statements with
              | ( _,
                  {
                    kind =
                      Switch
                        ( {
                            scrutinee =
                              SwitchDiscriminant { kind = PlaceLocal id; _ };
                            _;
                          },
                          _ );
                    _;
                  }
                  :: _ )
                when id = o -> Some (between, label, b, ss)
              (* Labels can be nested *)
              | _ when enter_label o b.statements <> None ->
                  Some (between, label, b, ss)
              | _ -> None)
          | _ -> None
        in

        let rec update_block (b : block) : block =
          { b with statements = go [] b.statements }
        and go before (ss : statement list) : statement list =
          match ss with
          | [] -> List.rev before
          | st :: ss -> (
              let skip () = go before ss in
              let add sts = go (List.rev_append sts before) ss in
              match st.kind with
              | StorageLive id when is_split id ->
                  add
                    (List.map
                       (fun p -> mk st (StorageLive (place_id p)))
                       (places (LocalId.Map.find id split)))
              | StorageDead id when is_split id ->
                  add
                    (List.map
                       (fun p -> mk st (StorageDead (place_id p)))
                       (places (LocalId.Map.find id split)))
              | Borrowck (FakeRead { kind = PlaceLocal id; _ })
                when is_split id || is_borrow id -> skip ()
              | Loop b -> add [ { st with kind = Loop (update_block b) } ]
              | Switch (data, bs) ->
                  add
                    [
                      { st with kind = Switch (data, List.map update_block bs) };
                    ]
              | Assign
                  ( { kind = PlaceLocal id; _ },
                    RvRef (p, (BMut | BTwoPhaseMut), _) )
                when is_iterator_borrow p <> None ->
                  require (uses id = 2);
                  borrows :=
                    LocalId.Map.add id
                      (Option.get (is_iterator_borrow p))
                      !borrows;
                  skip ()
              | Assign ({ kind = PlaceLocal id; _ }, Use (op, _))
                when is_split id ->
                  add (operand st (LocalId.Map.find id split) op)
              | Call (({ func = FnOpRegular f; _ } as call), dest, unwind) -> (
                  let created =
                    match dest.kind with
                    | PlaceLocal id -> LocalId.Map.find_opt id split
                    | _ -> None
                  in
                  let borrowed =
                    match call.args with
                    | [ Move { kind = PlaceLocal id; _ } ] ->
                        LocalId.Map.find_opt id !borrows
                    | _ -> None
                  in
                  match (created, borrowed) with
                  | None, None -> add [ st ]
                  | Some it, None -> (
                      let of_iterator = method_of iterator f in
                      let of_into_iterator =
                        Option.bind into_iterator (fun d -> method_of d f)
                      in
                      match (of_iterator, of_into_iterator, it, call.args) with
                      | Some ("zip", None), _, `Zip (a, b), [ x; y ] ->
                          let a = operand st a x in
                          let b =
                            match b with
                            | `Leaf (d : place)
                              when operand_ty y <> d.ty
                                   && shape (operand_ty y) = None ->
                                let d_trait = unwrap into_iterator in
                                let tr =
                                  match refs_of d_trait f.generics with
                                  | [ tr ] -> tr
                                  | _ -> raise Unsupported
                                in
                                let into = impl_method d_trait "into_iter" tr in
                                [
                                  mk st
                                    (Call
                                       ( {
                                           call with
                                           func = FnOpRegular into;
                                           args = [ y ];
                                         },
                                         d,
                                         unwind ));
                                ]
                            | _ -> operand st b y
                          in
                          add (a @ b)
                      | Some ("enumerate", None), _, `Enumerate (a, n), [ x ] ->
                          let zero : constant_expr =
                            {
                              kind = CInteger (UnsignedInteger (Usize, Z.zero));
                              ty = n.ty;
                            }
                          in
                          add
                            (operand st a x
                            @ [
                                mk st (Assign (n, Use (Constant zero, NoRetag)));
                              ])
                      | _, Some ("into_iter", _), _, [ x ]
                        when shape (operand_ty x) <> None ->
                          add (operand st it x)
                      | _ -> raise Unsupported)
                  | None, Some _ when enter_label (place_id dest) ss <> None ->
                      let between, label, b, ss =
                        unwrap (enter_label (place_id dest) ss)
                      in
                      let statements = st :: (between @ b.statements) in
                      let b = { b with statements } in
                      go before ({ label with kind = Loop b } :: ss)
                  | None, Some id ->
                      let impl =
                        match method_of iterator f with
                        | Some ("next", Some impl) -> impl
                        | _ -> raise Unsupported
                      in
                      let o = place_id dest in
                      (* The [match] which follows the call *)
                      let rec find_match between (ss : statement list) =
                        match ss with
                        | ({ kind = StorageDead id; _ } as st) :: ss
                          when id <> o -> find_match (st :: between) ss
                        | { kind = Borrowck _; _ } :: ss ->
                            find_match between ss
                        | {
                            kind =
                              Switch
                                ( {
                                    scrutinee =
                                      SwitchDiscriminant
                                        { kind = PlaceLocal id; _ };
                                    branches;
                                    fallback;
                                  },
                                  blocks );
                            _;
                          }
                          :: ss
                          when id = o ->
                            let case v =
                              let of_value =
                                List.find_map
                                  (fun ((c : constant_expr), b) ->
                                    match c.kind with
                                    | CDiscriminant (_, v') when v = v' ->
                                        Some b
                                    | CDiscriminant _ -> None
                                    | _ -> raise Unsupported)
                                  branches
                              in
                              let b =
                                match of_value with
                                | Some b -> b
                                | None -> unwrap fallback
                              in
                              unwrap (List.nth_opt blocks (BranchId.to_int b))
                            in
                            (List.rev between, case none, case some, ss)
                        | _ -> raise Unsupported
                      in
                      let between, none_case, some_case, ss =
                        find_match [] ss
                      in
                      require (leaves none_case);
                      let between_and_none =
                        update_block
                          {
                            none_case with
                            statements = between @ none_case.statements;
                          }
                      in
                      let item_ty, option_ref =
                        match dest.ty with
                        | TAdt ({ generics = { types = [ ty ]; _ }; _ } as r)
                          when is_option dest.ty -> (ty, r)
                        | _ -> raise Unsupported
                      in
                      let tr : trait_ref =
                        {
                          kind = TraitImpl impl;
                          trait_decl_ref =
                            {
                              id = iterator.def_id;
                              generics =
                                {
                                  empty_generic_args with
                                  types = [ mk_unit_ty; item_ty ];
                                };
                            };
                        }
                      in
                      let sts, item =
                        next st call unwind between_and_none
                          (LocalId.Map.find id split)
                          tr
                      in
                      let sts =
                        sts
                        @ [
                            mk st
                              (Assign
                                 ( dest,
                                   Aggregate
                                     ( AggregatedAdt
                                         (option_ref, Some some, None),
                                       [ Move item ] ) ));
                          ]
                      in
                      go
                        (List.rev_append sts before)
                        (between @ some_case.statements @ ss)
                  | Some _, Some _ -> raise Unsupported)
              | _ -> add [ st ])
        in
        let block = update_block body.body in
        (* Check that we replaced all the uses *)
        let visitor =
          object
            inherit [_] iter_statement
            method! visit_StorageLive _ _ = ()
            method! visit_StorageDead _ _ = ()

            method! visit_local_id _ id =
              require (not (is_split id || is_borrow id))
          end
        in
        visitor#visit_block () block;
        callees := FunDeclId.TreeMap.add caller !used !callees;
        {
          body with
          body = block;
          bound_body_regions = !num_regions;
          locals =
            {
              body.locals with
              locals =
                List.map
                  (fun (l : local) ->
                    if is_split l.index || is_borrow l.index then
                      { l with local_ty = mk_unit_ty }
                    else l)
                  body.locals.locals
                @ List.rev !extra;
            };
        }
      in
      let update (f : fun_decl) : fun_decl =
        match f.body with
        | StructuredBody body
          when List.exists
                 (fun (l : local) ->
                   match shape l.local_ty with
                   | Some s -> not (has_model s)
                   | None -> false)
                 body.locals.locals -> (
            let is_signature (l : local) =
              LocalId.to_int l.index <= body.locals.arg_count
              && has_mut_borrow l.local_ty
              &&
              match shape l.local_ty with
              | None | Some (`Leaf _) -> false
              | Some _ -> true
            in
            if List.exists is_signature body.locals.locals then f
            else
              try { f with body = StructuredBody (update_body f.def_id body) }
              with Unsupported -> f)
        | _ -> f
      in
      let fun_decls = FunDecls.map update crate.fun_decls in
      if FunDeclId.TreeMap.is_empty !callees then crate
      else
        let used =
          FunDeclId.TreeMap.fold
            (fun _ -> FunDeclId.TreeSet.union)
            !callees FunDeclId.TreeSet.empty
        in
        { crate with fun_decls }
        |> add_declared_methods used !declared
        |> reorder_new_callees
             (FunDeclId.TreeMap.map
                (fun ids ->
                  List.map (fun id -> IdFun id) (FunDeclId.TreeSet.elements ids))
                !callees)
  | _ -> crate

(** Replace the loops over chains of iterator adapters by loops over the
    iterators inside, if the items or the closures hold mutable borrows.

    {[
      it = filter(move a, move f);
      loop {
        r = &mut it;
        o = next(move r);
        match o { None => { none }, Some => () };
        ...
      }

        ~~>

      it_a = move a;
      loop {
        ra = &mut it_a;
        oa = next(move ra);
        match oa { None => { none }, Some => () };
        x = move (oa as Some).0;
        if !f(&x) { continue }
        o = Some(x);
        ...
      }
    ]}

    We generate what the standard library does to find the next item. This works
    because the loop is the only user of the iterator, and because it only
    leaves the call to [next] with an item or with [None]: to look for another
    item we can start the loop again. We require that nothing comes before the
    call to [next] in the loop.

    - [map(f)]: [x = f(x)]
    - [filter_map(f)]: [match f(x) { None => continue, Some(y) => x = y }]
    - [inspect(f)]: [f(&x)]
    - [take_while(f)]: [if !f(&x) { none }]
    - [map_while(f)]: [match f(x) { None => { none }, Some(y) => x = y }]
    - [skip_while(f)]: [if !done && f(&x) { continue }; done = true]
    - [enumerate()]: [x = (n, x); n += 1]
    - [skip(n)]: [if n > 0 { n -= 1; continue }]. The library drops the items
      with [nth], which calls [next] as many times.
    - [take(n)]: [if n == 0 { none }] before the call to [next], and [n -= 1]
      after it. This is also right before the calls which come after a [continue]
      or for the next element of a [flatten]: the library only calls [next] on
      the iterator inside if [n > 0], and [n] doesn't change in the meantime.
    - [from_fn(f)]: [match f() { None => { none }, Some(y) => x = y }]
    - [zip(b)]: also gets an item from [b], which can't contain [filter], etc.
    - [flatten()] and [flat_map(f)]: a second loop, over the item. The rest of
      the first loop becomes its body. The jumps out of the first loop leave both
      loops, and [continue] stays in the second one. An item which is an option,
      or a borrow of one, becomes a [match].
    - [chain(b)]: a loop over the first iterator, then one over [b]. We put them
      in a block, for the jumps out of the first one.
    - [rev()]: directly around an iterator that isn't one of these, for which we
      call [next_back].

    The library remembers in some cases that an iterator inside was exhausted. We
    don't have to: we don't call it again after it returned [None], except for
    the loop which follows in a [chain], which doesn't use it.

    We need this because the models of these functions would have to give back
    the borrows of every iterator inside and the state of the closures. We leave
    the function as it is if the iterator is used in another way. We handle each
    closure by calling it: {!inline_closure_calls} can then inline it. *)
let split_adapters (crate : crate) : crate * TypeDeclId.TreeSet.t =
  let exception Unsupported in
  let exception Found in
  let require b = if not b then raise Unsupported in
  let unwrap = function
    | Some x -> x
    | None -> raise Unsupported
  in
  let find_type name =
    let pattern = NameMatcher.parse_pattern name in
    TypeDecls.values crate.type_decls
    |> List.find_opt (fun (d : type_decl) ->
           ExtractName.match_name crate pattern d.item_meta.name)
  in
  let find_trait name =
    let pattern = NameMatcher.parse_pattern name in
    TraitDecls.values crate.trait_decls
    |> List.find_opt (fun (d : trait_decl) ->
           ExtractName.match_name crate pattern d.item_meta.name)
  in
  let adapters =
    List.filter_map
      (fun (name, a) ->
        Option.map (fun (d : type_decl) -> (d.def_id, a)) (find_type name))
      [
        ("core::iter::adapters::zip::Zip", `Zip);
        ("core::iter::adapters::enumerate::Enumerate", `Enumerate);
        ("core::iter::adapters::filter::Filter", `Closure `Filter);
        ("core::iter::adapters::map::Map", `Closure `Map);
        ("core::iter::adapters::filter_map::FilterMap", `Closure `FilterMap);
        ("core::iter::adapters::inspect::Inspect", `Closure `Inspect);
        ("core::iter::adapters::take_while::TakeWhile", `Closure `TakeWhile);
        ("core::iter::adapters::map_while::MapWhile", `Closure `MapWhile);
        ("core::iter::adapters::skip_while::SkipWhile", `Closure `SkipWhile);
        ("core::iter::adapters::skip::Skip", `Skip);
        ("core::iter::adapters::take::Take", `Take);
        ("core::iter::adapters::rev::Rev", `Rev);
        ("core::iter::adapters::chain::Chain", `Chain);
        ("core::iter::adapters::flatten::Flatten", `Flatten);
        ("core::iter::adapters::flatten::FlatMap", `Closure `FlatMap);
        ("core::iter::sources::from_fn::FromFn", `FromFn);
      ]
  in
  match
    ( find_trait "core::iter::traits::iterator::Iterator",
      find_type "core::option::Option" )
  with
  | iterator, Some ({ kind = Enum variants; _ } as option_decl) ->
      let into_iterator =
        find_trait "core::iter::traits::collect::IntoIterator"
      in
      let double_ended =
        find_trait "core::iter::traits::double_ended::DoubleEndedIterator"
      in
      let fn_mut = find_trait "core::ops::function::FnMut" in
      let option_variant name =
        VariantId.of_int
          (Option.get
             (List.find_index
                (fun (v : variant) -> v.variant_name = name)
                variants))
      in
      let none, some = (option_variant "None", option_variant "Some") in
      let as_option (ty : ty) : type_decl_ref option =
        match ty with
        | TAdt ({ id; builtin = None; _ } as r) when id = option_decl.def_id ->
            Some r
        | _ -> None
      in
      let option_arg (r : type_decl_ref) =
        match r.generics.types with
        | [ ty ] -> ty
        | _ -> raise Unsupported
      in
      let adapter (ty : ty) =
        match ty with
        | TAdt { id; builtin = None; _ } -> List.assoc_opt id adapters
        | _ -> None
      in
      let type_args (ty : ty) =
        match ty with
        | TAdt r -> r.generics.types
        | _ -> []
      in
      (* A type which gives access to a mutable borrow. The iterators of the
         library are opaque: some of them hold borrows which their parameters
         don't show. *)
      let mut_iterators =
        List.filter_map
          (fun name ->
            Option.map (fun (d : type_decl) -> d.def_id) (find_type name))
          [
            "core::slice::iter::IterMut";
            "core::slice::iter::ChunksMut";
            "core::slice::iter::ChunksExactMut";
            "core::slice::iter::ChunkByMut";
            "core::option::IterMut";
            "std::collections::hash::map::IterMut";
            "std::collections::hash::map::ValuesMut";
            "hashbrown::map::IterMut";
            "hashbrown::map::ValuesMut";
            "alloc::vec::drain::Drain";
          ]
      in
      let has_mut_borrow (ty : ty) : bool =
        let visitor =
          object (self)
            inherit [_] iter_ty as super

            method! visit_TRef env r ty kind =
              if kind = RMut then raise Found;
              super#visit_TRef env r ty kind

            method! visit_type_decl_ref env (r : type_decl_ref) =
              if List.mem r.id mut_iterators then raise Found;
              (match TypeDecls.find_opt r.id crate.type_decls with
              | Some { src = ClosureType _; kind = Struct fields; _ } ->
                  List.iter (fun f -> self#visit_ty env f.field_ty) fields
              | _ -> ());
              super#visit_type_decl_ref env r
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      (* Does the type contain a closure which changes what it captured? For
         iterators with random access, how often [Zip] calls such a closure
         depends on the implementation: we must not split it. *)
      let has_effects (ty : ty) : bool =
        let visitor =
          object
            inherit [_] iter_ty as super

            method! visit_type_decl_ref env (r : type_decl_ref) =
              (match TypeDecls.find_opt r.id crate.type_decls with
              | Some { src = ClosureType _; _ } when has_mut_borrow (TAdt r) ->
                  raise Found
              | _ -> ());
              super#visit_type_decl_ref env r
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      (* The library has models for the other cases *)
      let rec wanted (ty : ty) : bool =
        match (adapter ty, type_args ty) with
        | Some (`Zip | `Chain), a :: b :: _ ->
            (adapter ty = Some `Chain && has_mut_borrow ty)
            || wanted_arg a || wanted_arg b
            (* {!split_iterators} handles the simple ones *)
            || adapter ty = Some `Zip
               && has_mut_borrow b
               && (match adapter a with
               | None | Some (`Zip | `Enumerate) -> false
               | Some _ -> true)
        | Some `Enumerate, a :: _ -> wanted_arg a
        (* {!inline_closures} already looked at these *)
        | Some (`Closure `Map), a :: _ -> has_mut_borrow a
        | Some _, _ -> has_mut_borrow ty
        | None, _ -> false
      and wanted_arg ty = adapter ty <> None && wanted ty in
      let method_name (d : trait_decl) id =
        Option.map
          (fun (m : trait_method binder) -> m.binder_value.name)
          (TraitMethodId.Map.find_opt id d.methods)
      in
      let method_of (d : trait_decl option) (f : fn_ptr) :
          (string * trait_ref_kind option) option =
        Option.bind d @@ fun d ->
        let name impl id = Option.map (fun n -> (n, impl)) (method_name d id) in
        match f.kind with
        | TraitMethod (tr, id) when tr.trait_decl_ref.id = d.def_id ->
            name (Some tr.kind) id
        | TraitMethod _ -> None
        | Fun id -> (
            match FunDecls.find_opt id crate.fun_decls with
            | Some { src = TraitDefaultFun (tr, id); _ } when tr.id = d.def_id
              -> name None id
            | Some ({ src = TraitImplFun (impl, tr, id, _); _ } as decl)
              when tr.id = d.def_id ->
                let subst =
                  Charon.Substitute.make_subst_from_generics decl.generics
                    f.generics Self
                in
                name
                  (Some
                     (TraitImpl
                        {
                          impl with
                          generics =
                            Charon.Substitute.generic_args_substitute subst
                              impl.generics;
                        }))
                  id
            | _ -> None)
      in
      let refs_of (d : trait_decl option) (kind : trait_ref_kind) :
          trait_ref list =
        match (d, kind) with
        | Some d, TraitImpl r ->
            List.filter_map
              (fun (tr : poly_trait_ref) ->
                if tr.binder_value.trait_decl_ref.id = d.def_id then
                  Some tr.binder_value
                else None)
              r.generics.trait_refs
        | _ -> raise Unsupported
      in
      let ref_of d kind i = unwrap (List.nth_opt (refs_of d kind) i) in
      let same_trait (d : trait_decl option) (tr : trait_ref) =
        match d with
        | Some d -> tr.trait_decl_ref.id = d.def_id
        | None -> false
      in
      let from_fn =
        let pattern =
          NameMatcher.parse_pattern "core::iter::sources::from_fn::from_fn"
        in
        fun (f : fn_ptr) ->
          match f.kind with
          | Fun id -> (
              match FunDecls.find_opt id crate.fun_decls with
              | Some d -> ExtractName.match_name crate pattern d.item_meta.name
              | None -> false)
          | _ -> false
      in
      let is_identity_into_iter : fn_ptr -> bool =
        let pattern =
          NameMatcher.parse_pattern
            "core::iter::traits::collect::{core::iter::traits::collect::IntoIterator<@I, \
             @Item, @I>}::into_iter"
        in
        fun f ->
          match f.kind with
          | TraitMethod _ -> false
          | Fun id -> (
              match FunDecls.find_opt id crate.fun_decls with
              | Some d -> ExtractName.match_name crate pattern d.item_meta.name
              | None -> false)
      in
      let result_decl = find_type "core::result::Result" in
      (* The functions on options and results that call a closure: the variant for
         which they call it, and with what; what they do with its output; what
         they return for the other variant.

         The library has models for some of them if the closure only writes to
         its argument. *)
      let functions =
        let find (owner, name, modeled, spec) =
          let pattern = NameMatcher.parse_pattern (owner ^ name) in
          FunDecls.values crate.fun_decls
          |> List.filter_map (fun (d : fun_decl) ->
                 if ExtractName.match_name crate pattern d.item_meta.name then
                   Some (d.def_id, (modeled, spec))
                 else None)
        in
        let option = "core::option::{core::option::Option<@T>}::" in
        let result = "core::result::{core::result::Result<@T, @E>}::" in
        List.concat_map find
          [
            (option, "map_or", true, ("Some", `Payload, `Same, `Default));
            (option, "map_or_else", false, ("Some", `Payload, `Same, `Call));
            (option, "is_some_and", true, ("Some", `Payload, `Same, `Bool false));
            (option, "is_none_or", true, ("Some", `Payload, `Same, `Bool true));
            (option, "unwrap_or_else", false, ("None", `Nothing, `Same, `Payload));
            (option, "or_else", false, ("None", `Nothing, `Same, `Build "Some"));
            ( option,
              "ok_or_else",
              true,
              ("None", `Nothing, `Build "Err", `Build "Ok") );
            (option, "inspect", false, ("Some", `Borrow, `Keep, `Build "None"));
            (option, "filter", true, ("Some", `Borrow, `KeepIf, `Build "None"));
            ( option,
              "get_or_insert_with",
              false,
              ("None", `Nothing, `Insert, `Payload) );
            (result, "map", false, ("Ok", `Payload, `Build "Ok", `Build "Err"));
            ( result,
              "map_err",
              false,
              ("Err", `Payload, `Build "Err", `Build "Ok") );
            (result, "and_then", false, ("Ok", `Payload, `Same, `Build "Err"));
            (result, "or_else", false, ("Err", `Payload, `Same, `Build "Ok"));
            ( result,
              "unwrap_or_else",
              false,
              ("Err", `Payload, `Same, `Payload) );
            (result, "is_ok_and", true, ("Ok", `Payload, `Same, `Bool false));
            (result, "is_err_and", false, ("Err", `Payload, `Same, `Bool false));
            (result, "map_or", false, ("Ok", `Payload, `Same, `Default));
            (result, "map_or_else", false, ("Ok", `Payload, `Same, `Call));
            (result, "inspect", false, ("Ok", `Borrow, `Keep, `Build "Err"));
            (result, "inspect_err", false, ("Err", `Borrow, `Keep, `Build "Ok"));
          ]
      in
      let has_function (b : expr_body) =
        let visitor =
          object
            inherit [_] iter_statement as super

            method! visit_fn_ptr env f =
              (match f.kind with
              | Fun id when List.mem_assoc id functions -> raise Found
              | _ -> ());
              super#visit_fn_ptr env f
          end
        in
        try
          visitor#visit_block () b.body;
          false
        with Found -> true
      in
      (* The closures that we call *)
      let called = ref TypeDeclId.TreeSet.empty in
      let declared = ref FunDeclId.TreeMap.empty in
      let callees = ref FunDeclId.TreeMap.empty in

      let update_body (caller : fun_decl_id) (body : expr_body) :
          expr_body option =
        let num_regions = ref body.bound_body_regions in
        let fresh_region () : region =
          let r = RBody (RegionId.of_int !num_regions) in
          incr num_regions;
          r
        in
        let extra = ref [] in
        let num_locals = ref (List.length body.locals.locals) in
        let fresh_local span ?(name = None) local_ty : place =
          let index = LocalId.of_int !num_locals in
          incr num_locals;
          extra :=
            {
              index;
              local_ty;
              name;
              span;
              is_mutable = true;
              borrowck_constraints = [];
              drop_flag_for = None;
            }
            :: !extra;
          { kind = PlaceLocal index; ty = local_ty }
        in
        let used = ref FunDeclId.TreeSet.empty in
        let trait_method (d : trait_decl option) name (tr : trait_ref) : fn_ptr
            =
          let d = unwrap d in
          let id =
            unwrap
              (TraitMethodId.Map.bindings d.methods
              |> List.find_map (fun (id, (m : trait_method binder)) ->
                     if m.binder_value.name = name then Some id else None))
          in
          let regions (bound : fun_decl_ref binder) : generic_args =
            require (bound.binder_params.types = []);
            {
              empty_generic_args with
              regions =
                List.map (fun _ -> fresh_region ()) bound.binder_params.regions;
            }
          in
          match tr.kind with
          | TraitImpl r ->
              let impl = unwrap (TraitImpls.find_opt r.id crate.trait_impls) in
              let bound = unwrap (TraitMethodId.Map.find_opt id impl.methods) in
              (match
                 declare_missing_method crate option_decl impl id name bound
               with
              | `Declared -> ()
              | `New decl ->
                  declared := FunDeclId.TreeMap.add decl.def_id decl !declared
              | `Unsupported -> raise Unsupported);
              let f =
                unwrap
                  (Charon.Substitute.lookup_and_subst_trait_impl_method impl id
                     r.generics (regions bound))
              in
              used := FunDeclId.TreeSet.add f.id !used;
              { kind = Fun f.id; generics = f.generics }
          | _ -> raise Unsupported
        in

        let place_id (p : place) =
          match p.kind with
          | PlaceLocal id -> id
          | _ -> raise Unsupported
        in
        (* The number of times a local is used *)
        let uses =
          let m = ref LocalId.Map.empty in
          let visitor =
            object
              inherit [_] iter_statement
              method! visit_StorageLive _ _ = ()
              method! visit_StorageDead _ _ = ()
              method! visit_Borrowck _ _ = ()

              method! visit_local_id _ id =
                m :=
                  LocalId.Map.update id
                    (fun n -> Some (Option.value n ~default:0 + 1))
                    !m
            end
          in
          visitor#visit_block () body.body;
          fun id -> Option.value (LocalId.Map.find_opt id !m) ~default:0
        in

        let mk (st : statement) kind = { st with kind; comments_before = [] } in
        let block (st : statement) statements : block =
          { span = st.span; block_id = BlockId.zero; statements }
        in
        let assign (st : statement) x rv = mk st (Assign (x, rv)) in
        let set (st : statement) x op = assign st x (Use (op, NoRetag)) in
        let dead (st : statement) p = mk st (StorageDead (place_id p)) in
        let usize n : operand =
          Constant
            {
              kind = CInteger (UnsignedInteger (Usize, Z.of_int n));
              ty = mk_usize_ty;
            }
        in
        let tuple_ty types : type_decl_ref =
          match mk_tuple_ty types with
          | TAdt r -> r
          | _ -> raise Unsupported
        in
        let tuple (st : statement) (dest : place) args =
          match dest.ty with
          | TAdt ({ builtin = Some TTuple; _ } as r) ->
              assign st dest (Aggregate (AggregatedAdt (r, None, None), args))
          | _ -> raise Unsupported
        in
        let borrow (st : statement) (p : place) kind : statement * place =
          let mut = if kind = BShared then RShared else RMut in
          let r = fresh_local st.span (TRef (fresh_region (), p.ty, mut)) in
          (assign st r (RvRef (p, kind, Constant mk_unit_const)), r)
        in
        (* [if c { a } else { b }] *)
        let ite (st : statement) (c : operand) a b =
          let case b : constant_expr =
            { kind = CBool b; ty = TScalar TBool }
          in
          mk st
            (Switch
               ( {
                   scrutinee = SwitchValue c;
                   branches =
                     [
                       (case false, BranchId.of_int 0);
                       (case true, BranchId.of_int 1);
                     ];
                   fallback = None;
                 },
                 [ block st b; block st a ] ))
        in
        (* [match o { None => none, Some => () }] *)
        let match_none (st : statement) (o : place) none_case =
          let r = unwrap (as_option o.ty) in
          let case v : constant_expr =
            { kind = CDiscriminant (r, v); ty = o.ty }
          in
          mk st
            (Switch
               ( {
                   scrutinee = SwitchDiscriminant o;
                   branches =
                     [
                       (case none, BranchId.of_int 0);
                       (case some, BranchId.of_int 1);
                     ];
                   fallback = None;
                 },
                 [ block st none_case; block st [] ] ))
        in
        let some_field (o : place) : place =
          {
            kind = PlaceProjection (o, Field (Some some, FieldId.zero));
            ty = option_arg (unwrap (as_option o.ty));
          }
        in
        (* Unwrap an option, and leave if there is nothing in it *)
        let unwrap_option (st : statement) (o : place) none_case : statement list * place =
          let field = some_field o in
          let x = fresh_local st.span field.ty in
          ([ match_none st o none_case; set st x (Move field); dead st o ], x)
        in
        let continue (st : statement) = mk st (Continue 0) in

        (* Put statements inside of another loop. The new loop replaces the old
           one for [continue], but [break] leaves both. *)
        let shift (sts : statement list) : statement list =
          let visitor =
            object
              inherit [_] map_statement as super
              method! visit_Loop depth b = super#visit_Loop (depth + 1) b

              method! visit_Break depth i =
                Break (if i >= depth then i + 1 else i)

              method! visit_Continue depth i =
                Continue (if i > depth then i + 1 else i)
            end
          in
          List.map (visitor#visit_statement 0) sts
        in

        (* Call a closure with some arguments *)
        let call_closure (st : statement) (call : call) unwind (f : place) (user : fn_ptr)
            (args : operand list) (args_ty : ty list) :
            statement list * place =
          let closure_ref =
            match f.ty with
            | TAdt r -> r
            | _ -> raise Unsupported
          in
          let decl =
            unwrap (TypeDecls.find_opt closure_ref.id crate.type_decls)
          in
          let info =
            match decl.src with
            | ClosureType info -> info
            | _ -> raise Unsupported
          in
          let callee =
            unwrap (FunDecls.find_opt info.closure_body.id crate.fun_decls)
          in
          let generics =
            closure_body_args user decl closure_ref info callee
          in
          let regions =
            List.mapi
              (fun i _ ->
                match List.nth_opt generics.regions i with
                | Some ((RBody _ | RStatic | RVar (Free _)) as r) -> r
                | _ -> fresh_region ())
              callee.generics.regions
          in
          let generics = { generics with regions } in
          let out_ty =
            Charon.Substitute.ty_substitute
              (Charon.Substitute.make_subst_from_generics callee.generics
                 generics Self)
              callee.signature.output
          in
          let borrowed kind =
            let sr, r = borrow st f kind in
            ([ sr ], r, [ dead st r ])
          in
          let sr, r, dead_r =
            match callee.signature.inputs with
            | TRef (_, _, RMut) :: _ -> borrowed BMut
            | TRef (_, _, RShared) :: _ -> borrowed BShared
            | _ -> ([], f, [])
          in
          called := TypeDeclId.TreeSet.add decl.def_id !called;
          let packed = fresh_local st.span (TAdt (tuple_ty args_ty)) in
          let out = fresh_local st.span out_ty in
          ( (tuple st packed args :: sr)
            @ [
                mk st
                  (Call
                     ( {
                         call with
                         func =
                           FnOpRegular { kind = Fun callee.def_id; generics };
                         args = [ Move r; Move packed ];
                       },
                       out,
                       unwind ));
              ]
            @ dead_r
            @ [ dead st packed ],
            out )
        in

        let operand_ty (op : operand) =
          match op with
          | Copy (p, _) | Move p | Read p -> p.ty
          | Constant c -> c.ty
        in
        let names =
          [
            (`Zip, "zip");
            (`Enumerate, "enumerate");
            (`Skip, "skip");
            (`Take, "take");
            (`Chain, "chain");
            (`Flatten, "flatten");
            (`Rev, "rev");
            (`Closure `Filter, "filter");
            (`Closure `Map, "map");
            (`Closure `FilterMap, "filter_map");
            (`Closure `Inspect, "inspect");
            (`Closure `TakeWhile, "take_while");
            (`Closure `MapWhile, "map_while");
            (`Closure `SkipWhile, "skip_while");
            (`Closure `FlatMap, "flat_map");
          ]
        in

        (* The loops over an iterator.

           [ss]: the statements before the loop, which contain the creation of
           the iterator, and those we replace them with.
           [tr]: the implementation of [Iterator]. *)
        let user_of (tr : trait_ref) : fn_ptr =
          {
            kind = Fun caller;
            generics =
              {
                empty_generic_args with
                trait_refs =
                  [ { binder_regions = []; outlives = []; binder_value = tr } ];
              };
          }
        in
        let transform (ss : (statement * statement list option ref) list)
            (closures : local_id list ref) (removed : local_id list ref)
            (st : statement) (call : call) unwind (iter : place)
            (tr : trait_ref_kind) ~(none : statement list)
            ~(sink : place -> statement list) : statement list =
          (* The only assignment of a local *)
          let find id =
            match
              List.filter
                (fun ((st : statement), _) ->
                  match st.kind with
                  | Assign ({ kind = PlaceLocal id'; _ }, _)
                  | Call (_, { kind = PlaceLocal id'; _ }, _) -> id = id'
                  | _ -> false)
                ss
            with
            | [ (st, r) ] -> (st, r)
            | _ -> raise Unsupported
          in
          let closure (op : operand) : place =
            match op with
            | Move ({ kind = PlaceLocal id; _ } as p) ->
                require (uses id = 2);
                (match ((fst (find id) : statement)).kind with
                | Assign (_, Aggregate (AggregatedAdt (_, None, None), _)) -> ()
                | _ -> raise Unsupported);
                closures := id :: !closures;
                p
            | _ -> raise Unsupported
          in
          (* Return the parts, and the statements to put where the iterator is
             moved into an adapter *)
          let rec build (at : statement) (op : operand) (tr : trait_ref_kind) =
            let leaf () =
              let x = fresh_local at.span (operand_ty op) in
              (`Leaf (x, tr, "next"), [ set at x op ])
            in
            let saved = (!closures, !removed) in
            try unfold op tr ~leaf
            with Unsupported when not (has_mut_borrow (operand_ty op)) ->
              (* For instance the result of a function: the library has models
                 of the iterators without mutable borrows *)
              closures := fst saved;
              removed := snd saved;
              leaf ()
          and unfold (op : operand) (tr : trait_ref_kind) ~leaf =
            match (op, adapter (operand_ty op)) with
            | _, None -> leaf ()
            | Move { kind = PlaceLocal id; ty }, Some kind ->
                require (uses id = 2);
                let def, replaced = find id in
                removed := id :: !removed;
                let sub i = (ref_of iterator tr i).kind in
                (* The other iterator of [zip] and [chain] *)
                let other (f : fn_ptr) y =
                  let into =
                    match
                      List.filter_map
                        (fun (tr : poly_trait_ref) ->
                          if same_trait into_iterator tr.binder_value then
                            Some tr.binder_value
                          else None)
                        f.generics.trait_refs
                    with
                    | [ into ] -> into
                    | _ -> raise Unsupported
                  in
                  let f = trait_method into_iterator "into_iter" into in
                  if is_identity_into_iter f then build def y (sub 1)
                  else
                    let out_ty =
                      match into.trait_decl_ref.generics.types with
                      | [ _; _; out ] -> out
                      | _ -> raise Unsupported
                    in
                    let b = fresh_local def.span out_ty in
                    let call =
                      { call with func = FnOpRegular f; args = [ y ] }
                    in
                    ( `Leaf (b, sub 1, "next"),
                      [ mk def (Call (call, b, unwind)) ] )
                in
                let it, sts =
                  match def.kind with
                  | Assign (_, Use ((Move _ as op), _)) -> build def op tr
                  | Call ({ func = FnOpRegular f; args = [ op ]; _ }, _, _)
                    when is_identity_into_iter f -> build def op tr
                  | Call ({ func = FnOpRegular f; args = [ g ]; _ }, _, _)
                    when kind = `FromFn && from_fn f ->
                      (`FromFn (closure g, ref_of fn_mut tr 0), [])
                  | Call ({ func = FnOpRegular f; args = a :: args; _ }, _, _)
                    -> (
                      (match method_of iterator f with
                      | Some (name, None) ->
                          require (List.assoc_opt kind names = Some name)
                      | _ -> raise Unsupported);
                      let counter init =
                        let n = fresh_local def.span mk_usize_ty in
                        (n, set def n init)
                      in
                      match (kind, args) with
                      | `Zip, [ b ] ->
                          require
                            (not
                               (List.exists
                                  (fun op -> has_effects (operand_ty op))
                                  [ a; b ]));
                          let a, sa = build def a (sub 0) in
                          let b, sb = other f b in
                          (`Zip (a, b, ty), sa @ sb)
                      | `Chain, [ b ] ->
                          let a, sa = build def a (sub 0) in
                          let b, sb = other f b in
                          (`Chain (a, b), sa @ sb)
                      | `Enumerate, [] ->
                          let a, sa = build def a (sub 0) in
                          let n, sn = counter (usize 0) in
                          (`Enumerate (a, n), sa @ [ sn ])
                      | `Skip, [ n ] ->
                          let a, sa = build def a (sub 0) in
                          let n, sn = counter n in
                          (`Skip (a, n), sa @ [ sn ])
                      | `Take, [ n ] ->
                          let a, sa = build def a (sub 0) in
                          let n, sn = counter n in
                          (`Take (a, n), sa @ [ sn ])
                      | `Rev, [] -> (
                          let back = (ref_of double_ended tr 0).kind in
                          match build def a back with
                          | `Leaf (a, tr, _), sa ->
                              (`Leaf (a, tr, "next_back"), sa)
                          | _ -> raise Unsupported)
                      | `Flatten, [] ->
                          let a, sa = build def a (sub 0) in
                          (`Flatten (a, ref_of into_iterator tr 0), sa)
                      | `Closure c, [ g ] -> (
                          let a, sa = build def a (sub 0) in
                          let g = closure g in
                          let tg = ref_of fn_mut tr 0 in
                          match c with
                          | `FlatMap ->
                              ( `Flatten
                                  ( `Closure (`Map, a, g, tg, None),
                                    ref_of into_iterator tr 0 ),
                                sa )
                          | `SkipWhile ->
                              let flag =
                                fresh_local def.span (TScalar TBool)
                              in
                              let no : constant_expr =
                                { kind = CBool false; ty = flag.ty }
                              in
                              ( `Closure (c, a, g, tg, Some flag),
                                sa @ [ set def flag (Constant no) ] )
                          | _ -> (`Closure (c, a, g, tg, None), sa))
                      | _ -> raise Unsupported)
                  | _ -> raise Unsupported
                in
                replaced := Some sts;
                (it, [])
            | _ -> raise Unsupported
          in

          let binop (st : statement) (x : place) op a b = assign st x (BinaryOp (op, a, b)) in
          let is_zero (st : statement) (n : place) =
            let b = fresh_local st.span (TScalar TBool) in
            (binop st b Eq (Read n) (usize 0), b)
          in
          let decrement (st : statement) (n : place) =
            binop st n (Sub OPanic) (Read n) (usize 1)
          in
          let call_method (d : trait_decl option) name (tr : trait_ref_kind) args out =
            let tr : trait_ref =
              {
                kind = tr;
                trait_decl_ref =
                  {
                    id = (unwrap (d : trait_decl option)).def_id;
                    generics = empty_generic_args;
                  };
              }
            in
            let f = trait_method d name tr in
            mk st (Call ({ call with func = FnOpRegular f; args }, out, unwind))
          in
          let item_ty_of (tr : trait_ref_kind) : ty =
            match tr with
            | TraitImpl r -> (
                let impl =
                  unwrap (TraitImpls.find_opt r.id crate.trait_impls)
                in
                let subst =
                  Charon.Substitute.make_subst_from_generics impl.generics
                    r.generics Self
                in
                match impl.impl_trait.generics.types with
                | [ _; item ] -> Charon.Substitute.ty_substitute subst item
                | _ -> raise Unsupported)
            | _ -> raise Unsupported
          in

          (* What an adapter does to an item, if it gives one item for each item
             that it gets *)
          let apply adapter (x : place) ~none : statement list * place =
            match adapter with
            | `Enumerate (_, (n : place)) ->
                let i = fresh_local st.span mk_usize_ty in
                let y =
                  fresh_local st.span (TAdt (tuple_ty [ mk_usize_ty; x.ty ]))
                in
                ( [
                    set st i (Read n);
                    binop st n (Add OPanic) (Read n) (usize 1);
                    tuple st y [ Move i; Move x ];
                    dead st x;
                  ],
                  y )
            | `Take (_, n) -> ([ decrement st n ], x)
            | `Closure (c, _, f, tf, _) -> (
                let call_on op ty = call_closure st call unwind f (user_of tf) [ op ] [ ty ] in
                let on_borrow () =
                  let sr, r = borrow st x BShared in
                  let sts, out = call_on (Move r) r.ty in
                  ((sr :: sts) @ [ dead st r ], out)
                in
                match c with
                | `Map ->
                    let sts, y = call_on (Move x) x.ty in
                    (sts @ [ dead st x ], y)
                | `MapWhile ->
                    let sts, o = call_on (Move x) x.ty in
                    let su, y = unwrap_option st o none in
                    (sts @ [ dead st x ] @ su, y)
                | `Inspect ->
                    let sts, u = on_borrow () in
                    (sts @ [ dead st u ], x)
                | `TakeWhile ->
                    let sts, b = on_borrow () in
                    (sts @ [ ite st (Move b) [] (dead st x :: none) ], x)
                | _ -> raise Unsupported)
            | _ -> raise Unsupported
          in
          let before_take n ~none =
            let sz, z = is_zero st n in
            [ sz; ite st (Move z) none [] ]
          in

          (* Get one item *)
          let rec pull it ~none : statement list * place =
            match it with
            | `Leaf ((it : place), tr, name) ->
                let d =
                  if name = "next" then iterator else double_ended
                in
                let item_ty = item_ty_of tr in
                let sr, r = borrow st it BMut in
                let o =
                  fresh_local st.span
                    (TAdt
                       {
                         id = option_decl.def_id;
                         generics =
                           { empty_generic_args with types = [ item_ty ] };
                         builtin = None;
                       })
                in
                let su, x = unwrap_option st o none in
                ([ sr; call_method d name tr [ Move r ] o; dead st r ] @ su, x)
            | `FromFn (f, tf) ->
                let sts, o = call_closure st call unwind f (user_of tf) [] [] in
                let su, x = unwrap_option st o none in
                (sts @ su, x)
            | `Zip (a, b, ty) ->
                let sa, a = pull a ~none in
                let sb, b = pull b ~none in
                zip a b ty (sa @ sb)
            | `Take (a, n) ->
                let sa, x = pull a ~none in
                let sts, x = apply it x ~none in
                (before_take n ~none @ sa @ sts, x)
            | `Enumerate (a, _)
            | `Closure ((`Map | `Inspect | `TakeWhile | `MapWhile), a, _, _, _)
              ->
                let sa, x = pull a ~none in
                let sts, x = apply it x ~none in
                (sa @ sts, x)
            | _ -> raise Unsupported
          and zip (a : place) (b : place) _ sts =
            let x = fresh_local st.span (TAdt (tuple_ty [ a.ty; b.ty ])) in
            (sts @ [ tuple st x [ Move a; Move b ]; dead st a; dead st b ], x)
          in

          (* The loops.

             [none], [sink] and the result replace one loop: the depth of the
             jumps is the same as in the original loop.
             [pre]: statements to run before we ask for an item *)
          let rec gen it ~pre ~none ~(sink : place -> statement list) :
              statement list =
            let loop sts = [ mk st (Loop (block st sts)) ] in
            match it with
            | `Leaf _ | `FromFn _ ->
                let sts, x = pull it ~none in
                loop (pre @ sts @ sink x)
            | `Zip (a, b, ty) ->
                gen a ~pre ~none ~sink:(fun x ->
                    let sb, y = pull b ~none:(dead st x :: none) in
                    let sts, x = zip x y ty sb in
                    sts @ sink x)
            | `Take (a, n) ->
                gen a
                  ~pre:(pre @ before_take n ~none)
                  ~none
                  ~sink:(fun x ->
                    let sts, x = apply it x ~none in
                    sts @ sink x)
            | `Enumerate (a, _)
            | `Closure ((`Map | `Inspect | `TakeWhile | `MapWhile), a, _, _, _)
              ->
                gen a ~pre ~none ~sink:(fun x ->
                    let sts, x = apply it x ~none in
                    sts @ sink x)
            | `Skip (a, n) ->
                gen a ~pre ~none ~sink:(fun x ->
                    let sz, z = is_zero st n in
                    [
                      sz;
                      ite st (Move z) []
                        [ decrement st n; dead st x; continue st ];
                    ]
                    @ sink x)
            | `Closure (c, a, f, tf, flag) ->
                gen a ~pre ~none ~sink:(fun x ->
                    let on_borrow () =
                      let sr, r = borrow st x BShared in
                      let sts, out =
                        call_closure st call unwind f (user_of tf) [ Move r ] [ r.ty ]
                      in
                      ((sr :: sts) @ [ dead st r ], out)
                    in
                    let retry = [ dead st x; continue st ] in
                    match (c, flag) with
                    | `Filter, _ ->
                        let sts, b = on_borrow () in
                        sts @ [ ite st (Move b) [] retry ] @ sink x
                    | `FilterMap, _ ->
                        let sts, o =
                          call_closure st call unwind f (user_of tf) [ Move x ] [ x.ty ]
                        in
                        let su, y = unwrap_option st o [ continue st ] in
                        sts @ [ dead st x ] @ su @ sink y
                    | `SkipWhile, Some (flag : place) ->
                        let sts, b = on_borrow () in
                        let yes : constant_expr =
                          { kind = CBool true; ty = flag.ty }
                        in
                        [
                          ite st (Read flag) []
                            (sts
                            @ [
                                ite st (Move b) retry [];
                                set st flag (Constant yes);
                              ]);
                        ]
                        @ sink x
                    | _ -> raise Unsupported)
            | `Flatten (a, (into : trait_ref)) ->
                gen a ~pre ~none ~sink:(fun x -> flatten x into ~pre ~sink)
            | `Chain (a, b) ->
                let stop = [ mk st (Break 0) ] in
                let pre = shift pre in
                let sink x = shift (sink x) in
                loop
                  (gen a ~pre ~none:stop ~sink
                  @ gen b ~pre ~none:(shift none) ~sink
                  @ stop)
          and flatten (x : place) (into : trait_ref) ~pre ~sink :
              statement list =
            let of_ref =
              match x.ty with
              | TRef (_, ty, kind) when as_option ty <> None -> Some (ty, kind)
              | _ -> None
            in
            match of_ref with
            | Some (ty, kind) ->
                let o : place = { kind = PlaceProjection (x, Deref); ty } in
                let sy, y =
                  borrow st (some_field o)
                    (if kind = RMut then BMut else BShared)
                in
                [ match_none st o [ dead st x; continue st ]; sy; dead st x ]
                @ sink y
            | None when as_option x.ty <> None ->
                let su, y = unwrap_option st x [ continue st ] in
                su @ sink y
            | None ->
                let f = trait_method into_iterator "into_iter" into in
                let sts, inner, tr =
                  if is_identity_into_iter f then
                    ([], x, (ref_of iterator into.kind 0).kind)
                  else
                    let r =
                      match into.kind with
                      | TraitImpl r -> r
                      | _ -> raise Unsupported
                    in
                    let impl =
                      unwrap (TraitImpls.find_opt r.id crate.trait_impls)
                    in
                    let subst =
                      Charon.Substitute.make_subst_from_generics impl.generics
                        r.generics Self
                    in
                    let out_ty =
                      match impl.impl_trait.generics.types with
                      | [ _; _; out ] ->
                          Charon.Substitute.ty_substitute subst out
                      | _ -> raise Unsupported
                    in
                    let tr =
                      unwrap
                        (List.find_map
                           (fun (tr : poly_trait_ref) ->
                             if same_trait iterator tr.binder_value then
                               Some
                                 (Charon.Substitute.trait_ref_substitute subst
                                    tr.binder_value)
                             else None)
                           impl.implied_trait_refs)
                    in
                    let inner = fresh_local st.span out_ty in
                    ( [
                        mk st
                          (Call
                             ( {
                                 call with
                                 func = FnOpRegular f;
                                 args = [ Move x ];
                               },
                               inner,
                               unwind ));
                        dead st x;
                      ],
                      inner,
                      tr.kind )
                in
                require (adapter inner.ty = None);
                sts
                @ gen
                    (`Leaf (inner, tr, "next"))
                    ~pre:(shift pre)
                    ~none:[ mk st (Break 0) ]
                    ~sink:(fun y -> shift (sink y))
                @ [ dead st inner; continue st ]
          in
          let it, sts = build st (Move iter) tr in
          require (sts = []);
          gen it ~pre:[] ~none ~sink
        in

        (* Replace a call to one of the [functions].

           [before]: the statements before, in reverse order *)
        let unfold_function closures (before : statement list) (st : statement)
            (call : call) unwind (f : fn_ptr) (dest : place) (modeled, spec) :
            statement list =
          let on, arg_kind, on_output, other = spec in
          (* The closures must be created in the same block *)
          let closure (op : operand) : place * bool =
            match op with
            | Move ({ kind = PlaceLocal id; _ } as p) -> (
                require (uses id = 2);
                let created =
                  List.filter_map
                    (fun (st : statement) ->
                      match st.kind with
                      | Assign
                          ( { kind = PlaceLocal id'; _ },
                            Aggregate (AggregatedAdt (r, None, None), _) )
                        when id = id' -> Some r
                      | _ -> None)
                    before
                in
                match created with
                | [ r ] ->
                    let decl =
                      unwrap (TypeDecls.find_opt r.id crate.type_decls)
                    in
                    let info =
                      match decl.src with
                      | ClosureType info -> info
                      | _ -> raise Unsupported
                    in
                    let callee =
                      unwrap
                        (FunDecls.find_opt info.closure_body.id crate.fun_decls)
                    in
                    let args =
                      match callee.signature.inputs with
                      | [ _; args ] -> args
                      | _ -> raise Unsupported
                    in
                    closures := id :: !closures;
                    ( p,
                      has_mut_borrow p.ty
                      || ((not modeled) && mentions_mut_borrow args) )
                | _ -> raise Unsupported)
            | _ -> raise Unsupported
          in
          let arg, default, g =
            match (call.args, other) with
            | [ arg; default; g ], `Default -> (arg, `Value default, closure g)
            | [ arg; default; g ], `Call ->
                (arg, `Closure (closure default), closure g)
            | [ arg; g ], _ -> (arg, `None, closure g)
            | _ -> raise Unsupported
          in
          (* The library has a model for the other cases *)
          require
            (snd g
            ||
            match default with
            | `Closure (_, needed) -> needed
            | _ -> false);
          let g = fst g in
          let x = fresh_local st.span (operand_ty arg) in
          let on_borrow = on_output = `Insert in
          let value : place =
            match x.ty with
            | TRef (_, ty, RMut) when on_borrow ->
                { kind = PlaceProjection (x, Deref); ty }
            | _ -> x
          in
          let variants_of (ty : ty) =
            match (ty, result_decl) with
            | TAdt ({ id; builtin = None; _ } as r), _
              when id = option_decl.def_id -> (r, option_decl)
            | TAdt ({ id; builtin = None; _ } as r), Some d when id = d.def_id
              -> (r, d)
            | _ -> raise Unsupported
          in
          let adt, adt_decl = variants_of value.ty in
          let variants (d : type_decl) =
            match d.kind with
            | Enum variants -> variants
            | _ -> raise Unsupported
          in
          let variant (d : type_decl) name =
            VariantId.of_int
              (unwrap
                 (List.find_index
                    (fun (v : variant) -> v.variant_name = name)
                    (variants d)))
          in
          let payload v : place option =
            match
              Charon.Substitute.type_decl_get_instantiated_field_types adt_decl
                (Some v) adt.generics
            with
            | [] -> None
            | [ ty ] ->
                Some
                  {
                    kind = PlaceProjection (value, Field (Some v, FieldId.zero));
                    ty;
                  }
            | _ -> raise Unsupported
          in
          let build name (args : operand list) =
            let r, d = variants_of dest.ty in
            assign st dest
              (Aggregate (AggregatedAdt (r, Some (variant d name), None), args))
          in
          let on = variant adt_decl on in
          let not_on =
            match
              List.filter
                (fun v -> v <> on)
                (List.mapi
                   (fun i _ -> VariantId.of_int i)
                   (variants adt_decl))
            with
            | [ v ] -> v
            | _ -> raise Unsupported
          in
          let user = f in
          let call_with (g : place) (p : place option) =
            let args, tys =
              match p with
              | None -> ([], [])
              | Some p -> ([ Move p ], [ p.ty ])
            in
            call_closure st call unwind g user args tys
          in
          let borrow_payload v =
            let sr, r =
              borrow st (unwrap (payload v)) (if on_borrow then BMut else BShared)
            in
            (sr, r)
          in
          let on_case =
            match arg_kind with
            | `Borrow -> (
                let sr, r = borrow_payload on in
                let sts, out = call_with g (Some r) in
                let sts = (sr :: sts) @ [ dead st r ] in
                match on_output with
                | `Keep -> sts @ [ dead st out; set st dest (Move x) ]
                | `KeepIf ->
                    sts
                    @ [
                        ite st (Move out)
                          [ set st dest (Move x) ]
                          [ build "None" [] ];
                      ]
                | _ -> raise Unsupported)
            | (`Payload | `Nothing) as kind -> (
                let sts, out =
                  call_with g
                    (if kind = `Nothing then None
                     else Some (unwrap (payload on)))
                in
                match on_output with
                | `Same -> sts @ [ set st dest (Move out) ]
                | `Build name -> sts @ [ build name [ Move out ] ]
                | `Insert ->
                    let sr, r = borrow_payload not_on in
                    sts
                    @ [
                        assign st value
                          (Aggregate
                             (AggregatedAdt (adt, Some not_on, None), [ Move out ]));
                        sr;
                        set st dest (Move r);
                      ]
                | _ -> raise Unsupported)
          in
          let other_case =
            let rest = payload not_on in
            match (other, default) with
            | `Default, `Value op -> [ set st dest op ]
            | `Call, `Closure (g, _) ->
                let sts, out = call_with g rest in
                sts @ [ set st dest (Move out) ]
            | `Bool b, _ ->
                [
                  set st dest (Constant { kind = CBool b; ty = TScalar TBool });
                ]
            | `Payload, _ when on_borrow ->
                let sr, r = borrow_payload not_on in
                [ sr; set st dest (Move r) ]
            | `Payload, _ -> [ set st dest (Move (unwrap rest)) ]
            | `Build name, _ ->
                [
                  build name (List.map (fun p -> Move p) (Option.to_list rest));
                ]
            | _ -> raise Unsupported
          in
          let case v : constant_expr =
            { kind = CDiscriminant (adt, v); ty = value.ty }
          in
          [
            set st x arg;
            mk st
              (Switch
                 ( {
                     scrutinee = SwitchDiscriminant value;
                     branches =
                       [
                         (case on, BranchId.of_int 0);
                         (case not_on, BranchId.of_int 1);
                       ];
                     fallback = None;
                   },
                   [ block st on_case; block st other_case ] ));
            dead st x;
          ]
        in

        let leaves (ss : statement list) =
          match List.rev ss with
          | { kind = Break _ | Return | Panic _; _ } :: _ -> true
          | _ -> false
        in
        (* If the first thing that a loop does is to call [next] on a local *)
        let find_next (b : block) =
          let rec go borrows (ss : statement list) =
            match ss with
            | { kind = StorageLive _ | StorageDead _ | Borrowck _; _ } :: ss ->
                go borrows ss
            | {
                kind =
                  Assign
                    ( { kind = PlaceLocal r; _ },
                      RvRef (p, (BMut | BTwoPhaseMut), _) );
                _;
              }
              :: ss
              when uses r = 2 -> (
                match p.kind with
                | PlaceLocal _ -> go ((r, p) :: borrows) ss
                | PlaceProjection ({ kind = PlaceLocal r'; _ }, Deref)
                  when List.mem_assoc r' borrows ->
                    go ((r, List.assoc r' borrows) :: borrows) ss
                | _ -> None)
            | ({
                 kind =
                   Call
                     ( ({
                          func = FnOpRegular f;
                          args = [ Move { kind = PlaceLocal r; _ } ];
                          _;
                        } as call),
                       ({ kind = PlaceLocal o; _ } as dest),
                       unwind );
                 _;
               } as st)
              :: ss
              when List.mem_assoc r borrows -> (
                match method_of iterator f with
                | Some ("next", Some tr) ->
                    let iter = List.assoc r borrows in
                    if wanted iter.ty then
                      Some
                        ( st,
                          call,
                          unwind,
                          iter,
                          tr,
                          (o, dest),
                          List.map fst borrows,
                          ss )
                    else None
                | _ -> None)
            | _ -> None
          in
          go [] b.statements
        in
        (* The statements after the call to [next], for each of its results *)
        let split_match (o : local_id) (ss : statement list) =
          let rec go between (ss : statement list) =
            match ss with
            | ({ kind = StorageDead id; _ } as st) :: ss when id <> o ->
                go (st :: between) ss
            | { kind = Borrowck _; _ } :: ss -> go between ss
            | {
                kind =
                  Switch
                    ( {
                        scrutinee =
                          SwitchDiscriminant { kind = PlaceLocal id; _ };
                        branches;
                        fallback;
                      },
                      blocks );
                _;
              }
              :: ss
              when id = o ->
                let case v : block =
                  let of_value =
                    List.find_map
                      (fun ((c : constant_expr), b) ->
                        match c.kind with
                        | CDiscriminant (_, v') when v = v' -> Some b
                        | CDiscriminant _ -> None
                        | _ -> raise Unsupported)
                      branches
                  in
                  let b =
                    match of_value with
                    | Some b -> b
                    | None -> unwrap fallback
                  in
                  unwrap (List.nth_opt blocks (BranchId.to_int b))
                in
                let between = List.rev between in
                let with_case v = between @ (case v).statements in
                if leaves (case none).statements then
                  (with_case none, with_case some @ ss)
                else (with_case none @ ss, with_case some @ ss)
            | _ -> raise Not_found
          in
          try go [] ss with Not_found -> (ss, ss)
        in

        let changed = ref false in
        let closures = ref [] in
        let removed = ref [] in
        let rec update_block (b : block) : block =
          { b with statements = go [] b.statements }
        and go before (ss : statement list) : statement list =
          match ss with
          | [] -> List.rev before
          | st :: ss -> (
              match st.kind with
              | Switch (data, bs) ->
                  let bs = List.map update_block bs in
                  go ({ st with kind = Switch (data, bs) } :: before) ss
              | Loop b -> (
                  let b = update_block b in
                  match find_next b with
                  | None -> go ({ st with kind = Loop b } :: before) ss
                  | Some
                      ( st',
                        call,
                        unwind,
                        iter,
                        tr,
                        (o, dest),
                        borrows,
                        after ) -> (
                      let saved =
                        ( !num_regions,
                          !num_locals,
                          !extra,
                          !used,
                          !closures,
                          !called )
                      in
                      let saved_removed = !removed in
                      try
                        let none_case, some_case = split_match o after in
                        let close ss =
                          match List.rev ss with
                          | {
                              kind =
                                Break _ | Continue _ | Return | Panic _;
                              _;
                            }
                            :: _ -> ss
                          | _ -> ss @ [ continue st' ]
                        in
                        let option_ref = unwrap (as_option dest.ty) in
                        let result v args =
                          assign st' dest
                            (Aggregate
                               (AggregatedAdt (option_ref, Some v, None), args))
                        in
                        let ss' =
                          List.map (fun st -> (st, ref None)) before
                        in
                        let loops =
                          transform ss' closures removed st' call unwind iter
                            tr
                            ~none:(result none [] :: close none_case)
                            ~sink:(fun x ->
                              result some [ Move x ] :: dead st' x
                              :: close some_case)
                        in
                        let before =
                          List.concat_map
                            (fun (st, r) ->
                              match !r with
                              | None -> [ st ]
                              | Some sts -> List.rev sts)
                            ss'
                        in
                        removed := borrows @ !removed;
                        changed := true;
                        go (List.rev_append loops before) ss
                      with Unsupported ->
                        let r, l, e, u, c, c' = saved in
                        called := c';
                        num_regions := r;
                        num_locals := l;
                        extra := e;
                        used := u;
                        closures := c;
                        removed := saved_removed;
                        go ({ st with kind = Loop b } :: before) ss))
              | Call
                  ( ({ func = FnOpRegular ({ kind = Fun id; _ } as f); _ } as
                     call),
                    dest,
                    unwind )
                when List.mem_assoc id functions -> (
                  let saved =
                    (!num_regions, !num_locals, !extra, !closures, !called)
                  in
                  try
                    let sts =
                      unfold_function closures before st call unwind f dest
                        (List.assoc id functions)
                    in
                    changed := true;
                    go (List.rev_append sts before) ss
                  with Unsupported ->
                    let r, l, e, c, c' = saved in
                    num_regions := r;
                    num_locals := l;
                    extra := e;
                    closures := c;
                    called := c';
                    go (st :: before) ss)
              | _ -> go (st :: before) ss)
        in
        let block = update_block body.body in
        if not !changed then None
        else
          (* The closures live longer *)
          let visitor =
            object (self)
              inherit [_] map_statement

              method! visit_block env b =
                {
                  b with
                  statements =
                    List.filter_map
                      (fun (st : statement) ->
                        match st.kind with
                        | StorageDead id when List.mem id !closures -> None
                        | (StorageLive id | StorageDead id)
                          when List.mem id !removed -> None
                        | _ -> Some (self#visit_statement env st))
                      b.statements;
                }
            end
          in
          let block = visitor#visit_block () block in
          callees := FunDeclId.TreeMap.add caller !used !callees;
          Some
            {
              body with
              body = block;
              bound_body_regions = !num_regions;
              locals =
                {
                  body.locals with
                  locals =
                    List.map
                      (fun (l : local) ->
                        if List.mem l.index !removed then
                          { l with local_ty = mk_unit_ty }
                        else l)
                      body.locals.locals
                    @ List.rev !extra;
                };
            }
      in
      let update (f : fun_decl) : fun_decl =
        match f.body with
        | StructuredBody body
          when List.exists
                 (fun (l : local) -> wanted l.local_ty)
                 body.locals.locals
               || has_function body -> (
            match update_body f.def_id body with
            | Some body -> { f with body = StructuredBody body }
            | None -> f)
        | _ -> f
      in
      let fun_decls = FunDecls.map update crate.fun_decls in
      if FunDeclId.TreeMap.is_empty !callees then (crate, !called)
      else
        let used =
          FunDeclId.TreeMap.fold
            (fun _ -> FunDeclId.TreeSet.union)
            !callees FunDeclId.TreeSet.empty
        in
        ( { crate with fun_decls }
        |> add_declared_methods used !declared
        |> reorder_new_callees
             (FunDeclId.TreeMap.map
                (fun ids ->
                  List.map (fun id -> IdFun id) (FunDeclId.TreeSet.elements ids))
                !callees),
          !called )
  | _ -> (crate, TypeDeclId.TreeSet.empty)

(** When a closure captures a reference to another closure, Charon can leave
    lifetime arguments erased on the inner closure. Fill in only phantom
    arguments: if the parameter occurs in a field or a predicate, the enclosing
    borrow is not enough to recover it. *)
let fix_nested_closure_regions (crate : crate) =
  let repair (field : field) =
    match field.field_ty with
    | TRef ((RVar (Free _) as r), TAdt ({ id; generics; _ } as inner), RShared)
      when List.mem RErased generics.regions -> (
        match TypeDecls.find_opt id crate.type_decls with
        | Some
            { src = ClosureType _; kind = Struct fields; generics = params; _ }
          ->
            let used = closure_regions fields params in
            let regions =
              List.map2
                (fun (p : region_param) arg ->
                  if
                    arg = RErased
                    && not (RegionSet.mem (RVar (Free p.index)) used)
                  then r
                  else arg)
                params.regions generics.regions
            in
            let inner = { inner with generics = { generics with regions } } in
            { field with field_ty = TRef (r, TAdt inner, RShared) }
        | _ -> field)
    | _ -> field
  in
  let type_decls =
    TypeDecls.map
      (fun (d : type_decl) ->
        match (d.src, d.kind) with
        | ClosureType _, Struct fields ->
            { d with kind = Struct (List.map repair fields) }
        | _ -> d)
      crate.type_decls
  in
  { crate with type_decls }

(** A closure declared directly in this function inherits its region parameters,
    named or not. Only fill in a missing inherited parameter if it is phantom
    both in the captured fields and in the constraints. *)
let restore_inherited_phantom_closure_args (crate : crate) (f : fun_decl)
    (id : TypeDeclId.id) (regions : region list) : region list =
  match TypeDecls.find_opt id crate.type_decls with
  | Some { src = ClosureType _; kind = Struct fields; generics; item_meta; _ }
    when List.mem RErased regions
         && List.length regions = List.length generics.regions
         &&
         match List.rev item_meta.name with
         | PeBuiltin (PeClosure, _) :: parent ->
             parent = List.rev f.item_meta.name
         | _ -> false ->
      let used = closure_regions fields generics in
      List.map2
        (fun (p : region_param) arg ->
          let r = RVar (Free p.index) in
          if
            arg = RErased
            && (not (RegionSet.mem r used))
            && List.exists
                 (fun (q : region_param) ->
                   q.index = p.index && q.name = p.name)
                 f.generics.regions
          then r
          else arg)
        generics.regions regions
  | _ -> regions

(** The same for the other closures, such as the inner one here:
    {[
      rows.iter().flat_map(|r| r.iter().map(|x| x ^ 1))
    ]}
    Nothing depends on the lifetime that we give to a phantom parameter, so we
    can take any: we use [region]. *)
let restore_phantom_closure_args (crate : crate) (f : fun_decl)
    (region : region) (id : TypeDeclId.id) (regions : region list) : region list
    =
  let regions = restore_inherited_phantom_closure_args crate f id regions in
  match TypeDecls.find_opt id crate.type_decls with
  | Some { src = ClosureType _; kind = Struct fields; generics; _ }
    when List.mem RErased regions
         && List.length regions = List.length generics.regions ->
      let used = closure_regions fields generics in
      List.map2
        (fun (p : region_param) arg ->
          if arg = RErased && not (RegionSet.mem (RVar (Free p.index)) used)
          then region
          else arg)
        generics.regions regions
  | _ -> regions

(** Check that there are no mutable borrows in a type *)
let only_shared_borrows (crate : crate) (ty : ty) : bool =
  let exception Found in
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_TRef env r ty kind =
        if kind = RMut then raise Found;
        super#visit_TRef env r ty kind

      method! visit_type_decl_ref env (r : type_decl_ref) =
        (match TypeDecls.find_opt r.id crate.type_decls with
        | Some d ->
            if
              List.exists
                (fun (p : region_param) -> p.mutability = LtMutable)
                d.generics.regions
            then raise Found
        | None -> ());
        super#visit_type_decl_ref env r
    end
  in
  try
    visitor#visit_ty () ty;
    true
  with Found -> false

(** Fill in erased lifetime arguments on closure types in function signatures.

    For example, the user may write:
    {[
      fn f<'a>(x: &'a u8) -> impl Fn() -> u8 + 'a {
        move || *x
      }
    ]}
    Charon resolves the opaque [impl Fn()] return type to the generated closure
    type, but leaves its lifetime argument erased:
    {[
      struct f::closure<'a> {
        _0 : &'a u8,
      }

      fn f<'a>(x : &'a u8) -> make::closure<'_>
    ]}
    The return type should instead be [f::closure<'a>].

    We can repair the signature when it binds exactly one region parameter: in
    that case every erased region argument of a closure type must refer to that
    region. With several region parameters, only restore phantom parameters,
    never a capture. Also note that the closure type may be nested inside
    another type, such as [Map<Range<i32>, f::closure<'_>>], so we have to be
    quite general.

    Charon also erases the lifetimes of the types that it derives for library
    types. Here, the last argument of [Flatten] is [Iter<'_, u32>]:
    {[
      fn f<'a>(v : Option<&'a Vec<u32>>) -> impl Iterator<Item = u32> + 'a {
        v.into_iter().flatten().map(|x| *x)
      }
    ]}
    We name them if all borrows of the output are shared. If we know the
    lifetime, we take it. Otherwise we take the last region parameter, which is
    the one of [&self] in a method. It may be the wrong one, but the shared
    borrows give nothing back, so the translation doesn't depend on it.

    This complements {!ClosureRegions}, which repairs the generated closure
    methods rather than the function creating the closure.

    See https://github.com/AeneasVerif/charon/issues/1040 and
    https://github.com/AeneasVerif/aeneas/issues/1207.

    TODO: remove once the Charon issue is fixed. *)
let fix_closure_signature_regions (crate : crate) (f : fun_decl) : fun_decl =
  match f.generics.regions with
  | [] -> f
  | rp0 :: _ ->
      let updated = ref false in
      let is_closure_ty (id : TypeDeclId.id) : bool =
        match TypeDecls.find_opt id crate.type_decls with
        | Some { src = ClosureType _; _ } -> true
        | _ -> false
      in
      let visitor =
        object
          inherit [_] map_ty as super

          method! visit_TAdt env tref =
            let tref =
              if is_closure_ty tref.id then (
                let old = tref.generics.regions in
                let regions =
                  match f.generics.regions with
                  | [ rp ] ->
                      List.map
                        (function
                          | RErased -> RVar (Free rp.index)
                          | r -> r)
                        old
                  | _ when !Config.opt_backend = Some Lean ->
                      restore_phantom_closure_args crate f
                        (RVar (Free rp0.index)) tref.id old
                  | _ -> old
                in
                if old <> regions then updated := true;
                { tref with generics = { tref.generics with regions } })
              else tref
            in
            super#visit_TAdt env tref
        end
      in
      let inputs = List.map (visitor#visit_ty ()) f.signature.inputs in
      let output = visitor#visit_ty () f.signature.output in
      let output =
        match List.rev f.generics.regions with
        | rp :: _
          when !Config.opt_backend = Some Lean
               && only_shared_borrows crate output ->
            let named (id : type_decl_id) name =
              match TypeDecls.find_opt id crate.type_decls with
              | Some d when not d.item_meta.is_local ->
                  ExtractName.match_name crate
                    (NameMatcher.parse_pattern name)
                    d.item_meta.name
              | _ -> false
            in
            (* The items of a flattened [slice::Iter<'r, T>] are [&'r T] *)
            let name_items (r : type_decl_ref) : type_decl_ref =
              match r.generics.types with
              | [ outer; item; elem; TAdt inner ]
                when named r.id "core::iter::adapters::flatten::Flatten"
                     && named inner.id "core::slice::iter::Iter" -> (
                  match inner.generics with
                  | { regions = [ region ]; types = [ ty ]; _ }
                    when elem = TRef (RErased, ty, RShared) ->
                      let elem = TRef (region, ty, RShared) in
                      let types = [ outer; item; elem; TAdt inner ] in
                      { r with generics = { r.generics with types } }
                  | _ -> r)
              | _ -> r
            in
            let visitor =
              object
                inherit [_] map_ty as super

                (* Only look inside the arguments of a type: a later pass
                   handles the constants, such as [&'_ [u8; 0]] *)
                method! visit_TAdt _ x =
                  let y = name_items x in
                  if x <> y then updated := true;
                  super#visit_TAdt true y

                (* Their regions are always erased *)
                method! visit_TFnPtr _ x = TFnPtr x
                method! visit_TFnDef _ x = TFnDef x
                method! visit_TDynTrait _ x = TDynTrait x

                method! visit_RErased in_adt =
                  if in_adt && Option.is_none (fun_decl_global_initializer f)
                  then (
                    updated := true;
                    RVar (Free rp.index))
                  else RErased
              end
            in
            visitor#visit_ty false output
        | _ -> output
      in
      if !updated then begin
        let signature = { f.signature with inputs; output } in
        let f = { f with signature } in
        [%ltrace
          let env = Print.crate_to_fmt_env crate in
          "Updated: " ^ Print.fun_decl_to_string env "" " " f];
        f
      end
      else f

(** Charon can erase lifetimes in the extra type arguments it lifts from
    associated types. In a flattened array of options the original iterator
    still has the full [Option<T>] item type. Rust's concrete [Iterator] and
    [IntoIterator] impls force the other three arguments to be [Option<T>], [T]
    and [option::IntoIter<T>]. Restore just these projections if they are exact
    erasures, never a lifetime chosen by position in the enclosing function's
    parameter list. *)
let recover_flatten_array_regions (crate : crate) (f : fun_decl) : fun_decl =
  if !Config.opt_backend <> Some Lean then f
  else
    let named id name =
      match TypeDecls.find_opt id crate.type_decls with
      | Some d when not d.item_meta.is_local ->
          ExtractName.match_name crate
            (NameMatcher.parse_pattern name)
            d.item_meta.name
      | _ -> false
    in
    let unary name = function
      | TAdt { id; generics = { types = [ arg ]; _ }; _ } when named id name ->
          Some arg
      | _ -> None
    in
    let recover (ty : ty) =
      let ( let* ) = Option.bind in
      match ty with
      | TAdt ({ id; generics; _ } as flat) -> (
          match generics.types with
          | [ outer; lifted; elem; TAdt inner ]
            when named id "core::iter::adapters::flatten::Flatten"
                 && named inner.id "core::option::IntoIter"
                 && inner.generics.types = [ elem ] ->
              let* item = unary "core::array::iter::IntoIter" outer in
              let* t = unary "core::option::Option" item in
              if
                ty_is_rty item
                && lifted = ty_erase_regions item
                && elem = ty_erase_regions t
              then
                let inner =
                  TAdt
                    {
                      inner with
                      generics = { inner.generics with types = [ t ] };
                    }
                in
                let types = [ outer; item; t; inner ] in
                Some (TAdt { flat with generics = { generics with types } })
              else None
          | _ -> None)
      | _ -> None
    in
    let visitor =
      object
        inherit [_] map_ty as super

        method! visit_TAdt env tref =
          let ty = super#visit_TAdt env tref in
          Option.value (recover ty) ~default:ty
      end
    in
    let inputs = List.map (visitor#visit_ty ()) f.signature.inputs in
    let output = visitor#visit_ty () f.signature.output in
    { f with signature = { f.signature with inputs; output } }

(** Rust promotes the right operand of [s == b"abc"] or [s == "abc"] to a double
    reference. A call returning it would leave nested shared loans in a region
    abstraction at loop joins. Keep the immutable literal and both borrows as
    concrete locals instead. Only inline closed constructors with no
    computation, generics to instantiate or non-local reads other than the
    string literal itself. *)
let shared_literal (crate : crate) (fresh : ty -> place) (dest : place)
    (init : fun_decl) =
  let byte = function
    | Constant { kind = CInteger (UnsignedInteger (U8, _)); _ } -> true
    | _ -> false
  in
  let borrow p = RvRef (p, BShared, Constant mk_unit_const) in
  match (dest.ty, init.body) with
  | TRef (_, (TRef (_, inner, RShared) as nested), RShared), StructuredBody body
    when init.signature.inputs = [] -> (
      let code =
        List.filter_map
          (fun (st : statement) ->
            match st.kind with
            | StorageLive _ | Nop -> None
            | k -> Some k)
          body.body.statements
      in
      match code with
      | [
       Assign
         ( ({ kind = PlaceLocal _; ty } as array),
           (Aggregate
              ( AggregatedArray
                  ( TScalar (TInteger (Unsigned U8)),
                    { kind = CInteger (UnsignedInteger (Usize, _)); _ },
                    None ),
                bytes ) as data) );
       Assign
         ( ({ kind = PlaceLocal _; _ } as lit),
           RvRef (src, BShared, Constant meta) );
       Assign
         ({ kind = PlaceLocal ret; _ }, RvRef (mid, BShared, Constant meta'));
       Return;
      ]
        when ret = LocalId.zero && array = src && lit = mid && ty = inner
             && meta = mk_unit_const && meta' = mk_unit_const
             && List.for_all byte bytes ->
          let arr = fresh inner in
          let tmp = fresh nested in
          Some ([ Assign (arr, data); Assign (tmp, borrow arr) ], borrow tmp)
      | [
       Assign
         ( ({ kind = PlaceLocal _; _ } as lit),
           (RvRef
              ( {
                  kind = PlaceGlobal { id; generics };
                  ty = TAdt { builtin = Some TStr; _ } as t;
                },
                BShared,
                Constant { kind = CInteger (UnsignedInteger (Usize, _)); _ } )
            as data) );
       Assign ({ kind = PlaceLocal ret; _ }, RvRef (mid, BShared, Constant meta));
       Return;
      ]
        when ret = LocalId.zero && lit = mid && t = inner
             && meta = mk_unit_const
             && generics = empty_generic_args -> (
          match GlobalDecls.find_opt id crate.global_decls with
          | Some { value = { kind = CStr _; _ }; _ } ->
              let tmp = fresh nested in
              Some ([ Assign (tmp, data) ], borrow tmp)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** Replace the reads of anonymous constants (i.e., the promoted constants) with
    calls to their initializers. Ex.:

    {[
      // Before
      x := copy { promoted_const }

          ~~>

      // After
      tmp := promoted_const ();
      x := move tmp
    ]}

    We need to introduce an auxiliary variable (rather than directly
    transforming the above statement into [x := promoted_const ()]) because the
    anonymous constant may appear anywhere in the statement, and in particular
    inside an arbitrary place. For instance, we may have to read a field of the
    constant through a dereference, like in [x := copy (( *promoted_const).f)]:
    we then generate:
    {[
      tmp := promoted_const ();
      x := copy (( *tmp).f)
    ]}

    This transformation is valid because the initializers of the anonymous
    constants are not allowed to have side effects: evaluating the initializer
    at the place where the constant is read (possibly several times) is thus
    equivalent to reading a value which was computed once and for all.

    We preserve the global declarations of the anonymous constants: we simply
    ignore them at extraction time (the calls to their initializers are later
    inlined, see [PureMicroPassesGeneral.inline_anon_const_initializers]).

    Remark: the new statements all have the id 0: this pass requires to refresh
    the ids later. *)
let anon_consts_to_calls (crate : crate) : crate =
  (* Retrieve the anonymous constants and their initializers *)
  let anon_consts =
    GlobalDecls.filter_map
      (fun _ (g : global_decl) ->
        match g.global_kind with
        | AnonConst -> Charon.GAstUtils.init_fun_id_of_global g
        | _ -> None)
      crate.global_decls
  in
  let update_fun (f : fun_decl) : fun_decl =
    match f.body with
    | StructuredBody body ->
        let new_locals = ref [] in
        let _, gen =
          LocalId.mk_stateful_generator_starting_at_id
            (LocalId.of_int (List.length body.locals.locals))
        in
        let fresh_local ty =
          let local =
            {
              index = gen ();
              (* The types of the locals must have erased regions (this
                 includes the static region) *)
              local_ty = TypesUtils.ty_erase_regions ty;
              name = None;
              span = f.item_meta.span;
              is_mutable = true;
              borrowck_constraints = [];
              drop_flag_for = None;
            }
          in
          new_locals := local :: !new_locals;
          local.index
        in
        let fresh ty : place = { kind = PlaceLocal (fresh_local ty); ty } in
        let uses = place_counts body.body in
        let prelude = ref [] in
        (* At the use site rustc emits [tmp = read CONST; arg = &*tmp].
           Once the initializer is known to be a closed literal we can
           construct the inner reference in fresh locals before the loop
           and reborrow it at the original point. The intermediate double
           reference has no other uses. *)
        let inline (a : statement) (b : statement) =
          match (a.kind, b.kind) with
          | ( Assign
                ( ({ kind = PlaceLocal id; _ } as tmp),
                  Use (Read { kind = PlaceGlobal g; _ }, _) ),
              Assign
                ( dst,
                  RvRef
                    ( { kind = PlaceProjection (source, Deref); _ },
                      BShared,
                      Constant meta ) ) )
            when source = tmp && meta = mk_unit_const && uses id = Some 2 ->
              Option.bind (GlobalDecls.find_opt g.id anon_consts) (fun init ->
                  Option.bind (FunDecls.find_opt init crate.fun_decls) (fun f ->
                      Option.map
                        (fun (before, value) ->
                          List.iter
                            (fun kind ->
                              prelude :=
                                { a with kind; comments_before = [] }
                                :: !prelude)
                            before;
                          { b with kind = Assign (dst, value) })
                        (shared_literal crate fresh dst f)))
          | _ -> None
        in
        let prepare =
          object (self)
            inherit [_] map_statement

            method! visit_block env b =
              let rec walk = function
                | [] -> []
                | [ a ] -> [ self#visit_statement env a ]
                | a :: b :: rest -> (
                    match inline a b with
                    | Some st -> st :: walk rest
                    | None -> self#visit_statement env a :: walk (b :: rest))
              in
              { b with statements = walk b.statements }
          end
        in
        let has_loop () =
          let visitor =
            object
              inherit [_] iter_statement
              method! visit_Loop _ _ = raise Found
            end
          in
          try
            visitor#visit_block () body.body;
            false
          with Found -> true
        in
        let block =
          if !Config.opt_backend = Some Lean && has_loop () then
            prepare#visit_block () body.body
          else body.body
        in
        let update_statement (st : statement) : statement list =
          let span = st.span in
          let new_statements = ref [] in
          (* Introduce a call to the initializer of the anonymous constant, if
             the global is one *)
          let call_initializer (gref : global_decl_ref) (ty : ty) : place option
              =
            match GlobalDecls.find_opt gref.id anon_consts with
            | Some init_id ->
                let dest = fresh ty in
                let call =
                  {
                    func =
                      FnOpRegular
                        { kind = Fun init_id; generics = gref.generics };
                    args = [];
                    safety = Inherit;
                  }
                in
                let on_unwind =
                  { span; block_id = BlockId.zero; statements = [] }
                in
                new_statements :=
                  {
                    span;
                    statement_id = StatementId.zero;
                    kind = Call (call, dest, on_unwind);
                    comments_before = [];
                  }
                  :: !new_statements;
                Some dest
            | None -> None
          in
          let visitor =
            object
              inherit [_] map_statement as super

              (* The nested statements are handled by [map_statement] *)
              method! visit_block _ b = b

              (* A mutable reference can't be copied, but we call the
                 initializer for every read: move what it returns. This
                 happens for [&mut \[\]]. *)
              method! visit_operand env (op : operand) =
                match op with
                | Read { kind = PlaceGlobal gref; ty = TRef (_, _, RMut) as ty }
                  -> (
                    match call_initializer gref ty with
                    | Some dest -> Move dest
                    | None -> super#visit_operand env op)
                | _ -> super#visit_operand env op

              method! visit_Constant env (cv : constant_expr) =
                match cv.kind with
                | CGlobal gref -> (
                    match call_initializer gref cv.ty with
                    | Some dest -> Move dest
                    | None -> super#visit_Constant env cv)
                | _ -> super#visit_Constant env cv

              method! visit_place env (p : place) =
                match p.kind with
                | PlaceGlobal gref -> (
                    match call_initializer gref p.ty with
                    | Some dest -> dest
                    | None -> super#visit_place env p)
                | _ -> super#visit_place env p
            end
          in
          let st = visitor#visit_statement () st in
          List.rev (st :: !new_statements)
        in
        let body_body = map_statement update_statement block in
        let body_body =
          {
            body_body with
            statements = List.rev_append !prelude body_body.statements;
          }
        in
        let body =
          StructuredBody
            {
              body with
              body = body_body;
              locals =
                {
                  body.locals with
                  locals = body.locals.locals @ List.rev !new_locals;
                };
            }
        in
        { f with body }
    | _ -> f
  in
  { crate with fun_decls = FunDecls.map update_fun crate.fun_decls }

(** The anonymous constants (i.e., the promoted constants) are replaced with
    calls to their initializers by [anon_consts_to_calls]. The output type of
    those initializers contains erased regions: we replace them with fresh
    region parameters (and update the call sites accordingly) so that we can
    treat them like normal function calls. *)
let fix_anon_const_initializers (crate : crate) (f : fun_decl) : fun_decl =
  let is_anon_const_initializer =
    fun_decl_is_anon_const_initializer crate.global_decls
  in
  (* Count the erased regions in the output of a function *)
  let count_erased (ty : ty) : int =
    let n = ref 0 in
    let visitor =
      object
        inherit [_] iter_ty
        method! visit_RErased _ = incr n
      end
    in
    visitor#visit_ty () ty;
    !n
  in
  (* Update the calls to the anonymous constant initializers *)
  let visitor =
    object
      inherit [_] map_statement as super

      method! visit_fn_ptr env (fn_ptr : fn_ptr) =
        match fn_ptr.kind with
        | Fun fid -> (
            match FunDecls.find_opt fid crate.fun_decls with
            | Some callee when is_anon_const_initializer callee ->
                let n = count_erased callee.signature.output in
                let regions =
                  fn_ptr.generics.regions @ List.init n (fun _ -> RErased)
                in
                { fn_ptr with generics = { fn_ptr.generics with regions } }
            | _ -> super#visit_fn_ptr env fn_ptr)
        | _ -> super#visit_fn_ptr env fn_ptr
    end
  in
  let body =
    match f.body with
    | StructuredBody body ->
        StructuredBody { body with body = visitor#visit_block () body.body }
    | body -> body
  in
  let f = { f with body } in
  (* Update the signature *)
  if is_anon_const_initializer f then
    let new_regions = ref [] in
    let next_index =
      ref
        (List.fold_left
           (fun n (rp : region_param) -> max n (RegionId.to_int rp.index + 1))
           0 f.generics.regions)
    in
    let visitor =
      object
        inherit [_] map_ty

        method! visit_RErased _ =
          let index = RegionId.of_int !next_index in
          incr next_index;
          new_regions :=
            {
              index;
              name = None;
              variance = VaUnknown;
              mutability = LtUnknown;
              late_bound = false;
            }
            :: !new_regions;
          RVar (Free index)
      end
    in
    let output = visitor#visit_ty () f.signature.output in
    let regions = f.generics.regions @ List.rev !new_regions in
    {
      f with
      signature = { f.signature with output };
      generics = { f.generics with regions };
    }
  else f

(** A function item carries no data. Drop its own lifetime arguments from the
    item type when there are no other regions to track. This includes methods
    specialized to a particular impl lifetime (e.g. [opt.map(Record::label)])
    and closed items with only their own late-bound lifetimes. Keep type and
    const arguments, the function signature and actual call arguments. *)
let normalize_closed_function_items (crate : crate) =
  let visitor =
    object
      inherit [_] map_crate as super

      method! visit_ty env ty =
        match ty with
        | TFnDef
            ({
               binder_regions = params;
               outlives = [];
               binder_value = { kind = Fun _; generics } as fn;
             } as b)
          when generics.regions <> [] ->
            let regions =
              List.map
                (fun (p : region_param) -> RVar (Bound (0, p.index)))
                params
            in
            let args = { generics with regions = [] } in
            let item =
              TFnDef
                {
                  b with
                  binder_regions = [];
                  binder_value = { fn with generics = args };
                }
            in
            if
              (params = [] || generics.regions = regions)
              && TypesUtils.ty_no_regions item
            then item
            else super#visit_ty env ty
        | _ -> super#visit_ty env ty
    end
  in
  visitor#visit_crate () crate

(** Resolve native byte order from the Rust target, never from the machine
    running Aeneas. Only fixed-width integer methods on uniform targets qualify.
    Scalar conversions in either direction are the identity in native order and
    a byte swap in the opposite order. Coalesce aliases, including an explicit
    call of [swap_bytes], before registering the Lean names. *)
let resolve_native_bytes (crate : crate) : crate =
  match crate.target_information with
  | (_, info) :: others
    when List.for_all
           (fun (_, t) -> t.is_little_endian = info.is_little_endian)
           others ->
      let suffix = if info.is_little_endian then "le_bytes" else "be_bytes" in
      let method_info (f : fun_decl) =
        match f.item_meta.name with
        | [
         PeIdent ("core", _);
         PeIdent ("num", _);
         PeImpl (ImplElemTy { binder_value = TScalar (TInteger ty); _ });
         PeIdent (op, _);
        ]
          when (not f.item_meta.is_local) && ty <> Unsigned Usize
               && ty <> Signed Isize -> Some (ty, op)
        | _ -> None
      in
      let scalar little =
        if little = info.is_little_endian then "native_identity"
        else "swap_bytes"
      in
      let resolve = function
        | "from_ne_bytes" -> Some ("from_" ^ suffix)
        | "to_ne_bytes" -> Some ("to_" ^ suffix)
        | "from_le" | "to_le" -> Some (scalar true)
        | "from_be" | "to_be" -> Some (scalar false)
        | _ -> None
      in
      let conversion f =
        Option.bind (method_info f) (fun (ty, op) ->
            Option.map (fun dest -> (ty, op, dest)) (resolve op))
      in
      let bindings = Hashtbl.create 16 in
      FunDecls.iter
        (fun id f ->
          match method_info f with
          | Some ((_, op) as key)
            when op = "swap_bytes" || String.ends_with ~suffix op ->
              Hashtbl.replace bindings key id
          | _ -> ())
        crate.fun_decls;
      let aliases = ref FunDeclId.TreeMap.empty in
      let update (f : fun_decl) =
        match conversion f with
        | Some (ty, op, dest) -> (
            match Hashtbl.find_opt bindings (ty, dest) with
            | Some target ->
                aliases := FunDeclId.TreeMap.add f.def_id target !aliases;
                None
            | None ->
                Hashtbl.add bindings (ty, dest) f.def_id;
                let name =
                  List.map
                    (function
                      | PeIdent (n, i) when n = op -> PeIdent (dest, i)
                      | elem -> elem)
                    f.item_meta.name
                in
                Some { f with item_meta = { f.item_meta with name } })
        | _ -> Some f
      in
      let fun_decls = FunDecls.filter_map (fun _ -> update) crate.fun_decls in
      let crate = { crate with fun_decls } in
      if FunDeclId.TreeMap.is_empty !aliases then crate
      else
        let filter =
          object
            inherit [_] filter_decl_id

            method! visit_fun_decl_id _ id =
              if FunDeclId.TreeMap.mem id !aliases then None else Some id
          end
        in
        let visitor =
          object
            inherit [_] map_crate

            method! visit_fun_decl_id _ id =
              Option.value (FunDeclId.TreeMap.find_opt id !aliases) ~default:id
          end
        in
        let declarations =
          Option.map (filter#visit_declaration_groups ()) crate.declarations
        in
        visitor#visit_crate () { crate with declarations }
  | _ -> crate

(** rustc lowers a byte-string pattern to a pair of raw pointers feeding
    [compare_bytes], then a switch on zero. Recover the original shared slices
    only for this idiom. Each pointer temporary and comparison result must be
    local to the sequence, or to its copies if Charon duplicated the code: a
    copy assigns the temporary and then uses it once, so all the uses must be in
    copies. The helper checks both slice bounds and preserves the only observed
    result (equal or different).

    Do not reinterpret other intrinsic uses, including comparisons whose sign or
    magnitude is observed. If there is even one unrecognized use in this crate,
    leave the declaration and all call sites untouched. *)
let recover_slice_patterns (crate : crate) =
  let byte = TScalar (TInteger (Unsigned U8)) in
  let ptr = TRawPtr (byte, RShared) in
  let intrinsic (f : fun_decl) =
    match
      (f.item_meta.name, f.body, f.signature.inputs, f.signature.output)
    with
    | ( [
          PeIdent ("core", _);
          PeIdent ("intrinsics", _);
          PeIdent ("compare_bytes", _);
        ],
        IntrinsicBody ("compare_bytes", _, _, _),
        [ p; q; TScalar (TInteger (Unsigned Usize)) ],
        TScalar (TInteger (Signed I32)) ) ->
        p = ptr && q = ptr && f.generics.regions = []
        && not f.item_meta.is_local
    | _ -> false
  in
  let ids =
    FunDecls.fold
      (fun id f ids -> if intrinsic f then id :: ids else ids)
      crate.fun_decls []
  in
  match ids with
  | [ id ] ->
      let uses = ref 0 in
      let counter =
        object
          inherit [_] iter_crate as super

          method! visit_fn_ptr env fp =
            if fp.kind = Fun id then incr uses;
            super#visit_fn_ptr env fp
        end
      in
      counter#visit_crate () crate;
      let rewritten = ref 0 in
      let inputs = ref [] in
      let region i =
        {
          index = RegionId.of_int i;
          name = None;
          variance = VaUnknown;
          mutability = LtUnknown;
          late_bound = true;
        }
      in
      let regions = [ region 0; region 1 ] in
      let transform (body : _ gexpr_body) =
        let places = Hashtbl.create 32 in
        let count =
          object
            inherit [_] iter_statement as super

            method! visit_place env p =
              (match p.kind with
              | PlaceLocal i ->
                  Hashtbl.replace places i
                    (1 + Option.value ~default:0 (Hashtbl.find_opt places i))
              | _ -> ());
              super#visit_place env p
          end
        in
        count#visit_block () body.body;
        (* The temporaries of the sequences that we found, and the number of
           sequences which use each of them. We collect them first. *)
        let found = Hashtbl.create 16 in
        let collecting = ref true in
        let are_local vs =
          if !collecting then (
            List.iter
              (fun v ->
                Hashtbl.replace found v
                  (1 + Option.value ~default:0 (Hashtbl.find_opt found v)))
              vs;
            false)
          else
            List.for_all
              (fun v ->
                Hashtbl.find_opt places v
                = Option.map (fun n -> 2 * n) (Hashtbl.find_opt found v))
              vs
        in
        let slice (a : statement) (b : statement) =
          match (a.kind, b.kind) with
          | ( Assign
                ( { kind = PlaceLocal tmp; _ },
                  RawPtr
                    ( {
                        kind =
                          PlaceProjection
                            ( ({
                                 kind = PlaceLocal _;
                                 ty = TRef (_, (TSlice (t, _) as ty), RShared);
                               } as src),
                              Deref );
                        _;
                      },
                      RShared,
                      Read { kind = PlaceProjection (base, PtrMetadata); _ } )
                ),
              Assign
                ( { kind = PlaceLocal dest; _ },
                  UnaryOp
                    (Cast (CastRawPtr dst), Move { kind = PlaceLocal moved; _ })
                ) )
            when t = byte && dst = ptr && base = src && moved = tmp ->
              Some (src, ty, dest, tmp)
          | _ -> None
        in
        let visitor =
          object (self)
            inherit [_] map_statement

            method! visit_block env (block : block) =
              let rec walk (sts : statement list) =
                match sts with
                | [] -> []
                | first :: rest -> (
                    let default () =
                      self#visit_statement env first :: walk rest
                    in
                    match rest with
                    | b :: c :: d
                      :: ({
                            kind =
                              Assign
                                ( { kind = PlaceLocal len; ty = len_ty },
                                  Use
                                    ( Constant
                                        {
                                          kind =
                                            CInteger
                                              (UnsignedInteger (Usize, _));
                                          _;
                                        },
                                      _ ) );
                            _;
                          } as n)
                      :: ({
                            kind =
                              Call
                                ( ({
                                     func =
                                       FnOpRegular ({ kind = Fun fid; _ } as fp);
                                     args =
                                       [
                                         Move { kind = PlaceLocal l; _ };
                                         Move { kind = PlaceLocal r; _ };
                                         (Move { kind = PlaceLocal k; _ } as
                                          amount);
                                       ];
                                     _;
                                   } as call),
                                  ({ kind = PlaceLocal result; _ } as dest),
                                  unwind );
                            _;
                          } as st)
                      :: ({
                            kind =
                              Switch
                                ( {
                                    scrutinee =
                                      SwitchValue
                                        (Move { kind = PlaceLocal test; _ });
                                    branches =
                                      [
                                        ( {
                                            kind =
                                              CInteger
                                                (SignedInteger (I32, zero));
                                            _;
                                          },
                                          _ );
                                      ];
                                    fallback = Some _;
                                  },
                                  _ );
                            _;
                          }
                          :: _ as tail)
                      when fid = id && len = k && test = result
                           && Z.equal zero Z.zero -> (
                        match (slice first b, slice c d) with
                        | Some (left, ty, x, tmp), Some (right, ty', y, tmp')
                          when l = x && r = y && ty = ty'
                               && List.length
                                    (List.sort_uniq compare
                                       [ x; y; tmp; tmp'; len; result ])
                                  = 6
                               && are_local [ x; y; tmp; tmp'; len; result ] ->
                            let func =
                              FnOpRegular
                                {
                                  fp with
                                  generics =
                                    {
                                      fp.generics with
                                      regions = [ RErased; RErased ];
                                    };
                                }
                            in
                            let kind =
                              Call
                                ( {
                                    call with
                                    func;
                                    args = [ Read left; Read right; amount ];
                                  },
                                  dest,
                                  unwind )
                            in
                            incr rewritten;
                            inputs :=
                              List.map
                                (fun (p : region_param) ->
                                  TRef (RVar (Free p.index), ty, RShared))
                                regions
                              @ [ len_ty ];
                            n :: { st with kind } :: walk tail
                        | _ -> default ())
                    | _ -> default ())
              in
              { block with statements = walk block.statements }
          end
        in
        ignore (visitor#visit_block () body.body);
        collecting := false;
        { body with body = visitor#visit_block () body.body }
      in
      let pass (f : fun_decl) =
        match f.body with
        | StructuredBody body ->
            { f with body = StructuredBody (transform body) }
        | _ -> f
      in
      let decls = FunDecls.map pass crate.fun_decls in
      if !rewritten = 0 || !uses <> !rewritten then crate
      else
        let rename (f : fun_decl) =
          if f.def_id <> id then f
          else
            let name =
              List.map
                (function
                  | PeIdent ("compare_bytes", i) ->
                      PeIdent ("slice_prefix_mismatch", i)
                  | x -> x)
                f.item_meta.name
            in
            {
              f with
              item_meta = { f.item_meta with name };
              generics = { f.generics with regions };
              signature = { f.signature with inputs = !inputs };
            }
        in
        { crate with fun_decls = FunDecls.map rename decls }
  | _ -> crate

(** Lean models the stable [str] operations with dictionaries of literal
    patterns. Keep the actual trait bound and the choice of implementation, but
    hide the private [Searcher] GAT and its implementation details. Only do this
    for external, registered implementations and only if no remaining item
    refers to a removed method, type or helper. *)
let model_str_patterns (crate : crate) : crate =
  let pattern = NameMatcher.parse_pattern "core::str::pattern::Pattern" in
  match
    TraitDecls.values crate.trait_decls
    |> List.find_opt (fun (d : trait_decl) ->
           (not d.item_meta.is_local)
           && ExtractName.match_name crate pattern d.item_meta.name)
  with
  | None -> crate
  | Some pat -> (
      let exception Unsupported in
      try
        let ctx = NameMatcher.ctx_from_crate crate in
        let builtin (d : trait_impl) =
          (not d.item_meta.is_local)
          && Option.is_some
               (ExtractName.NameMatcherMap.find_with_generics_opt ctx
                  pat.item_meta.name d.impl_trait.generics
                  (ExtractBuiltin.builtin_trait_impls_map ()))
        in
        (* [ends_with] additionally requires
           [for<'a> P::Searcher<'a> : ReverseSearcher<'a>]. The registered
           literal patterns all support reverse search. Keep the Pattern
           dictionary, and discard the private searcher proof only at this
           external operation and its direct, concrete calls. *)
        let ends = NameMatcher.parse_pattern "core::str::{str}::ends_with" in
        let reverse =
          NameMatcher.parse_pattern "core::str::pattern::ReverseSearcher"
        in
        let crate =
          match
            FunDecls.values crate.fun_decls
            |> List.find_opt (fun (f : fun_decl) ->
                   (not f.item_meta.is_local)
                   && ExtractName.match_name crate ends f.item_meta.name)
          with
          | None -> crate
          | Some f ->
              let p, rev =
                match f.generics.trait_clauses with
                | [ p; rev ] when p.trait.binder_value.id = pat.def_id ->
                    (p, rev.trait.binder_value)
                | _ -> raise Unsupported
              in
              (match
                 ( TraitDecls.find_opt rev.id crate.trait_decls,
                   rev.generics.types )
               with
              | Some d, [ TTraitType ({ kind = Clause (Free id, _); _ }, _, _) ]
                when (not d.item_meta.is_local)
                     && ExtractName.match_name crate reverse d.item_meta.name
                     && id = p.clause_id -> ()
              | _ -> raise Unsupported);
              let concrete expected (r : poly_trait_ref) =
                match r.binder_value.kind with
                | TraitImpl t when r.binder_value.trait_decl_ref.id = expected
                  -> (
                    match TraitImpls.find_opt t.id crate.trait_impls with
                    | Some d
                      when d.impl_trait.id = expected
                           && not d.item_meta.is_local -> d
                    | _ -> raise Unsupported)
                | _ -> raise Unsupported
              in
              let erase_reverse (args : generic_args) =
                match args.trait_refs with
                | [ pattern; searcher ]
                  when builtin (concrete pat.def_id pattern) ->
                    let _ = concrete rev.id searcher in
                    { args with trait_refs = [ pattern ] }
                | _ -> raise Unsupported
              in
              let visitor =
                object
                  inherit [_] map_crate as super

                  method! visit_Call env call dest unwind =
                    let call =
                      match call.func with
                      | FnOpRegular ({ kind = Fun id; generics } as fn)
                        when id = f.def_id ->
                          let generics = erase_reverse generics in
                          { call with func = FnOpRegular { fn with generics } }
                      | _ -> call
                    in
                    super#visit_Call env call dest unwind
                end
              in
              let generics = { f.generics with trait_clauses = [ p ] } in
              let fun_decls =
                FunDecls.map
                  (fun (g : fun_decl) ->
                    if g.def_id = f.def_id then { g with generics } else g)
                  crate.fun_decls
              in
              visitor#visit_crate () { crate with fun_decls }
        in
        let keep id =
          match id with
          | IdTraitDecl t when t = pat.def_id -> true
          | IdTraitImpl i
            when Option.fold ~none:false
                   ~some:(fun (d : trait_impl) -> d.impl_trait.id = pat.def_id)
                   (TraitImpls.find_opt i crate.trait_impls) -> true
          | _ -> (
              match crate_get_item_meta crate id with
              | Some
                  {
                    is_local = false;
                    name =
                      PeIdent ("core", _)
                      :: PeIdent ("str", _)
                      :: PeIdent ("pattern", _)
                      :: _;
                    _;
                  } -> false
              | _ -> true)
        in
        let trait_decls =
          TraitDecls.map
            (fun (d : trait_decl) ->
              if d.def_id = pat.def_id then
                {
                  d with
                  methods = TraitMethodId.Map.empty;
                  types = AssocTypeId.Map.empty;
                }
              else d)
            crate.trait_decls
        in
        let trait_impls =
          TraitImpls.map
            (fun (d : trait_impl) ->
              if d.impl_trait.id <> pat.def_id then d
              else if builtin d then
                {
                  d with
                  methods = TraitMethodId.Map.empty;
                  types = AssocTypeId.Map.empty;
                }
              else raise Unsupported)
            crate.trait_impls
        in
        let groups ds =
          List.filter
            (fun g ->
              let ids = declaration_group_to_list g in
              if List.for_all keep ids then true
              else if List.exists keep ids then raise Unsupported
              else false)
            ds
        in
        let reduced =
          {
            crate with
            declarations = Option.map groups crate.declarations;
            fun_decls =
              FunDecls.filter (fun id _ -> keep (IdFun id)) crate.fun_decls;
            type_decls =
              TypeDecls.filter (fun id _ -> keep (IdType id)) crate.type_decls;
            global_decls =
              GlobalDecls.filter
                (fun id _ -> keep (IdGlobal id))
                crate.global_decls;
            trait_decls =
              TraitDecls.filter (fun id _ -> keep (IdTraitDecl id)) trait_decls;
            trait_impls =
              TraitImpls.filter (fun id _ -> keep (IdTraitImpl id)) trait_impls;
          }
        in
        let check id = if not (keep id) then raise Unsupported in
        let validate =
          object
            inherit [_] iter_crate as super
            method! visit_type_decl_id () id = check (IdType id)
            method! visit_fun_decl_id () id = check (IdFun id)
            method! visit_global_decl_id () id = check (IdGlobal id)
            method! visit_trait_decl_id () id = check (IdTraitDecl id)
            method! visit_trait_impl_id () id = check (IdTraitImpl id)

            method! visit_TTraitType env r id args =
              if r.trait_decl_ref.id = pat.def_id then raise Unsupported
              else super#visit_TTraitType env r id args

            method! visit_TraitMethod env r id =
              if r.trait_decl_ref.id = pat.def_id then raise Unsupported
              else super#visit_TraitMethod env r id
          end
        in
        validate#visit_crate () reduced;
        reduced
      with Unsupported -> crate)

(** Rustc initializes a promoted array of tuples with one temporary per element.
    Interpreting each assignment with thousands of live locals repeatedly
    traverses the same environment. Recover the constant operands for the entire
    initializer at once. Only accept direct, single-use moves of scalar tuples
    in order, followed by the shared reference and return. *)
let fold_promoted_rows (crate : crate) (f : fun_decl) : fun_decl =
  let exception Skip in
  let require b = if not b then raise Skip in
  let scalar = function
    | Constant ({ kind = CInteger _ | CBool _ | CChar _; ty = TScalar _ } as c)
      -> c
    | _ -> raise Skip
  in
  let row elt (local : local) ((st : statement), op) =
    match (st.kind, op) with
    | ( Assign
          ( ({ kind = PlaceLocal i; ty } as place),
            Aggregate
              ( AggregatedAdt (({ builtin = Some TTuple; _ } as tr), None, None),
                args ) ),
        Move src ) ->
        require
          (i = local.index && src = place && ty = local.local_ty && ty = elt
         && ty = TAdt tr);
        let fields = List.map scalar args in
        require
          (List.map (fun (v : constant_expr) -> v.ty) fields = tr.generics.types);
        Constant { ty; kind = CAdt (None, fields) }
    | _ -> raise Skip
  in
  let plain (l : local) =
    l.borrowck_constraints = [] && l.drop_flag_for = None
  in
  try
    match f.body with
    | StructuredBody body
      when body.locals.arg_count = 0
           && fun_decl_is_anon_const_initializer crate.global_decls f -> (
        match (body.locals.locals, List.rev body.body.statements) with
        | ( ret :: arr :: (_ :: _ as temps),
            ({ kind = Return; _ } as done_)
            :: ({
                  kind =
                    Assign
                      ( { kind = PlaceLocal result; _ },
                        RvRef (src, BShared, Constant meta) );
                  _;
                } as borrow)
            :: ({
                  kind =
                    Assign
                      ( ({ kind = PlaceLocal dst; _ } as place),
                        Aggregate
                          ((AggregatedArray (elt, len, None) as agg), elems) );
                  _;
                } as construct)
            :: rev_rows ) ->
            require
              (result = ret.index && dst = arr.index && src = place
              && place.ty = TArray (elt, len, None)
              && place.ty = arr.local_ty && meta = mk_unit_const
              && List.for_all plain body.locals.locals);
            let n = List.length temps in
            require (List.length rev_rows = n && List.length elems = n);
            let data =
              List.map2 (row elt) temps (List.combine (List.rev rev_rows) elems)
            in
            let construct =
              { construct with kind = Assign (place, Aggregate (agg, data)) }
            in
            let locals = { body.locals with locals = [ ret; arr ] } in
            let block =
              { body.body with statements = [ construct; borrow; done_ ] }
            in
            { f with body = StructuredBody { body with locals; body = block } }
        | _ -> f)
    | _ -> f
  with Skip -> f

(** Replace [size_of::<T>()] by its value when [T] is an integer of a fixed
    width, whose size doesn't depend on the target. Libraries which are generic
    over the width of a field read it from such calls. Remove the declaration of
    [size_of] once nothing refers to it: any other use keeps its declaration. *)
let resolve_scalar_sizes (crate : crate) : crate =
  let pat = NameMatcher.parse_pattern "core::mem::size_of" in
  let size_ofs =
    FunDecls.filter
      (fun _ (f : fun_decl) ->
        (not f.item_meta.is_local)
        && ExtractName.match_name crate pat f.item_meta.name)
      crate.fun_decls
  in
  let is_size_of id = Option.is_some (FunDecls.find_opt id size_ofs) in
  if FunDecls.cardinal size_ofs = 0 then crate
  else
    let bytes : integer_type -> int option = function
      | Signed I8 | Unsigned U8 -> Some 1
      | Signed I16 | Unsigned U16 -> Some 2
      | Signed I32 | Unsigned U32 -> Some 4
      | Signed I64 | Unsigned U64 -> Some 8
      | Signed I128 | Unsigned U128 -> Some 16
      | Signed Isize | Unsigned Usize -> None
    in
    let resolve =
      object
        inherit [_] map_statement as super

        method! visit_statement env st =
          match st.kind with
          | Call
              ( {
                  func =
                    FnOpRegular
                      {
                        kind = Fun id;
                        generics = { types = [ TScalar (TInteger ty) ]; _ };
                      };
                  args = [];
                  _;
                },
                dest,
                _ )
            when is_size_of id -> (
              match bytes ty with
              | None -> super#visit_statement env st
              | Some n ->
                  let kind = CInteger (UnsignedInteger (Usize, Z.of_int n)) in
                  let size : constant_expr = { kind; ty = mk_usize_ty } in
                  { st with kind = Assign (dest, Use (Constant size, NoRetag)) }
              )
          | _ -> super#visit_statement env st
      end
    in
    let fun_decls =
      FunDecls.map
        (fun (f : fun_decl) ->
          match f.body with
          | StructuredBody body ->
              let body =
                { body with body = resolve#visit_block () body.body }
              in
              { f with body = StructuredBody body }
          | _ -> f)
        crate.fun_decls
    in
    let crate = { crate with fun_decls } in
    let used = ref FunDeclId.TreeSet.empty in
    let uses =
      object
        inherit [_] iter_crate

        method! visit_fun_decl_id _ id =
          if is_size_of id then used := FunDeclId.TreeSet.add id !used
      end
    in
    (* The identifier of a declaration isn't a use of it *)
    FunDecls.iter
      (fun id d -> if not (is_size_of id) then uses#visit_fun_decl () d)
      crate.fun_decls;
    TraitImpls.iter (fun _ d -> uses#visit_trait_impl () d) crate.trait_impls;
    TraitDecls.iter (fun _ d -> uses#visit_trait_decl () d) crate.trait_decls;
    GlobalDecls.iter (fun _ d -> uses#visit_global_decl () d) crate.global_decls;
    let unused id = is_size_of id && not (FunDeclId.TreeSet.mem id !used) in
    let filter =
      object
        inherit [_] filter_decl_id
        method! visit_fun_decl_id _ id = if unused id then None else Some id
      end
    in
    {
      crate with
      fun_decls = FunDecls.filter (fun id _ -> not (unused id)) crate.fun_decls;
      declarations =
        Option.map (filter#visit_declaration_groups ()) crate.declarations;
    }

(** Handle the associated types which have lifetime parameters, such as
    [type Item<'a>].

    Charon turns the other associated types into parameters of their traits. We
    keep these ones as associated types.
    - If we know the implementation (it happens when we instantiate the
      signature of a generic function, or the fields of a generic type) we
      replace the associated type with its value.
    - Otherwise it behaves as a type variable. We drop the lifetimes, which
      would let the interpreter look for borrows in values of this type.

    We need to do so whenever we apply a substitution. We leave the lifetimes in
    the signatures, because the first case needs them. *)
let resolve_lifetime_assoc_types (crate : crate) : crate =
  let resolve (ty : ty) : ty =
    match ty with
    | TTraitType (_, _, generics)
      when not (TypesUtils.generic_args_only_regions generics) -> ty
    | TTraitType ({ kind = TraitImpl impl_ref; _ }, type_id, generics) -> (
        match TraitImpls.find_opt impl_ref.id crate.trait_impls with
        | None -> ty
        | Some impl -> (
            match AssocTypeId.Map.find_opt type_id impl.types with
            | Some { binder_params; binder_value }
              when List.length binder_params.regions
                   = List.length generics.regions ->
                let subst =
                  Charon.Substitute.make_subst_from_generics impl.generics
                    impl_ref.generics (TraitImpl impl_ref)
                in
                let visitor = Substitute.st_substitute_visitor in
                let binder =
                  visitor#visit_binder visitor#visit_ty subst
                    { binder_params; binder_value = binder_value.value }
                in
                Substitute.apply_args_to_binder generics
                  Substitute.ty_substitute binder
            | _ -> ty))
    | TTraitType (trait_ref, type_id, _) ->
        TTraitType (trait_ref, type_id, TypesUtils.empty_generic_args)
    | _ -> ty
  in
  let is_lifetime_type (t : trait_assoc_ty binder) =
    t.binder_params.regions <> []
  in
  if
    List.exists
      (fun (d : trait_decl) ->
        AssocTypeId.Map.exists (fun _ t -> is_lifetime_type t) d.types)
      (TraitDecls.values crate.trait_decls)
  then (
    Charon.Substitute.resolve_trait_type := resolve;
    let visitor =
      object
        inherit [_] map_statement as super

        method! visit_TTraitType env trait_ref type_id generics =
          resolve (super#visit_TTraitType env trait_ref type_id generics)
      end
    in
    let update (f : fun_decl) : fun_decl =
      match f.body with
      | StructuredBody body ->
          let locals =
            List.map
              (fun (l : local) ->
                { l with local_ty = visitor#visit_ty () l.local_ty })
              body.locals.locals
          in
          {
            f with
            body =
              StructuredBody
                {
                  body with
                  locals = { body.locals with locals };
                  body = visitor#visit_block () body.body;
                };
          }
      | _ -> f
    in
    { crate with fun_decls = FunDecls.map update crate.fun_decls })
  else crate

(** Recover [Box::new] from the code of [vec![a, b]] in MIR from a dependency.
    Charon only recognizes the code before optimizations:

    {[
      b = Box::<[T; 2]>::new_uninit();
      ( *b ).value.0 = [a, b];
      b' = move b;
      x = Box::assume_init(move b')

        ~~>

      tmp = [a, b];
      x = Box::new(move tmp)
    ]}

    We only do this if this is all that uses the box, besides the cleanups. The
    box is allocated later, which nobody can see: we don't model the failure of
    allocations. *)
let recover_vec_boxes (crate : crate) : crate =
  let find name =
    let pattern = NameMatcher.parse_pattern ("alloc::boxed::" ^ name) in
    List.find_opt
      (fun (d : fun_decl) ->
        ExtractName.match_name crate pattern d.item_meta.name)
      (FunDecls.values crate.fun_decls)
  in
  match
    ( find "{alloc::boxed::Box<@T>}::new_uninit",
      find
        "{alloc::boxed::Box<core::mem::maybe_uninit::MaybeUninit<@T>>}::assume_init"
    )
  with
  | ( Some
        ({
           generics = { types = [ param ]; trait_clauses = []; regions = []; _ };
           signature =
             { output = TAdt { generics = { types = [ _ ]; _ }; _ }; _ };
           _;
         } as new_uninit),
      Some assume_init ) ->
      let exception Unsupported in
      let callers = ref [] in
      let new_, declared =
        match find "{alloc::boxed::Box<@T>}::new" with
        | Some d -> (d, FunDeclId.TreeMap.empty)
        | None ->
            let elem = TVar (Free param.index) in
            let output =
              match new_uninit.signature.output with
              | TAdt r ->
                  TAdt
                    { r with generics = { r.generics with types = [ elem ] } }
              | ty -> ty
            in
            let name =
              match List.rev new_uninit.item_meta.name with
              | PeIdent (_, d) :: parent ->
                  List.rev (PeIdent ("new", d) :: parent)
              | name -> List.rev name
            in
            let def_id =
              FunDeclId.of_int
                (List.fold_left
                   (fun n (id, _) -> max n (FunDeclId.to_int id + 1))
                   0
                   (FunDeclId.Map.bindings crate.fun_decls))
            in
            let d =
              {
                new_uninit with
                def_id;
                item_meta =
                  { new_uninit.item_meta with name; diagnostic_item = None };
                signature =
                  { new_uninit.signature with inputs = [ elem ]; output };
              }
            in
            (d, FunDeclId.TreeMap.singleton def_id d)
      in
      let is_call (d : fun_decl) (call : call) =
        match call.func with
        | FnOpRegular { kind = Fun id; _ } -> id = d.def_id
        | _ -> false
      in
      let update_body (body : expr_body) : expr_body option =
        (* Statements that mention each local, without the cleanups *)
        let uses = Hashtbl.create 16 in
        (* Where the boxes come from *)
        let boxes = ref [] in
        let moves = Hashtbl.create 16 in
        let writes = Hashtbl.create 16 in
        let inits = Hashtbl.create 16 in
        let written (p : place) : local_id option =
          match p.kind with
          | PlaceProjection
              ( {
                  kind =
                    PlaceProjection
                      ( {
                          kind =
                            PlaceProjection ({ kind = PlaceLocal b; _ }, Deref);
                          _;
                        },
                        Field (_, value) );
                  _;
                },
                Field (_, inner) )
            when FieldId.to_int value = 1 && FieldId.to_int inner = 0 -> Some b
          | _ -> None
        in
        let visitor =
          object
            inherit [_] iter_statement as super
            method! visit_Drop _ _ _ _ _ = ()
            method! visit_StorageLive _ _ = ()
            method! visit_StorageDead _ _ = ()

            method! visit_Call env call dest _ =
              super#visit_call env call;
              super#visit_place env dest

            method! visit_local_id _ id =
              Hashtbl.replace uses id
                (1 + Option.value ~default:0 (Hashtbl.find_opt uses id))

            method! visit_statement env st =
              (match st.kind with
              | Call (call, { kind = PlaceLocal b; _ }, _)
                when is_call new_uninit call -> boxes := (b, call) :: !boxes
              | Call
                  ( ({ args = [ Move { kind = PlaceLocal b; _ } ]; _ } as call),
                    _,
                    _ )
                when is_call assume_init call -> Hashtbl.add inits b ()
              | Assign
                  ( { kind = PlaceLocal b'; _ },
                    Use (Move { kind = PlaceLocal b; _ }, _) ) ->
                  Hashtbl.add moves b b'
              | Assign (p, _) ->
                  Option.iter (fun b -> Hashtbl.add writes b ()) (written p)
              | _ -> ());
              super#visit_statement env st
          end
        in
        visitor#visit_block () body.body;
        let num_locals = ref (List.length body.locals.locals) in
        let extra = ref [] in
        (* For the names of a box: the variable for its value *)
        let values = ref LocalId.Map.empty in
        let add (b, (call : call)) =
          let rec chain names written b =
            let n = List.length (Hashtbl.find_all writes b) in
            let next =
              match (Hashtbl.find_all moves b, Hashtbl.find_all inits b) with
              | [ b' ], [] -> Some b'
              | [], [ () ] -> None
              | _ -> raise Unsupported
            in
            if Hashtbl.find_opt uses b <> Some (2 + n) || List.mem b names then
              raise Unsupported;
            let names, written = (b :: names, written + n) in
            match next with
            | Some b -> chain names written b
            | None -> if written = 1 then names else raise Unsupported
          in
          match chain [] 0 b with
          | exception Unsupported -> ()
          | names ->
              let ty =
                match call.func with
                | FnOpRegular { generics = { types = [ ty ]; _ }; _ } -> ty
                | _ -> [%craise] body.span "Unreachable"
              in
              let index = LocalId.of_int !num_locals in
              incr num_locals;
              let l = List.nth body.locals.locals (LocalId.to_int b) in
              extra := { l with index; local_ty = ty; name = None } :: !extra;
              let p = { kind = PlaceLocal index; ty } in
              List.iter (fun b -> values := LocalId.Map.add b p !values) names
        in
        List.iter add !boxes;
        if !extra = [] then None
        else
          let value (p : place) =
            match p.kind with
            | PlaceLocal b -> LocalId.Map.find_opt b !values
            | _ -> None
          in
          let visitor =
            object (self)
              inherit [_] map_statement

              method! visit_block env block =
                let update (st : statement) =
                  match st.kind with
                  | Call (_, b, _) when value b <> None -> []
                  | Assign (b, _) when value b <> None -> []
                  | Drop (b, _, _, _) when value b <> None -> []
                  | Assign (p, rv) -> (
                      match
                        Option.bind (written p) (fun b ->
                            LocalId.Map.find_opt b !values)
                      with
                      | Some value -> [ { st with kind = Assign (value, rv) } ]
                      | None -> [ self#visit_statement env st ])
                  | Call (({ args = [ Move b ]; _ } as call), dest, unwind)
                    when value b <> None ->
                      let value = Option.get (value b) in
                      let func =
                        FnOpRegular
                          {
                            kind = Fun new_.def_id;
                            generics =
                              { empty_generic_args with types = [ value.ty ] };
                          }
                      in
                      let call = { call with func; args = [ Move value ] } in
                      [ { st with kind = Call (call, dest, unwind) } ]
                  | _ -> [ self#visit_statement env st ]
                in
                {
                  block with
                  statements = List.concat_map update block.statements;
                }
            end
          in
          let locals =
            List.map
              (fun (l : local) ->
                if LocalId.Map.mem l.index !values then
                  { l with local_ty = mk_unit_ty }
                else l)
              body.locals.locals
          in
          Some
            {
              body with
              body = visitor#visit_block () body.body;
              locals = { body.locals with locals = locals @ List.rev !extra };
            }
      in
      let fun_decls =
        FunDecls.map
          (fun (f : fun_decl) ->
            match f.body with
            | StructuredBody body -> (
                match update_body body with
                | Some body ->
                    callers := f.def_id :: !callers;
                    { f with body = StructuredBody body }
                | None -> f)
            | _ -> f)
          crate.fun_decls
      in
      if !callers = [] then crate
      else
        let used = FunDeclId.TreeSet.singleton new_.def_id in
        let is_old = function
          | IdFun id -> id = new_uninit.def_id || id = assume_init.def_id
          | _ -> false
        in
        let crate =
          { crate with fun_decls }
          |> add_declared_methods used declared
          |> reorder_new_callees
               (FunDeclId.TreeMap.of_list
                  (List.map (fun id -> (id, [ IdFun new_.def_id ])) !callers))
        in
        if is_item_used crate is_old then crate else remove_items crate is_old
  | _ -> crate

let apply_passes (crate : crate) : crate =
  (* Passes that apply to the whole crate *)
  let crate =
    TypesUtils.erase_fn_types_regions_visitor#visit_crate false crate
  in
  let crate = recover_vec_boxes crate in
  let crate = recover_lifted_regions crate in
  let crate = desugar_array_indexing crate in
  let crate = normalize_closed_function_items crate in
  let crate = fix_nested_closure_regions crate in
  let crate = recover_static_capture crate in
  let crate = select_borrowed_as_deref_mut crate in
  let crate =
    {
      crate with
      fun_decls =
        FunDecls.map
          (fun f ->
            split_duplicated_temporaries f |> recover_reborrowed_operands)
          crate.fun_decls;
    }
  in
  let crate = inline_closures crate in
  let crate = remove_unused_try_trait crate in
  let crate = inline_closure_users crate in
  let crate, called = split_adapters crate in
  let crate = inline_closure_calls called crate in
  let crate = skip_unused_callback_impls crate in
  let crate = split_iterators crate in
  let crate =
    if !Config.opt_backend = Some Lean then recover_slice_patterns crate
    else crate
  in
  let crate = ClosureRegions.relate_closure_regions crate in
  let crate = resolve_scalar_sizes crate in
  let crate = update_array_default crate in
  let crate = anon_consts_to_calls crate in
  (* Passes that apply to individual function bodies *)
  let function_passes =
    [
      ("fix_closure_signature_regions", fix_closure_signature_regions);
      ("recover_flatten_array_regions", recover_flatten_array_regions);
      ("fix_anon_const_initializers", fix_anon_const_initializers);
      ("resolve_vtable_calls", resolve_vtable_calls);
      ("erase_body_regions", erase_body_regions);
      ("remove_unreachable", remove_unreachable);
      ("resolve_forward_breaks", resolve_forward_breaks);
      ("update_loop", update_loops);
      ("distribute_loop_cleanup", distribute_loop_cleanup);
      ("end_references_after_loops", end_references_after_loops);
      ("remove_useless_joins", remove_useless_joins);
      ("split_moved_structures", split_moved_structures);
      ("end_temporaries", end_temporaries);
      ("end_before_loops", end_before_loops);
      ( "remove_shallow_borrows_storage_live_dead",
        remove_shallow_borrows_storage_live_dead );
      ("fold_promoted_rows", fold_promoted_rows);
      (* [remove_useless_joins] also duplicates statements *)
      ("split_duplicated_temporaries", fun _ -> split_duplicated_temporaries);
      ("inline_mutable_dereferences", inline_mutable_dereferences);
      ("recover_checked_operations", recover_checked_operations);
      ("index_mutably_before_writes", index_mutably_before_writes);
      ("remove_metadata_calls", remove_metadata_calls);
      ("reuse_matched_elements", reuse_matched_elements);
      ("recover_literal_and_slice_metadata", recover_literal_and_slice_metadata);
      ("simplify_panics", simplify_panics);
      ("read_globals_in_place", read_globals_in_place);
      ("decompose_global_accesses", decompose_global_accesses);
      ("borrow_globals_before_loops", borrow_globals_before_loops);
      ("refresh_statement_ids", refresh_statement_ids);
    ]
  in
  (* Attempt to apply a pass: if it fails we replace the body by [None] *)
  let apply_function_pass (pass_name : string)
      (pass : crate -> fun_decl -> fun_decl) (f : fun_decl) =
    try
      let f = pass crate f in
      [%ltrace
        let env = Print.crate_to_fmt_env crate in
        "After applying [" ^ pass_name ^ "]:\n"
        ^ Print.fun_decl_to_string env "" " " f];
      f
    with CFailure e ->
      (* The error was already registered, we don't need to register it twice.
         However, we replace the body of the function, and save an error to
         report to the user the fact that we will ignore the function body *)
      let fmt = Print.crate_to_fmt_env crate in
      let name = Print.name_to_string fmt f.item_meta.name in
      [%save_error] f.item_meta.span
        ("Ignoring the body of '" ^ name ^ "' because of previous error");
      let msg =
        Errors.format_error_message_with_file_line e.file e.line e.span e.msg
      in
      { f with body = ErrorBody { span = f.item_meta.span; msg } }
  in
  let fun_decls : fun_decl FunDecls.t =
    let num_decls = FunDecls.cardinal crate.fun_decls in
    ProgressBar.with_reporter num_decls "Applied prepasses: " (fun report ->
        FunDecls.map
          (fun f ->
            [%ltrace
              let env = Print.crate_to_fmt_env crate in
              "Before applying the prepasses:\n"
              ^ Print.fun_decl_to_string env "" " " f];
            let f : fun_decl =
              List.fold_left
                (fun f (name, pass) -> apply_function_pass name pass f)
                f function_passes
            in
            report 1;
            f)
          crate.fun_decls)
  in
  let crate = { crate with fun_decls } in
  let crate = strip_unnecessary_target_suffixes crate in
  let crate = filter_marker_traits crate in
  let crate = filter_type_aliases crate in
  let crate = UnusedAssocTypes.remove_unused_assoc_types crate in
  let crate = remove_vtables crate in
  let crate =
    if !Config.opt_backend = Some Lean then model_str_patterns crate else crate
  in
  let crate = rename_type_vars crate in
  let crate = simplify_trait_calls crate in
  let crate = resolve_lifetime_assoc_types crate in
  let crate = OwnNestedBorrows.own_borrowed_fields crate in
  let crate = OwnNestedBorrows.own_nested_borrows crate in
  let crate = ReadOnlyBorrows.share_read_only_borrows crate in
  let crate =
    let crate' =
      NestedClosures.copy_captured_closures crate
      |> NestedClosures.borrow_closure_params
    in
    if crate' == crate then crate
    else
      {
        crate' with
        fun_decls = FunDecls.map (refresh_statement_ids crate') crate'.fun_decls;
      }
  in
  let crate =
    ClosureRegions.remove_unused_closure_regions
      (NestedClosures.holds_mut_ref crate)
      crate
  in
  let crate =
    let crate' = BorrowedParams.copy_for_borrows crate in
    if crate' == crate then crate
    else
      {
        crate' with
        fun_decls = FunDecls.map (refresh_statement_ids crate') crate'.fun_decls;
      }
  in
  let crate =
    if !Config.opt_backend = Some Lean then BorrowedElements.select_models crate
    else crate
  in
  [%ltrace "After pre-passes:\n" ^ Print.crate_to_string crate ^ "\n"];
  crate
