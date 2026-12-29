(** Implementations of traits which leave the mutable borrows of a structure at
    their places.

    Consider:
    {[
      trait Sink { fn put(&mut self, x: u32); }
      struct Writer<'a> { out: &'a mut Vec<u32>, count: usize }
      impl Sink for Writer<'_> {
        fn put(&mut self, x: u32) { self.out.push(x); self.count += 1; }
      }

      fn fill<S: Sink>(sink: &mut S) { sink.put(1); sink.put(2) }

      fn count(v: &mut Vec<u32>) -> usize {
        let mut w = Writer { out: v, count: 0 };
        fill(&mut w);
        w.count
      }
    ]}
    The structure holds a mutable borrow, so [fill::<Writer<'a>>] has a lifetime
    that the definition of [fill] doesn't know. [fill] gives back the new state
    of the structure, with the current value behind [w.out], but no backward
    function for ['a]. This function would say what the original borrow [v]
    contains in the end, given what the borrow in the final state of [w]
    contains. If [w.out] is still the borrow that we put there, then this is the
    same value, and the caller doesn't need [fill] to know it.

    [fill] itself can only change [w] with the methods of [Sink]. So we check
    that the methods of the implementation never store another borrow in the
    structure, for instance with an assignment or a call to [mem::swap]. We
    reject everything that we aren't sure about. *)

open Types
open TypesUtils
open Expressions
open LlbcAst
open Charon.GAstUtils

(** Functions of the standard library which receive a borrow to a place which
    itself holds borrows, and don't replace those *)
let keeping_functions : string list =
  [
    "core::option::{core::option::Option<@T>}::as_mut";
    "core::option::{core::option::Option<@T>}::as_deref_mut";
  ]

(* Not lazy: functions are translated in parallel, and two domains which force
   the same lazy value at once raise [CamlinternalLazy.Undefined]. *)
let patterns = List.map NameMatcher.parse_pattern keeping_functions

(** The regions are erased inside of the functions, but the analysis of the
    types needs some. We don't distinguish them. *)
let name_regions (ty : ty) : ty =
  let visitor =
    object
      inherit [_] map_ty
      method! visit_RErased _ = RVar (Free RegionId.zero)
    end
  in
  visitor#visit_ty () ty

(** May a value of this type hold mutable borrows? We don't know what a type
    variable stands for. *)
let may_hold_mut_borrows (infos : TypesAnalysis.type_infos) (ty : ty) : bool =
  let visitor =
    object
      inherit [_] iter_ty as super
      method! visit_TVar _ _ = raise Utils.Found
      method! visit_TTraitType _ _ _ _ = raise Utils.Found

      method! visit_ty env ty =
        match ty with
        | TDynTrait _ | TRawPtr _ | TFnPtr _ -> raise Utils.Found
        | _ -> super#visit_ty env ty
    end
  in
  ty_has_mut_borrows infos (name_regions ty)
  ||
  try
    visitor#visit_ty () ty;
    false
  with Utils.Found -> true

(** May a value of this type give access to a place which holds mutable borrows?

    We look for [&mut T], where [T] may hold mutable borrows. *)
let may_reach_mut_borrows (infos : TypesAnalysis.type_infos) (ty : ty) : bool =
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_TRef env r ty kind =
        if kind = RMut && may_hold_mut_borrows infos ty then raise Utils.Found;
        super#visit_TRef env r ty kind
    end
  in
  (TypesAnalysis.analyze_ty None infos (name_regions ty)).contains_nested_mut
  ||
  try
    visitor#visit_ty () ty;
    false
  with Utils.Found -> true

(** Check that a function doesn't replace a mutable borrow which it can reach
    through its arguments.

    [visited]: the functions that we are already checking. *)
let rec keeps_borrows (crate : crate) (infos : TypesAnalysis.type_infos)
    (visited : FunDeclId.TreeSet.t) (id : fun_decl_id) : bool =
  FunDeclId.TreeSet.mem id visited
  ||
  let visited = FunDeclId.TreeSet.add id visited in
  match FunDecls.find_opt id crate.fun_decls with
  | Some { body = StructuredBody body; _ } -> (
      let rec through_borrow (p : place) =
        match p.kind with
        | PlaceLocal _ -> false
        | PlaceGlobal _ -> true
        | PlaceProjection (_, Deref) -> true
        | PlaceProjection (p, _) -> through_borrow p
      in
      let check_write (p : place) =
        if through_borrow p && may_hold_mut_borrows infos p.ty then
          raise Utils.Found
      in
      let visitor =
        object
          inherit [_] iter_statement as super

          method! visit_Assign env p rv =
            check_write p;
            (match rv with
            | RawPtr (p, _, _) when may_hold_mut_borrows infos p.ty ->
                raise Utils.Found
            | _ -> ());
            super#visit_Assign env p rv

          method! visit_SetDiscriminant env p v =
            check_write p;
            super#visit_SetDiscriminant env p v

          method! visit_InlineAsm _ _ = raise Utils.Found

          method! visit_Call env call p _ =
            check_write p;
            let reaches =
              List.exists
                (fun (op : operand) ->
                  let ty =
                    match op with
                    | Copy (p, _) | Move p | Read p -> p.ty
                    | Constant c -> c.ty
                  in
                  may_reach_mut_borrows infos ty)
                call.args
            in
            (if reaches then
               match call.func with
               | FnOpRegular { kind = Fun id; _ } ->
                   let known =
                     match FunDecls.find_opt id crate.fun_decls with
                     | Some d ->
                         List.exists
                           (fun pattern ->
                             ExtractName.match_name crate pattern
                               d.item_meta.name)
                           patterns
                     | None -> false
                   in
                   if not (known || keeps_borrows crate infos visited id) then
                     raise Utils.Found
               | _ -> raise Utils.Found);
            super#visit_call env call
        end
      in
      try
        visitor#visit_block () body.body;
        true
      with Utils.Found -> false)
  | _ -> false

(** Check that the methods of an implementation leave the mutable borrows of the
    structure which implements the trait at their places, and don't lend them.
*)
let implementation_keeps_borrows (crate : crate)
    (infos : TypesAnalysis.type_infos) (id : trait_impl_id) : bool =
  match TraitImpls.find_opt id crate.trait_impls with
  | Some ({ impl_trait = { generics; _ }; _ } as impl) -> (
      match generics.types with
      | (TAdt { builtin = None; _ } as self) :: others ->
          let self_regions = ty_regions self in
          let mentions_self (ty : ty) =
            not
              (RegionId.Set.is_empty
                 (RegionId.Set.inter (ty_regions ty) self_regions))
          in
          (* The other arguments of the trait contain the associated types *)
          (not (List.exists mentions_self others))
          && impl.implied_trait_refs = []
          && TraitMethodId.Map.for_all
               (fun _ (m : fun_decl_ref binder) ->
                 let id = m.binder_value.id in
                 match FunDecls.find_opt id crate.fun_decls with
                 | Some d ->
                     (* We don't look at the names of the lifetimes, which are
                        different for each method *)
                     let regions_of_receiver, others =
                       match d.signature.inputs with
                       | TRef (_, ty, _) :: inputs when ty_is_adt ty ->
                           (ty_regions ty, inputs)
                       | inputs -> (RegionId.Set.empty, inputs)
                     in
                     let mentions (ty : ty) =
                       not
                         (RegionId.Set.is_empty
                            (RegionId.Set.inter (ty_regions ty)
                               regions_of_receiver))
                     in
                     (not (List.exists mentions (d.signature.output :: others)))
                     && (not (ty_has_mut_borrows infos d.signature.output))
                     && keeps_borrows crate infos FunDeclId.TreeSet.empty id
                 | None -> false)
               impl.methods
      | _ -> false)
  | _ -> false
