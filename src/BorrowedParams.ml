(** Copies of generic functions for mutable borrows. *)

open Types
open LlbcAst
open Charon.GAstUtils

(** Consider:
    {[
      trait Context<T> { fn context(self, m: &str) -> Result<T, Error>; }
      impl<T> Context<T> for Option<T> { .. }

      fn clear(file: &mut [u8], at: usize) -> Result<(), Error> {
        file.get_mut(at).context("too short")?[0] = 0;
        Ok(())
      }
    ]}
    The call takes [T] as [&'a mut u8]. The caller needs a function for ['a],
    which says what the borrow in the argument contains in the end, given what
    the one in the result contains. The definition of [context] knows nothing
    about ['a], so its translation doesn't return such a function, and the call
    was ill-typed.

    We give such a call a copy of the function, where [T] stands for [&'a mut T]
    and ['a] is one more lifetime parameter. This is an instance of the
    function: it has the same body, and the caller passes the same value. So the
    interpreter derives the backward function from the body, as for any other
    function. If there is no body, the copy is one more unknown function, of the
    type that the caller expects.

    We leave out the functions of which the library has a model, and those which
    require a trait of [T]. *)

module Key = struct
  type t = fun_decl_id * int list [@@deriving show, ord]
end

module KeyMap = Map.Make (Key)

let is_mut_borrow (ty : ty) : bool =
  match ty with
  | TRef (_, _, RMut) -> true
  | _ -> false

(** Do the predicates of a function mention a type parameter? *)
let constrained (generics : generic_params) (var : type_var_id) : bool =
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_type_var_id _ id =
        if TypeVarId.compare_id id var = 0 then raise Utils.Found

      method! visit_ty env ty = super#visit_ty env ty
    end
  in
  try
    List.iter (visitor#visit_trait_param ()) generics.trait_clauses;
    List.iter
      (visitor#visit_region_binder
         (fun env x -> visitor#visit_trait_type_constraint env x)
         ())
      generics.trait_type_constraints;
    false
  with Utils.Found -> true

(** Replace the parameters at these positions by mutable borrows of them. *)
let instantiate (f : fun_decl) (id : fun_decl_id) (positions : int list) :
    fun_decl =
  let next_region =
    List.fold_left
      (fun n (r : region_param) -> max n (RegionId.to_int r.index + 1))
      0 f.generics.regions
  in
  let regions =
    List.mapi (fun i p -> (p, RegionId.of_int (next_region + i))) positions
  in
  let vars =
    List.mapi
      (fun i (v : type_param) ->
        Option.map (fun r -> (v.index, r)) (List.assoc_opt i regions))
      f.generics.types
    |> List.filter_map Fun.id
  in
  let subst (erase : bool) : Charon.Substitute.subst =
    let sb = Charon.Substitute.empty_free_sb_subst in
    Charon.Substitute.subst_free_vars
      {
        sb with
        ty_sb_subst =
          (fun v ->
            match List.assoc_opt v vars with
            | Some r ->
                TRef
                  ( (if erase then RErased else RVar (Free r)),
                    TVar (Free v),
                    RMut )
            | None -> TVar (Free v));
      }
  in
  let sg = subst false in
  let signature =
    {
      f.signature with
      inputs = List.map (Charon.Substitute.ty_substitute sg) f.signature.inputs;
      output = Charon.Substitute.ty_substitute sg f.signature.output;
    }
  in
  let params =
    List.map
      (fun (_, index) : region_param ->
        {
          index;
          name = None;
          variance = VaUnknown;
          mutability = LtUnknown;
          late_bound = false;
        })
      regions
  in
  let body =
    match f.body with
    | StructuredBody body ->
        StructuredBody
          (Charon.Substitute.expr_body_substitute (subst true) body)
    | body -> body
  in
  let suffix =
    match positions with
    | [ 0 ] when List.length f.generics.types = 1 -> "_borrowed"
    | _ -> "_borrowed" ^ String.concat "_" (List.map string_of_int positions)
  in
  let name =
    match List.rev f.item_meta.name with
    | PeIdent (name, d) :: rest -> List.rev (PeIdent (name ^ suffix, d) :: rest)
    | _ -> f.item_meta.name @ [ PeIdent ("borrowed", Disambiguator.zero) ]
  in
  {
    def_id = id;
    item_meta = { f.item_meta with name };
    generics = { f.generics with regions = f.generics.regions @ params };
    signature;
    src = NormalFun;
    body;
  }

let copy_for_borrows (crate : crate) : crate =
  let builtins = ExtractBuiltin.builtin_funs_map () in
  let has_model (f : fun_decl) =
    (not f.item_meta.is_local)
    && ExtractName.NameMatcherMap.mem
         (Charon.NameMatcher.ctx_from_crate crate)
         f.item_meta.name builtins
  in
  let next_id =
    ref
      (List.fold_left
         (fun n (id, _) -> max n (FunDeclId.to_int id + 1))
         0
         (FunDeclId.Map.bindings crate.fun_decls))
  in
  let copies = ref KeyMap.empty in
  let todo = Queue.create () in
  (* The positions of the parameters that a call instantiates with borrows *)
  let positions_of (id : fun_decl_id) (types : ty list) : int list option =
    match FunDecls.find_opt id crate.fun_decls with
    | None -> None
    | Some f ->
        let positions =
          List.mapi (fun i ty -> if is_mut_borrow ty then Some i else None) types
          |> List.filter_map Fun.id
        in
        let free i =
          let v = List.nth f.generics.types i in
          not (constrained f.generics v.index)
        in
        let usable =
          match f.body with
          | StructuredBody _ | OpaqueBody | MissingBody -> true
          | _ -> false
        in
        if positions <> [] && usable && List.for_all free positions
           && not (has_model f)
        then Some positions
        else None
  in
  let copy_of (id : fun_decl_id) (positions : int list) : fun_decl_id =
    match KeyMap.find_opt (id, positions) !copies with
    | Some (id', _) -> id'
    | None ->
        let id' = FunDeclId.of_int !next_id in
        incr next_id;
        copies := KeyMap.add (id, positions) (id', ()) !copies;
        Queue.add (id, positions, id') todo;
        id'
  in
  let visitor =
    object
      inherit [_] map_statement as super

      (* Only direct calls: the type of a function which is used as a value
         names the function too *)
      method! visit_call env (c : call) =
        let c = super#visit_call env c in
        match c.func with
        | FnOpRegular { kind = Fun id; generics } -> (
            match positions_of id generics.types with
            | None -> c
            | Some positions ->
                let regions, types =
                  List.mapi
                    (fun i ty ->
                      match ty with
                      | TRef (r, ty, RMut) when List.mem i positions ->
                          (Some r, ty)
                      | _ -> (None, ty))
                    generics.types
                  |> List.split
                in
                let regions =
                  generics.regions @ List.filter_map Fun.id regions
                in
                {
                  c with
                  func =
                    FnOpRegular
                      {
                        kind = Fun (copy_of id positions);
                        generics = { generics with regions; types };
                      };
                })
        | _ -> c
    end
  in
  let visit (f : fun_decl) : fun_decl =
    match f.body with
    | StructuredBody body ->
        let body = { body with body = visitor#visit_block () body.body } in
        { f with body = StructuredBody body }
    | _ -> f
  in
  let fun_decls = FunDecls.map visit crate.fun_decls in
  let made = ref [] in
  while not (Queue.is_empty todo) do
    let id, positions, id' = Queue.pop todo in
    let f = Option.get (FunDecls.find_opt id crate.fun_decls) in
    (* The copy itself can pass the borrows on *)
    made := (id, id', visit (instantiate f id' positions)) :: !made
  done;
  if !made = [] then crate
  else
    let fun_decls =
      FunDeclId.Map.of_list
        (FunDeclId.Map.bindings fun_decls
        @ List.map (fun (_, id', f) -> (id', Ok f)) !made)
    in
    let copies_of ids =
      List.concat_map
        (fun id ->
          List.filter_map
            (fun (id0, id', _) -> if id0 = id then Some id' else None)
            !made)
        ids
    in
    let declarations =
      Option.map
        (List.concat_map (fun (g : declaration_group) ->
             match g with
             | FunGroup (NonRecGroup id) ->
                 g
                 :: List.map
                      (fun id' : declaration_group -> FunGroup (NonRecGroup id'))
                      (copies_of [ id ])
             | FunGroup (RecGroup ids) -> (
                 match copies_of ids with
                 | [] -> [ g ]
                 | ids' -> [ g; FunGroup (RecGroup ids') ])
             | _ -> [ g ]))
        crate.declarations
    in
    { crate with fun_decls; declarations }
