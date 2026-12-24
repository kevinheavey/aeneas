(** Closures which capture another closure.

    Consider:
    {[
      fn f(out: &mut Vec<u32>) {
        let mut push = |x| out.push(x);
        each(|x| push(x + 1));
      }
    ]}
    The second closure keeps a mutable borrow of the first one, which itself
    keeps a mutable borrow:
    {[
      struct closure0<'a> { out: &'a mut Vec<u32> }
      struct closure1<'a, 'b> { push: &'b mut closure0<'a> }
    ]}
    We don't support such nested mutable borrows. But a closure never changes a
    reference that it keeps: if the source code assigns to a captured variable
    whose type is a reference, the closure keeps a borrow of that variable. So,
    if all the fields of [closure0] are references, then [closure1] can only
    change what is behind them, and it may keep its own copy of [closure0],
    whose references are reborrowed from the original ones:
    {[
      struct closure1<'b> { push: closure0<'b> }

      // Before: closure1 { push: &mut push }
      closure1 { push: closure0 { out: &mut *push.out } }
    ]}
    The original closure is borrowed as long as [closure1] is live, as before.

    We leave a closure as it is if its methods use the captured borrow in
    another way than by going through it. *)

open Types
open TypesUtils
open Expressions
open LlbcAst
open Charon.GAstUtils

exception Unsupported

let is_closure (crate : crate) (id : TypeDeclId.id) : type_decl option =
  match TypeDecls.find_opt id crate.type_decls with
  | Some ({ src = ClosureType _; kind = Struct _; _ } as d) -> Some d
  | _ -> None

let fields_of (d : type_decl) : field list =
  match d.kind with
  | Struct fields -> fields
  | _ -> raise Unsupported

(** Does a closure hold a mutable reference, maybe in another closure? *)
let rec holds_mut_ref (crate : crate) (d : type_decl) : bool =
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_ty env ty =
        (match ty with
        | TRef (_, _, RMut) -> raise Utils.Found
        | TAdt { id; builtin = None; _ } -> (
            match is_closure crate id with
            | Some d when holds_mut_ref crate d -> raise Utils.Found
            | _ -> ())
        | _ -> ());
        super#visit_ty env ty
    end
  in
  try
    List.iter (fun (f : field) -> visitor#visit_ty () f.field_ty) (fields_of d);
    false
  with Utils.Found -> true

(** Does the closure only hold references? If yes, return the region parameters
    which only are the regions of its mutable references. *)
let rec reborrowed_regions (crate : crate) (d : type_decl) :
    RegionId.Set.t option =
  let reborrowed = ref RegionId.Set.empty in
  let others = ref RegionId.Set.empty in
  let add set = function
    | RVar (Free id) -> set := RegionId.Set.add id !set
    | _ -> ()
  in
  let visitor =
    object
      inherit [_] iter_ty
      method! visit_region _ r = add others r
    end
  in
  let visit_field (f : field) =
    match f.field_ty with
    | TRef (r, ty, RMut) ->
        add reborrowed r;
        visitor#visit_ty () ty
    | TRef (_, _, RShared) -> visitor#visit_ty () f.field_ty
    | TAdt { id; builtin = None; generics } -> (
        match is_closure crate id with
        | None -> raise Unsupported
        | Some d -> (
            match reborrowed_regions crate d with
            | None -> raise Unsupported
            | Some inner ->
                List.iter2
                  (fun (p : region_param) r ->
                    add
                      (if RegionId.Set.mem p.index inner then reborrowed
                       else others)
                      r)
                  d.generics.regions generics.regions;
                List.iter (visitor#visit_ty ()) generics.types))
    | _ -> raise Unsupported
  in
  try
    List.iter visit_field (fields_of d);
    if RegionId.Set.disjoint !reborrowed !others then Some !reborrowed else None
  with Unsupported -> None

(** The fields which are mutable borrows of a closure that only holds
    references, with their new types. *)
let captured_closures (crate : crate) (d : type_decl) :
    (int * type_decl_ref) list =
  match d.kind with
  | Struct fields when Option.is_some (is_closure crate d.def_id) ->
      List.mapi (fun i f -> (i, f)) fields
      |> List.filter_map (fun (i, (f : field)) ->
             match f.field_ty with
             | TRef (r, TAdt ({ id; builtin = None; generics } as tref), RMut)
               -> (
                 match is_closure crate id with
                 | None -> None
                 | Some d ->
                     Option.map
                       (fun reborrowed ->
                         let regions =
                           List.map2
                             (fun (p : region_param) r' ->
                               if RegionId.Set.mem p.index reborrowed then r
                               else r')
                             d.generics.regions generics.regions
                         in
                         (i, { tref with generics = { generics with regions } }))
                       (reborrowed_regions crate d))
             | _ -> None)
  | _ -> []

(** Change a closure type: raises {!Unsupported} if its fields are used in
    another way. *)
let update_closure (crate : crate) (closure : type_decl)
    (captured : (int * type_decl_ref) list) : crate =
  let captured_ty i =
    Option.map
      (fun tref -> ty_erase_regions (TAdt tref))
      (List.assoc_opt i captured)
  in
  (* The new type of the field, as seen from the type of the closure *)
  let field_ty (ty : ty) i : ty option =
    match ty with
    | TAdt { id; builtin = None; generics } when id = closure.def_id ->
        Option.map
          (fun ty ->
            let subst =
              Charon.Substitute.make_subst_from_generics closure.generics
                generics Self
            in
            ty_erase_regions
              (Charon.Substitute.st_substitute_visitor#visit_ty subst ty))
          (captured_ty i)
    | _ -> None
  in
  let update_place (p : place) : place =
    let rec update (p : place) : place =
      match p.kind with
      | PlaceProjection
          ( { kind = PlaceProjection (base, (Field (None, i) as proj)); _ },
            Deref ) -> (
          match field_ty base.ty (FieldId.to_int i) with
          | Some ty -> { kind = PlaceProjection (update base, proj); ty }
          | None -> update_sub p)
      | PlaceProjection (base, Field (None, i))
        when Option.is_some (field_ty base.ty (FieldId.to_int i)) ->
          (* The borrow itself is moved or reborrowed *)
          raise Unsupported
      | _ -> update_sub p
    and update_sub p =
      match p.kind with
      | PlaceProjection (sub, proj) ->
          { p with kind = PlaceProjection (update sub, proj) }
      | _ -> p
    in
    update p
  in
  let update_body (f : fun_decl) (body : expr_body) : expr_body =
    let new_locals = ref [] in
    let _, gen =
      LocalId.mk_stateful_generator_starting_at_id
        (LocalId.of_int (List.length body.locals.locals))
    in
    let update_places =
      object
        inherit [_] map_statement
        method! visit_place _ p = update_place p
      end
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
      (* Introduce a variable for a value *)
      let bind (ty : ty) (rv : rvalue) : operand =
        let index = gen () in
        let local_ty = ty_erase_regions ty in
        new_locals :=
          {
            index;
            local_ty;
            name = None;
            span = f.item_meta.span;
            is_mutable = true;
            borrowck_constraints = [];
            drop_flag_for = None;
          }
          :: !new_locals;
        push (StorageLive index);
        let p = { kind = PlaceLocal index; ty = local_ty } in
        push (Assign (p, rv));
        Move p
      in
      (* Reborrow a value of type [ty], which is a reference or a closure *)
      let rec reborrow (p : place) : operand =
        match p.ty with
        | TRef (_, ty, kind) ->
            let metadata =
              match ty with
              | TSlice _ | TAdt { builtin = Some TStr; _ } ->
                  Read
                    {
                      kind = PlaceProjection (p, PtrMetadata);
                      ty = mk_usize_ty;
                    }
              | TDynTrait _ | TVar _ | TTraitType _ -> raise Unsupported
              | _ -> Constant ExpressionsUtils.mk_unit_const
            in
            let target = { kind = PlaceProjection (p, Deref); ty } in
            bind p.ty
              (RvRef (target, (if kind = RMut then BMut else BShared), metadata))
        | TAdt ({ id; generics; _ } as tref) -> (
            match is_closure crate id with
            | None -> raise Unsupported
            | Some d ->
                let subst =
                  Charon.Substitute.make_subst_from_generics d.generics generics
                    Self
                in
                let fields =
                  List.mapi
                    (fun i (f : field) ->
                      let ty =
                        ty_erase_regions
                          (Charon.Substitute.st_substitute_visitor#visit_ty
                             subst f.field_ty)
                      in
                      reborrow
                        {
                          kind =
                            PlaceProjection (p, Field (None, FieldId.of_int i));
                          ty;
                        })
                    (fields_of d)
                in
                bind p.ty (Aggregate (AggregatedAdt (tref, None, None), fields))
            )
        | _ -> raise Unsupported
      in
      let st =
        match st.kind with
        | Assign (dest, Aggregate ((AggregatedAdt (tref, _, _) as kind), ops))
          when tref.builtin = None && tref.id = closure.def_id ->
            let ops =
              List.mapi
                (fun i (op : operand) ->
                  if Option.is_none (List.assoc_opt i captured) then op
                  else
                    match op with
                    | Move p | Copy (p, _) -> (
                        match p.ty with
                        | TRef (_, ty, RMut) ->
                            reborrow { kind = PlaceProjection (p, Deref); ty }
                        | _ -> raise Unsupported)
                    | _ -> raise Unsupported)
                ops
            in
            { st with kind = Assign (dest, Aggregate (kind, ops)) }
        | _ -> st
      in
      List.rev (st :: !new_statements)
    in
    let block = update_places#visit_block () body.body in
    let block = LlbcAstUtils.map_statement transform block in
    {
      body with
      body = block;
      locals =
        { body.locals with locals = body.locals.locals @ List.rev !new_locals };
    }
  in
  let fields =
    List.mapi
      (fun i (f : field) ->
        match List.assoc_opt i captured with
        | Some tref -> { f with field_ty = TAdt tref }
        | None -> f)
      (fields_of closure)
  in
  let type_decls =
    TypeDecls.map
      (fun (d : type_decl) ->
        if d.def_id = closure.def_id then { d with kind = Struct fields } else d)
      crate.type_decls
  in
  let fun_decls =
    FunDecls.map
      (fun (f : fun_decl) ->
        match f.body with
        | StructuredBody body ->
            { f with body = StructuredBody (update_body f body) }
        | _ -> f)
      crate.fun_decls
  in
  { crate with type_decls; fun_decls }

(** Let the closures which capture another closure keep a copy of it, instead of
    a mutable borrow: see the comments at the top of the file. *)
let copy_captured_closures (crate : crate) : crate =
  (* The order doesn't matter: if we handle a captured closure later, we also
     update the copies that we introduced. *)
  TypeDecls.fold
    (fun id _ crate ->
      match TypeDecls.find_opt id crate.type_decls with
      | None -> crate
      | Some d -> (
          match captured_closures crate d with
          | [] -> crate
          | captured -> (
              try update_closure crate d captured with Unsupported -> crate)))
    crate.type_decls crate

(** Let functions borrow the closures that they receive by value.

    Consider:
    {[
      fn each<F: FnMut(u32)>(n: u32, mut f: F) {
        for i in 0..n { f(i) }
      }

      each(3, |x| out.push(x));
    ]}
    The closure keeps a mutable borrow of [out], whose final value is in the
    final state of the closure. But [each] drops the closure at its end: its
    translation doesn't return this state, as the function doesn't know that
    there may be a borrow in [F]. So we translate the function as if it was:
    {[
      fn each<F: FnMut(u32)>(n: u32, f: &mut F) {
        for i in 0..n { f(i) }
      }

      each(3, &mut |x| out.push(x));
    ]}
    This means the same if [each] only calls the closure and drops it at the end
    (we don't model what destructors do).

    We only change a function if one of its callers gives it a closure with a
    mutable borrow, and if all the callers give it closures. *)
let borrow_closure_params (crate : crate) : crate =
  let is_fn_trait id =
    match TraitDecls.find_opt id crate.trait_decls with
    | Some { item_meta = { name; _ }; _ } -> (
        match List.rev name with
        | PeIdent (("Fn" | "FnMut" | "FnOnce"), _)
          :: PeIdent ("function", _)
          :: _ -> true
        | _ -> false)
    | None -> false
  in
  let count_var (var : TypeVarId.id) =
    object
      inherit [_] iter_ty
      val mutable count = 0
      method count = count
      method! visit_TVar _ v = if v = Free var then count <- count + 1
    end
  in
  (* The parameters of a function which are closures that it only calls, with
     their type variables *)
  let candidate (f : fun_decl) : (LocalId.id * TypeVarId.id) list =
    match (f.src, f.body) with
    | (NormalFun | InherentImplFun _), StructuredBody body ->
        List.mapi (fun i ty -> (LocalId.of_int (i + 1), ty)) f.signature.inputs
        |> List.filter_map (fun (local, ty) ->
               match ty with
               | TVar (Free var) ->
                   let in_signature = count_var var in
                   List.iter (in_signature#visit_ty ()) f.signature.inputs;
                   in_signature#visit_ty () f.signature.output;
                   (* In the clauses, it can only be the type which implements
                   [FnMut] *)
                   let in_clauses = count_var var in
                   in_clauses#visit_generic_params () f.generics;
                   let clauses =
                     List.filter
                       (fun (c : trait_param) ->
                         let tr = c.trait.binder_value in
                         is_fn_trait tr.id
                         &&
                         match tr.generics.types with
                         | TVar (Free var') :: _ -> var' = var
                         | _ -> false)
                       f.generics.trait_clauses
                   in
                   let is_param (p : place) = p.kind = PlaceLocal local in
                   let moved =
                     let visitor =
                       object
                         inherit [_] iter_statement as super

                         method! visit_operand env op =
                           (match op with
                           | (Move p | Copy (p, _)) when is_param p ->
                               raise Utils.Found
                           | _ -> ());
                           super#visit_operand env op

                         method! visit_Assign env dest rv =
                           if is_param dest then raise Utils.Found;
                           super#visit_Assign env dest rv

                         method! visit_Call env call dest unwind =
                           if is_param dest then raise Utils.Found;
                           super#visit_Call env call dest unwind
                       end
                     in
                     try
                       visitor#visit_block () body.body;
                       false
                     with Utils.Found -> true
                   in
                   if
                     in_signature#count = 1 && clauses <> []
                     && in_clauses#count = List.length clauses
                     && not moved
                   then Some (local, var)
                   else None
               | _ -> None)
    | _ -> []
  in
  let candidates =
    FunDecls.fold
      (fun id f candidates ->
        match candidate f with
        | [] -> candidates
        | params -> FunDeclId.TreeMap.add id params candidates)
      crate.fun_decls FunDeclId.TreeMap.empty
  in
  if FunDeclId.TreeMap.is_empty candidates then crate
  else
    (* Check the callers *)
    let useful = ref FunDeclId.TreeSet.empty in
    let discarded = ref FunDeclId.TreeSet.empty in
    let uses =
      object
        inherit [_] LlbcAstUtils.iter_crate as super

        method! visit_Call env call dest unwind =
          match call.func with
          | FnOpRegular { kind = Fun id; generics } ->
              (match FunDeclId.TreeMap.find_opt id candidates with
              | None -> ()
              | Some params ->
                  List.iter
                    (fun (local, var) ->
                      (match
                         List.nth_opt generics.types (TypeVarId.to_int var)
                       with
                      | Some (TAdt { id = ty; builtin = None; _ }) -> (
                          match is_closure crate ty with
                          | Some d ->
                              if holds_mut_ref crate d then
                                useful := FunDeclId.TreeSet.add id !useful
                          | None ->
                              discarded := FunDeclId.TreeSet.add id !discarded)
                      | _ -> discarded := FunDeclId.TreeSet.add id !discarded);
                      match
                        List.nth_opt call.args (LocalId.to_int local - 1)
                      with
                      | Some (Move { kind = PlaceLocal _; _ }) -> ()
                      | _ -> discarded := FunDeclId.TreeSet.add id !discarded)
                    params);
              super#visit_generic_args env generics;
              List.iter (super#visit_operand env) call.args;
              super#visit_place env dest;
              super#visit_block env unwind
          | _ -> super#visit_Call env call dest unwind

        method! visit_fun_decl env d =
          (* Ignore the identifier of the definition itself *)
          super#visit_fun_decl env { d with src = NormalFun }

        method! visit_fn_ptr env ptr =
          (match ptr.kind with
          | Fun id -> discarded := FunDeclId.TreeSet.add id !discarded
          | _ -> ());
          super#visit_fn_ptr env ptr

        method! visit_fun_decl_ref env r =
          discarded := FunDeclId.TreeSet.add r.id !discarded;
          super#visit_fun_decl_ref env r
      end
    in
    FunDecls.iter (fun _ d -> uses#visit_fun_decl () d) crate.fun_decls;
    TraitImpls.iter (fun _ d -> uses#visit_trait_impl () d) crate.trait_impls;
    let candidates =
      FunDeclId.TreeMap.filter
        (fun id _ ->
          FunDeclId.TreeSet.mem id !useful
          && not (FunDeclId.TreeSet.mem id !discarded))
        candidates
    in
    if FunDeclId.TreeMap.is_empty candidates then crate
    else
      let update_callee (f : fun_decl) (body : expr_body) params :
          fun_decl * expr_body =
        let next =
          List.fold_left
            (fun n (r : region_param) -> max n (RegionId.to_int r.index + 1))
            0 f.generics.regions
        in
        let regions =
          List.mapi
            (fun i _ ->
              ({
                 index = RegionId.of_int (next + i);
                 name = None;
                 variance = VaUnknown;
                 late_bound = true;
                 mutability = LtUnknown;
               }
                : region_param))
            params
        in
        let region_of local =
          List.combine params regions
          |> List.find_map (fun ((local', _), (r : region_param)) ->
                 if local = local' then Some (RVar (Free r.index)) else None)
        in
        let inputs =
          List.mapi
            (fun i ty ->
              match region_of (LocalId.of_int (i + 1)) with
              | Some r -> TRef (r, ty, RMut)
              | None -> ty)
            f.signature.inputs
        in
        let is_param id = List.mem_assoc id params in
        let visitor =
          object
            inherit [_] map_statement as super

            method! visit_place env p =
              match p.kind with
              | PlaceLocal id when is_param id ->
                  let ty = TRef (RErased, p.ty, RMut) in
                  {
                    p with
                    kind = PlaceProjection ({ kind = PlaceLocal id; ty }, Deref);
                  }
              | _ -> super#visit_place env p

            method! visit_Drop env p fn kind unwind =
              match p.kind with
              | PlaceLocal id when is_param id -> Nop
              | _ -> super#visit_Drop env p fn kind unwind
          end
        in
        let locals =
          List.map
            (fun (l : local) ->
              if is_param l.index then
                { l with local_ty = TRef (RErased, l.local_ty, RMut) }
              else l)
            body.locals.locals
        in
        ( {
            f with
            generics =
              { f.generics with regions = f.generics.regions @ regions };
            signature = { f.signature with inputs };
          },
          {
            body with
            locals = { body.locals with locals };
            body = visitor#visit_block () body.body;
          } )
      in
      let update_caller (f : fun_decl) (body : expr_body) : expr_body =
        let new_locals = ref [] in
        let _, gen =
          LocalId.mk_stateful_generator_starting_at_id
            (LocalId.of_int (List.length body.locals.locals))
        in
        let next_region =
          let max_id = ref (-1) in
          let visitor =
            object
              inherit [_] iter_statement

              method! visit_RBody _ id =
                max_id := max !max_id (RegionId.to_int id)
            end
          in
          visitor#visit_block () body.body;
          fun () ->
            incr max_id;
            RBody (RegionId.of_int !max_id)
        in
        let transform (st : statement) : statement list =
          match st.kind with
          | Call
              ( ({ func = FnOpRegular ({ kind = Fun id; _ } as ptr); _ } as call),
                dest,
                unwind )
            when FunDeclId.TreeMap.mem id candidates ->
              let params = FunDeclId.TreeMap.find id candidates in
              let borrows = ref [] in
              let mk kind =
                {
                  span = st.span;
                  statement_id = StatementId.zero;
                  kind;
                  comments_before = [];
                }
              in
              let args =
                List.mapi
                  (fun i arg ->
                    match arg with
                    | Move p when List.mem_assoc (LocalId.of_int (i + 1)) params
                      ->
                        let index = gen () in
                        let local_ty = TRef (RErased, p.ty, RMut) in
                        new_locals :=
                          {
                            index;
                            local_ty;
                            name = None;
                            span = f.item_meta.span;
                            is_mutable = true;
                            borrowck_constraints = [];
                            drop_flag_for = None;
                          }
                          :: !new_locals;
                        let tmp = { kind = PlaceLocal index; ty = local_ty } in
                        borrows :=
                          mk
                            (Assign
                               ( tmp,
                                 RvRef
                                   ( p,
                                     BMut,
                                     Constant ExpressionsUtils.mk_unit_const )
                               ))
                          :: mk (StorageLive index) :: !borrows;
                        Move tmp
                    | _ -> arg)
                  call.args
              in
              let generics =
                {
                  ptr.generics with
                  regions =
                    ptr.generics.regions
                    @ List.map (fun _ -> next_region ()) params;
                }
              in
              let func = FnOpRegular { ptr with generics } in
              List.rev !borrows
              @ [
                  {
                    st with
                    kind = Call ({ call with func; args }, dest, unwind);
                  };
                ]
          | _ -> [ st ]
        in
        let block = LlbcAstUtils.map_statement transform body.body in
        {
          body with
          body = block;
          locals =
            {
              body.locals with
              locals = body.locals.locals @ List.rev !new_locals;
            };
        }
      in
      let update (f : fun_decl) : fun_decl =
        match f.body with
        | StructuredBody body ->
            let f, body =
              match FunDeclId.TreeMap.find_opt f.def_id candidates with
              | Some params -> update_callee f body params
              | None -> (f, body)
            in
            { f with body = StructuredBody (update_caller f body) }
        | _ -> f
      in
      { crate with fun_decls = FunDecls.map update crate.fun_decls }
