(** Functions that only write through the mutable borrows stored in a slice, an
    array or a vector.

    Consider:
    {[
      fn store(table: &mut [&mut [u32]], i: usize, j: usize, x: u32) {
        table[i][j] = x;
      }
    ]}

    The borrows inside [table] have their own lifetime. The interpreter gives
    them to a region abstraction of their own, and can neither join such
    abstractions in loops nor synthesize a backward function for a generic
    callee like [index_mut], whose definition doesn't know about this lifetime.

    But the function can't move a borrow out of [table]: Rust forbids to move
    out of a borrowed place. If it doesn't replace one either (by an assignment,
    or by calling a function such as [mem::swap] or [slice::swap]), then every
    place of [table] holds the same borrow at the end as at the beginning, and
    only the values behind these borrows changed. This is exactly how [table]
    would behave if it owned those values. So we translate the function as if it
    was:
    {[
      fn store(table: &mut [[u32]], i: usize, j: usize, x: u32)
    ]}
    (this is not valid Rust because [[u32]] is unsized, but the interpreter
    doesn't care: read it as [&mut [Box<[u32]>]]).

    The types of the translation don't change, because a borrow and the value
    behind it have the same translation. What disappears is the backward
    function for the lifetime of the inner borrows. As the places keep their
    borrows, it could only be the identity: the final value behind the i-th
    borrow is the i-th value that the function gives back.

    To make sure that no place gets another borrow, we recompute the types in
    the body of the function, starting from its inputs, with a mark on the
    borrows that we consider as owned. We give up if:
    - a value with a marked borrow meets a type where it isn't marked. In
      particular this happens if a borrow from elsewhere is stored in the table.
    - a call to a generic function receives marked borrows, and we don't know
      that this function leaves them at their places (see {!keeps_places})
    - a caller of the function doesn't consider the borrows as owned itself, for
      instance because it created the table

    When we give up on a function we leave it as it is.

    The table may also be the [Self] type of a trait:
    {[
      impl Rows for [&mut [u32]] {
        fn set(&mut self, i: usize, j: usize, x: u32) { self[i][j] = x; }
      }

      fn fill<R: Rows + ?Sized>(rows: &mut R) { rows.set(0, 1, 2) }
    ]}
    The implementation is then an implementation for [[[u32]]], if all its
    methods are such functions, and if all its uses are calls from such
    functions. These may give the table to generic functions like [fill]: as
    [[&mut [u32]]] is unsized, a function which doesn't know the type can only
    change the table with the methods of the traits that it requires, and we
    check these methods.

    The same holds for the closures which get parts of the table from a function
    of the standard library or of Rayon:
    {[
      rows.iter_mut().for_each(|row| row[0] = 1)
    ]}
    Here [row] has type [&mut &mut [u32]]: the closure becomes one on
    [&mut [u32]], if it only writes through the inner borrow too. In
    [rows.iter().map(|row| row.len())] it has type [&&mut [u32]]. *)

open Types
open TypesUtils
open Expressions
open LlbcAst
open Charon.GAstUtils

let log = Logging.pre_passes_log

exception Give_up of string

let give_up msg = raise (Give_up msg)

(** The region which marks the borrows that we consider as owned. Types in
    function bodies have erased regions, so there is no confusion. *)
let mark : region = RBody (RegionId.of_int (max_int / 2))

(** Erase all the regions but the mark *)
let erase_visitor =
  object
    inherit [_] map_ty
    method! visit_region _ r = if r = mark then mark else RErased
  end

let erase (ty : ty) : ty = erase_visitor#visit_ty () ty

let erase_all_visitor =
  object
    inherit [_] map_ty
    method! visit_region _ _ = RErased
  end

let erase_all (ty : ty) : ty = erase_all_visitor#visit_ty () ty

(** The structures and enumerations whose fields have marked borrows: see
    {!own_borrowed_fields} *)
let marked_decls : TypeDeclId.TreeSet.t ref = ref TypeDeclId.TreeSet.empty

let has_mark (ty : ty) : bool =
  let exception Found in
  let visitor =
    object
      inherit [_] iter_ty
      method! visit_region _ r = if r = mark then raise Found

      method! visit_type_decl_id _ id =
        if TypeDeclId.TreeSet.mem id !marked_decls then raise Found
    end
  in
  try
    visitor#visit_ty () ty;
    false
  with Found -> true

(** Replace the marked borrows by the values they point to *)
let own_visitor =
  object (self)
    inherit [_] map_ty as super

    method! visit_ty env ty =
      match ty with
      | TRef (r, ty, RMut) when r = mark -> self#visit_ty env ty
      | _ -> super#visit_ty env ty
  end

let own (ty : ty) : ty = own_visitor#visit_ty () ty

(** Add the marks of a type to the same type with other regions.

    The regions in the arguments of a call tell the interpreter which borrows
    its result depends on: we must not lose them. *)
let add_marks ~(marks : ty) (ty : ty) : ty =
  let regions = ref [] in
  let collect =
    object
      inherit [_] iter_ty
      method! visit_region _ r = regions := r :: !regions
    end
  in
  collect#visit_ty () marks;
  regions := List.rev !regions;
  let visitor =
    object
      inherit [_] map_ty

      method! visit_region _ r =
        match !regions with
        | r' :: rest ->
            regions := rest;
            if r' = mark then mark else r
        | [] -> give_up "unexpected type"
    end
  in
  let ty = visitor#visit_ty () ty in
  if !regions <> [] || not (equal_ty (erase ty) (erase marks)) then
    give_up "unexpected type";
  ty

type position = Outside | UnderMut | Inside

(** Mark the mutable borrows inside the slices, arrays and vectors which are
    themselves behind a mutable borrow. With [nested], also mark the mutable
    borrows which are directly behind another one, or in a tuple behind one, and
    those behind a shared borrow: nobody can replace these. *)
let mark_input ?(nested = false) (is_vec : type_decl_id -> bool) (ty : ty) : ty
    =
  let rec visit (pos : position) (ty : ty) : ty =
    match ty with
    | TRef (_, ty, RMut) when pos = Inside || (nested && pos = UnderMut) ->
        TRef (mark, visit Inside ty, RMut)
    | TRef (r, ty, RMut) -> TRef (r, visit UnderMut ty, RMut)
    | TRef (r, ty, RShared) when nested -> TRef (r, visit UnderMut ty, RShared)
    | TSlice (ty, r) -> TSlice (visit (enter pos) ty, r)
    | TArray (ty, n, r) -> TArray (visit (enter pos) ty, n, r)
    | TAdt ({ builtin = Some TTuple; generics; _ } as tref) ->
        TAdt
          {
            tref with
            generics =
              {
                generics with
                types =
                  List.map
                    (visit
                       (match pos with
                       | UnderMut -> if nested then Inside else Outside
                       | _ -> pos))
                    generics.types;
              };
          }
    | TAdt ({ id; generics; builtin = None } as tref) when is_vec id ->
        TAdt
          {
            tref with
            generics =
              {
                generics with
                types = List.map (visit (enter pos)) generics.types;
              };
          }
    | _ -> ty
  and enter = function
    | UnderMut | Inside -> Inside
    | Outside -> Outside
  in
  visit Outside ty

(** Mark the mutable borrows behind a shared borrow *)
let mark_shared : ty -> ty =
  ty_map_shared_nested_mut (function
    | TRef (_, ty, kind) -> TRef (mark, ty, kind)
    | ty -> ty)

module TySet = Set.Make (struct
  type t = ty

  let compare = compare_ty
end)

(** The types of the marked borrows, without their regions *)
let marked_types (ty : ty) : TySet.t =
  let types = ref TySet.empty in
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_ty env ty =
        (match ty with
        | TRef (r, _, _) when r = mark ->
            types := TySet.add (erase_all ty) !types
        | _ -> ());
        super#visit_ty env ty
    end
  in
  visitor#visit_ty () ty;
  !types

(** Mark all the borrows of the given types *)
let mark_types_visitor (types : TySet.t) =
  object
    inherit [_] map_ty as super

    method! visit_ty env ty =
      let marked =
        match ty with
        | TRef (_, _, RMut) -> TySet.mem (erase_all ty) types
        | _ -> false
      in
      match super#visit_ty env ty with
      | TRef (_, ty, RMut) when marked -> TRef (mark, ty, RMut)
      | ty -> ty
  end

(** Is this an item of the standard library, or of a library for parallel
    iterators? *)
let is_library_name (name : name) : bool =
  match name with
  | PeIdent (("core" | "alloc" | "std" | "rayon" | "bald_par"), _) :: _ -> true
  | _ -> false

(** The functions of these libraries which leave the elements of the collections
    that they receive at their places, and only give borrows of them to their
    caller or to a closure. *)
let keeps_places (d : fun_decl) : bool =
  is_library_name d.item_meta.name
  &&
  match List.rev d.item_meta.name with
  | PeIdent
      ( ( "index"
        | "index_mut"
        | "get"
        | "get_mut"
        | "len"
        | "is_empty"
        | "iter"
        | "iter_mut"
        | "next"
        | "next_back"
        | "enumerate"
        | "first"
        | "first_mut"
        | "last"
        | "last_mut"
        | "split_at"
        | "split_at_mut"
        | "split_first"
        | "split_first_mut"
        | "split_last"
        | "split_last_mut"
        | "deref"
        | "deref_mut"
        | "as_slice"
        | "as_mut_slice"
        | "into_iter"
        | "rev"
        | "zip"
        | "skip"
        | "chunks"
        | "chunks_mut"
        | "chunks_exact"
        | "chunks_exact_mut"
        | "for_each"
        | "try_for_each"
        | "map"
        | "filter_map"
        (* The same functions of bald-par, which also pass a token to the
           closure *)
        | "for_each_par"
        | "try_for_each_par"
        | "map_par"
        | "filter_map_par"
        | "find_map"
        | "any"
        | "all"
        | "count"
        | "sum"
        | "position"
        | "collect"
        | "with_min_len"
        | "with_max_len"
        | "branch"
        | "unwrap"
        | "expect"
        | "ok_or"
        | "as_ref"
        | "as_mut" ),
        _ )
    :: _ -> true
  | _ -> false

(** Like {!has_mark} *)
let trait_ref_has_mark (tr : trait_ref) : bool =
  let exception Found in
  let visitor =
    object
      inherit [_] iter_ty
      method! visit_region _ r = if r = mark then raise Found

      method! visit_type_decl_id _ id =
        if TypeDeclId.TreeSet.mem id !marked_decls then raise Found
    end
  in
  try
    visitor#visit_trait_ref () tr;
    false
  with Found -> true

type candidate = {
  inputs : ty list;  (** The input types with the marks *)
  types : TySet.t;  (** The types of the marked borrows *)
  output : ty;  (** The output type with the marks *)
}

(** An implementation of a trait for a table, or of [Fn], [FnMut] or [FnOnce]
    for a closure which gets a part of a table. *)
type candidate_impl = {
  table : ty;
      (** The type which contains the table, without its regions: [Self], or the
          type of the arguments of the closure *)
  mark_table : ty -> ty;  (** Mark the borrows in the type of the table *)
}

(** Mark the borrows of a table wherever its type appears *)
let mark_table_visitor (c : candidate_impl) =
  object
    inherit [_] map_ty as super

    method! visit_ty env ty =
      if equal_ty (erase_all ty) c.table then c.mark_table ty
      else super#visit_ty env ty
  end

(** The candidates among the functions and among the trait implementations *)
type candidates = {
  funs : candidate FunDeclId.TreeMap.t;
  impls : candidate_impl TraitImplId.TreeMap.t;
}

(** Compute the types of the locals of a function, check its body, and return
    the body in which the function owns the values behind the marked borrows. *)
let analyze (crate : crate) (candidates : candidates) (c : candidate)
    (body : expr_body) : expr_body =
  let local_types =
    ref
      (LocalId.Map.of_list
         (List.map
            (fun (l : local) -> (l.index, erase_all l.local_ty))
            body.locals.locals))
  in
  List.iteri
    (fun i ty ->
      local_types :=
        LocalId.Map.add (LocalId.of_int (i + 1)) (erase ty) !local_types)
    c.inputs;
  let changed = ref true in

  (* The place with its new type, but still with the dereferences of the marked
     borrows. *)
  let rec update_place (p : place) : place =
    match p.kind with
    | PlaceLocal id -> { p with ty = LocalId.Map.find id !local_types }
    | PlaceGlobal _ -> { p with ty = erase_all p.ty }
    | PlaceProjection (sub, elem) -> (
        let sub = update_place sub in
        let kind = PlaceProjection (sub, elem) in
        if not (has_mark sub.ty) then { kind; ty = erase_all p.ty }
        else
          match (elem, sub.ty) with
          | Deref, TRef (_, ty, _) -> { kind; ty }
          | Field (None, field_id), TAdt { builtin = Some TTuple; generics; _ }
            -> { kind; ty = FieldId.nth generics.types field_id }
          | Field (variant_id, field_id), TAdt { id; generics; _ } -> (
              match TypeDecls.find_opt id crate.type_decls with
              | Some ({ kind = Struct _ | Enum _; _ } as decl) ->
                  let types =
                    Charon.Substitute.type_decl_get_instantiated_field_types
                      decl variant_id generics
                  in
                  { kind; ty = erase (FieldId.nth types field_id) }
              | _ -> give_up "projection of an unknown type")
          | PtrMetadata, _ -> { kind; ty = erase_all p.ty }
          | _ -> give_up "unsupported projection")
  in
  let operand_ty (op : operand) : ty =
    match op with
    | Copy (p, _) | Move p | Read p -> (update_place p).ty
    | Constant cv -> erase_all cv.ty
  in

  (* Bind the type variables by comparing the types of the signature with the
     types of the arguments. *)
  let bind_types (pattern : ty) (ty : ty) (bound : ty TypeVarId.Map.t) :
      ty TypeVarId.Map.t =
    let rec bind bound (pattern, (ty : ty)) =
      match (pattern, ty) with
      | TVar (Free id), _ -> (
          match TypeVarId.Map.find_opt id bound with
          | Some ty' when not (equal_ty ty ty') ->
              give_up "a borrow of the table meets another one"
          | _ -> TypeVarId.Map.add id ty bound)
      | TRef (r, pattern, _), TRef (r', ty, _) ->
          if r = mark <> (r' = mark) then
            give_up "a function expects other borrows";
          bind bound (pattern, ty)
      | TSlice (pattern, _), TSlice (ty, _) -> bind bound (pattern, ty)
      | TArray (pattern, _, _), TArray (ty, _, _) -> bind bound (pattern, ty)
      | TAdt { generics = g; _ }, TAdt { generics = g'; _ }
        when List.length g.types = List.length g'.types ->
          List.fold_left bind bound (List.combine g.types g'.types)
      | _ ->
          if has_mark ty || has_mark pattern then
            give_up "a function expects another type"
          else bound
    in
    bind bound (pattern, ty)
  in

  (* An implementation for a table that we don't consider as owned must stay as
     it is. *)
  let check_no_candidate_impl (generics : generic_args) =
    let visitor =
      object
        inherit [_] iter_ty

        method! visit_trait_impl_id _ id =
          if TraitImplId.TreeMap.mem id candidates.impls then
            give_up "a trait is used for another table"
      end
    in
    visitor#visit_generic_args () generics
  in

  (* Check that the implementations of traits which a function receives consider
     the same borrows as owned. *)
  let check_trait_refs (trait_refs : poly_trait_ref list) =
    let visitor =
      object
        inherit [_] iter_ty as super

        method! visit_trait_ref env tr =
          if trait_ref_has_mark tr then
            match tr.kind with
            | TraitImpl { id; generics } -> (
                let impl =
                  match TraitImpls.find_opt id crate.trait_impls with
                  | Some impl -> impl
                  | None -> give_up "unknown trait implementation"
                in
                match TraitImplId.TreeMap.find_opt id candidates.impls with
                | Some c ->
                    let expected =
                      (mark_table_visitor c)#visit_trait_decl_ref ()
                        impl.impl_trait
                    in
                    let subst =
                      Charon.Substitute.make_subst_from_generics impl.generics
                        generics Self
                    in
                    let expected =
                      Charon.Substitute.st_substitute_visitor
                        #visit_trait_decl_ref subst expected
                    in
                    if
                      not
                        (List.equal equal_ty
                           (List.map erase expected.generics.types)
                           (List.map erase tr.trait_decl_ref.generics.types))
                    then give_up "a trait is implemented for other borrows"
                | None ->
                    if
                      is_library_name impl.item_meta.name
                      (* We check the methods for a marked structure like all the
                         other functions which use it *)
                      || not
                           (TypeDeclId.TreeSet.is_empty !marked_decls)
                    then super#visit_trait_ref env tr
                    else give_up "a trait method may move the borrows")
            | BuiltinOrAuto _ -> (
                match
                  TraitDecls.find_opt tr.trait_decl_ref.id crate.trait_decls
                with
                | Some d -> (
                    match List.rev d.item_meta.name with
                    | PeIdent (("Fn" | "FnMut" | "FnOnce"), _) :: _ ->
                        give_up "a function may move the borrows"
                    | _ -> super#visit_trait_ref env tr)
                | None -> give_up "unknown trait")
            | _ -> give_up "an unknown trait method may move the borrows"
      end
    in
    List.iter (visitor#visit_poly_trait_ref ()) trait_refs
  in

  (* Can this generic function only change the tables that it receives with the
     methods of the traits that it requires? *)
  let only_uses_traits (d : fun_decl) (types : ty list) (trait_refs : _ list) =
    (match d.body with
    | StructuredBody _ -> true
    | _ -> false)
    && List.for_all
         (fun ty ->
           (not (has_mark ty))
           ||
           match ty with
           | TSlice _ -> true
           | _ -> false)
         types
    && List.for_all
         (fun (tr : poly_trait_ref) ->
           let tr = tr.binder_value in
           (not (trait_ref_has_mark tr))
           ||
           match tr.kind with
           | TraitImpl { id; _ } -> TraitImplId.TreeMap.mem id candidates.impls
           | _ -> false)
         trait_refs
  in

  (* The generics and the output of a call, or [None] if there is nothing to do *)
  let update_call (call : call) (dest : place) : (generic_args * ty) option =
    let args = List.map operand_ty call.args in
    match call.func with
    | FnOpRegular { kind = Fun fid; generics } -> (
        let marked_args = List.exists has_mark args in
        let callee = FunDeclId.TreeMap.find_opt fid candidates.funs in
        if (not marked_args) && callee = None then (
          check_no_candidate_impl generics;
          None)
        else
          match FunDecls.find_opt fid crate.fun_decls with
          | None -> give_up "unknown function"
          | Some d ->
              let inputs, output =
                match callee with
                | Some callee -> (callee.inputs, callee.output)
                | None -> (d.signature.inputs, d.signature.output)
              in
              if List.length inputs <> List.length args then
                give_up "wrong number of arguments";
              (* The function may only read a table: see
                 {!TypesUtils.ty_map_shared_nested_mut} *)
              let inputs, output =
                let shared = List.map mark_shared inputs in
                if
                  callee = None
                  && List.exists2
                       (fun i ty -> has_mark i && has_mark ty)
                       shared args
                then (
                  if
                    List.exists2
                      (fun i ty -> has_mark i && not (has_mark ty))
                      shared args
                  then give_up "a function reads two kinds of tables";
                  (shared, mark_shared output))
                else (inputs, output)
              in
              let bound =
                List.fold_left2
                  (fun bound pattern ty -> bind_types pattern ty bound)
                  TypeVarId.Map.empty inputs args
              in
              (* Some variables only appear in the output, or as the associated
                 type of a trait. *)
              let visitor = mark_types_visitor c.types in
              let types =
                List.map2
                  (fun (p : type_param) ty ->
                    match TypeVarId.Map.find_opt p.index bound with
                    | Some marks -> add_marks ~marks ty
                    | None -> visitor#visit_ty () ty)
                  d.generics.types generics.types
              in
              let generic_marks = List.exists has_mark types in
              let trait_refs =
                if generic_marks then
                  (visitor#visit_generic_args () generics).trait_refs
                else (
                  check_no_candidate_impl generics;
                  generics.trait_refs)
              in
              if
                generic_marks
                && (not (keeps_places d))
                && not (only_uses_traits d types trait_refs)
              then give_up "a function may move the borrows of the table";
              if generic_marks then check_trait_refs trait_refs;
              let generics = { generics with types; trait_refs } in
              let output =
                let subst =
                  Charon.Substitute.make_subst_from_generics d.generics generics
                    Self
                in
                erase
                  (Charon.Substitute.st_substitute_visitor#visit_ty subst output)
              in
              if not (equal_ty (erase_all output) (erase_all dest.ty)) then
                give_up "unknown output type";
              Some (generics, output))
    | _ ->
        if List.exists has_mark args then
          give_up "a trait method or a closure may move the borrows";
        (match call.func with
        | FnOpRegular { generics; _ } -> check_no_candidate_impl generics
        | _ -> ());
        None
  in

  let rvalue_ty (lhs : ty) (rv : rvalue) : ty =
    match rv with
    | Use (op, _) -> operand_ty op
    | RvRef (p, kind, _) -> (
        let ty = (update_place p).ty in
        match kind with
        | BShared | BShallow -> TRef (RErased, ty, RShared)
        | BMut | BTwoPhaseMut | BUniqueImmutable -> TRef (RErased, ty, RMut))
    | Aggregate (AggregatedAdt ({ id; _ }, _, _), _)
      when TypeDeclId.TreeSet.mem id !marked_decls ->
        give_up "the function creates a structure with marked borrows"
    | Aggregate
        (AggregatedAdt ({ id; builtin; generics }, variant_id, None), ops)
      when List.exists (fun op -> has_mark (operand_ty op)) ops -> (
        let types = List.map operand_ty ops in
        match builtin with
        | Some TTuple ->
            TAdt { id; builtin; generics = { generics with types } }
        | _ -> (
            match TypeDecls.find_opt id crate.type_decls with
            | Some ({ kind = Struct _ | Enum _; _ } as decl) ->
                let fields =
                  type_decl_get_fields decl variant_id
                  |> List.map (fun (f : field) -> f.field_ty)
                in
                let bound =
                  List.fold_left2
                    (fun bound pattern ty -> bind_types pattern ty bound)
                    TypeVarId.Map.empty fields types
                in
                let types =
                  List.map2
                    (fun (p : type_param) ty ->
                      match TypeVarId.Map.find_opt p.index bound with
                      | Some marks -> add_marks ~marks ty
                      | None -> ty)
                    decl.generics.types generics.types
                in
                erase (TAdt { id; builtin; generics = { generics with types } })
            | _ -> give_up "aggregate of an unknown type"))
    | _ ->
        (* The other values contain no borrows. Check that they don't use one. *)
        let visitor =
          object
            inherit [_] iter_statement

            method! visit_operand _ op =
              if has_mark (operand_ty op) then
                give_up "unsupported use of the table"
          end
        in
        visitor#visit_rvalue () rv;
        erase_all lhs
  in

  let assign ~(check : bool) (dest : place) (ty : ty) =
    let old = update_place dest in
    if not (equal_ty (erase old.ty) (erase ty)) then
      match dest.kind with
      | PlaceLocal id when (not (has_mark old.ty)) && not check ->
          (* Only change the marks *)
          if not (equal_ty (erase_all ty) (erase_all old.ty)) then
            give_up "unexpected type";
          local_types := LocalId.Map.add id (erase ty) !local_types;
          changed := true
      | _ -> give_up "a borrow of the table meets another one"
    else if check && has_mark ty then
      (* Assigning a marked borrow itself would replace a borrow of the table *)
      match ty with
      | TRef (r, _, _) when r = mark -> give_up "a borrow of the table is moved"
      | _ -> (
          match dest.kind with
          | PlaceLocal _ -> ()
          | _ -> give_up "a part of the table is replaced")
  in
  let visitor ~check =
    object
      inherit [_] iter_statement as super

      method! visit_Assign env dest rv =
        assign ~check dest (rvalue_ty dest.ty rv);
        super#visit_Assign env dest rv

      method! visit_Call env call dest unwind =
        (match update_call call dest with
        | Some (_, ty) -> assign ~check dest ty
        | None -> assign ~check dest (erase_all dest.ty));
        super#visit_Call env call dest unwind

      method! visit_SetDiscriminant env p id =
        if has_mark (update_place p).ty then
          give_up "the variant of an enumeration with marked borrows changes";
        super#visit_SetDiscriminant env p id
    end
  in
  while !changed do
    changed := false;
    (visitor ~check:false)#visit_block () body.body
  done;
  (visitor ~check:true)#visit_block () body.body;
  if
    not (equal_ty (LocalId.Map.find LocalId.zero !local_types) (erase c.output))
  then give_up "the function returns a borrow of the table";

  (* Update a place, and remove the dereferences of the marked borrows *)
  let own_place (p : place) : place =
    let rec visit (p : place) : place =
      match p.kind with
      | PlaceProjection (sub, Deref) when is_marked sub.ty -> visit sub
      | PlaceProjection (sub, PtrMetadata) when is_marked sub.ty -> (
          (* The metadata of the value is in the borrow which leads to it *)
          let sub = visit sub in
          match sub.kind with
          | PlaceProjection (sub, Deref) ->
              { p with kind = PlaceProjection (sub, PtrMetadata) }
          | _ -> { p with kind = PlaceProjection (sub, PtrMetadata) })
      | PlaceProjection (sub, elem) ->
          { kind = PlaceProjection (visit sub, elem); ty = own p.ty }
      | _ -> { p with ty = own p.ty }
    and is_marked = function
      | TRef (r, _, _) -> r = mark
      | _ -> false
    in
    visit (update_place p)
  in
  let body_visitor =
    object (self)
      inherit [_] map_statement
      method! visit_place _ p = own_place p

      method! visit_Aggregate env kind ops =
        let ops = List.map (self#visit_operand env) ops in
        Aggregate (kind, ops)

      method! visit_Assign env dest rv =
        let rv' = self#visit_rvalue env rv in
        let rv' =
          match (rv, rv') with
          | Aggregate _, Aggregate (AggregatedAdt (tref, variant, field), ops)
            -> (
              match rvalue_ty dest.ty rv with
              | TAdt { generics; _ } as ty when has_mark ty ->
                  let types =
                    List.map2
                      (fun marks ty -> add_marks ~marks ty)
                      generics.types tref.generics.types
                  in
                  let generics = { tref.generics with types } in
                  let generics = own_visitor#visit_generic_args () generics in
                  Aggregate
                    (AggregatedAdt ({ tref with generics }, variant, field), ops)
              | _ -> rv')
          | _ -> rv'
        in
        Assign (own_place dest, rv')

      method! visit_Call env call dest unwind =
        let func =
          match (call.func, update_call call dest) with
          | FnOpRegular { kind; _ }, Some (generics, _) ->
              let generics = own_visitor#visit_generic_args () generics in
              FnOpRegular { kind; generics }
          | _ -> call.func
        in
        let args = List.map (self#visit_operand env) call.args in
        Call
          ({ call with func; args }, own_place dest, self#visit_block env unwind)
    end
  in
  let locals =
    List.map
      (fun (l : local) ->
        let ty = LocalId.Map.find l.index !local_types in
        if has_mark ty then { l with local_ty = own ty } else l)
      body.locals.locals
  in
  {
    body with
    locals = { body.locals with locals };
    body = body_visitor#visit_block () body.body;
  }

(** Translate the functions which only write through the borrows stored in a
    table as if they owned the values behind them: see the comments at the top
    of the file. *)
let own_nested_borrows (crate : crate) : crate =
  let name_to_string = Print.name_to_string (Print.crate_to_fmt_env crate) in
  let is_vec id =
    match TypeDecls.find_opt id crate.type_decls with
    | Some { item_meta = { name; _ }; _ } -> (
        match List.rev name with
        | PeIdent ("Vec", _) :: PeIdent ("vec", _) :: _ -> true
        | _ -> false)
    | None -> false
  in
  let is_closure = function
    | TAdt { id; builtin = None; _ } -> (
        match TypeDecls.find_opt id crate.type_decls with
        | Some { src = ClosureType _; _ } -> true
        | _ -> false)
    | _ -> false
  in
  let candidate (d : fun_decl) : candidate option =
    match (d.body, d.src) with
    | StructuredBody _, (NormalFun | InherentImplFun _ | TraitImplFun _) ->
        let inputs =
          match (d.src, d.signature.inputs) with
          | TraitImplFun _, [ closure; args ]
            when is_closure
                   (match closure with
                   | TRef (_, ty, _) -> ty
                   | ty -> ty) ->
              [ closure; mark_input ~nested:true is_vec args ]
          | _, inputs -> List.map (mark_input is_vec) inputs
        in
        if List.exists has_mark inputs then
          let types =
            List.fold_left
              (fun types ty -> TySet.union types (marked_types ty))
              TySet.empty inputs
          in
          Some { inputs; types; output = d.signature.output }
        else None
    | _ -> None
  in
  let funs =
    FunDecls.fold
      (fun id d funs ->
        match candidate d with
        | Some c -> FunDeclId.TreeMap.add id c funs
        | None -> funs)
      crate.fun_decls FunDeclId.TreeMap.empty
  in
  (* The implementations of traits for a table *)
  let methods_of (impl : trait_impl) : FunDeclId.id list =
    TraitMethodId.Map.values impl.methods
    |> List.map (fun (m : fun_decl_ref binder) -> m.binder_value.id)
  in
  let candidate_impl (impl : trait_impl) : candidate_impl option =
    (* The marked borrows of a method must be those of the table: the
       declaration of the trait doesn't change. *)
    let check (table : ty) (mark_table : ty -> ty) (others : ty list)
        (method_table : ty list -> (ty * ty list) option) :
        candidate_impl option =
      let marked = mark_table table in
      let is_ok id =
        match FunDeclId.TreeMap.find_opt id funs with
        | Some { inputs; _ } -> (
            match method_table inputs with
            | Some (table, others) ->
                equal_ty (erase table) (erase marked)
                && not (List.exists has_mark others)
            | None -> false)
        | None -> false
      in
      let vtable =
        match impl.vtable with
        | VTableInstance _ -> true
        | _ -> false
      in
      let mentions_table ty =
        has_mark ((mark_types_visitor (marked_types marked))#visit_ty () ty)
      in
      if
        has_mark marked && (not vtable)
        && (not (List.exists mentions_table others))
        && List.for_all is_ok (methods_of impl)
      then Some { table = erase_all table; mark_table }
      else None
    in
    match impl.impl_trait.generics.types with
    | (TSlice _ as self) :: others
      when impl.implied_trait_refs = [] && AssocTypeId.Map.is_empty impl.types
      ->
        let mark_table ty =
          match mark_input is_vec (TRef (RErased, ty, RMut)) with
          | TRef (_, ty, _) -> ty
          | ty -> ty
        in
        check self mark_table others (function
          | TRef (_, self, _) :: others -> Some (self, others)
          | _ -> None)
    | closure :: args :: others when is_closure closure ->
        let assoc_types =
          AssocTypeId.Map.values impl.types
          |> List.map (fun (t : trait_assoc_ty_impl binder) ->
                 t.binder_value.value)
        in
        check args
          (mark_input ~nested:true is_vec)
          ((closure :: others) @ assoc_types)
          (function
            | [ closure; args ] -> Some (args, [ closure ])
            | _ -> None)
    | _ -> None
  in
  let impls =
    TraitImpls.fold
      (fun id impl impls ->
        match candidate_impl impl with
        | Some c -> TraitImplId.TreeMap.add id c impls
        | None -> impls)
      crate.trait_impls TraitImplId.TreeMap.empty
  in
  if FunDeclId.TreeMap.is_empty funs then crate
  else
    (* All the uses of the candidates must be calls from other candidates *)
    let rec filter (candidates : candidates) :
        candidates * expr_body FunDeclId.TreeMap.t =
      let kept = ref candidates.funs in
      let kept_impls = ref candidates.impls in
      let discard id msg =
        if FunDeclId.TreeMap.mem id !kept then (
          [%ltrace
            "Not considering the nested borrows of function "
            ^ FunDeclId.to_string id ^ " ("
            ^ name_to_string (FunDecls.find id crate.fun_decls).item_meta.name
            ^ ") as owned: " ^ msg];
          kept := FunDeclId.TreeMap.remove id !kept)
      in
      let discard_impl id =
        kept_impls := TraitImplId.TreeMap.remove id !kept_impls
      in
      let bodies =
        FunDeclId.TreeMap.filter_map
          (fun id c ->
            match (FunDecls.find id crate.fun_decls).body with
            | StructuredBody body -> (
                try Some (analyze crate candidates c body)
                with Give_up msg ->
                  discard id msg;
                  None)
            | _ -> None)
          candidates.funs
      in
      let find_uses =
        object
          inherit [_] LlbcAstUtils.iter_crate as super

          method! visit_fun_decl env d =
            ignore env;
            let is_kept = FunDeclId.TreeMap.mem d.def_id !kept in
            (* The source of a method refers to the implementation *)
            let d = if is_kept then { d with src = NormalFun } else d in
            super#visit_fun_decl (is_kept, Some d.def_id) d

          method! visit_FnOpRegular (env : bool * FunDeclId.id option) ptr =
            match (env, ptr.kind) with
            | (true, _), Fun _ ->
                (* {!analyze} checked the implementations in the generics *)
                super#visit_generic_args env
                  { ptr.generics with trait_refs = [] }
            | _ -> super#visit_FnOpRegular env ptr

          method! visit_fun_decl_id (_, self) id =
            if self <> Some id then discard id "it has other uses"

          method! visit_trait_impl_id _ id = discard_impl id
        end
      in
      FunDecls.iter
        (fun _ d -> find_uses#visit_fun_decl (false, None) d)
        crate.fun_decls;
      GlobalDecls.iter
        (fun _ d -> find_uses#visit_global_decl (false, None) d)
        crate.global_decls;
      TraitImpls.iter
        (fun id d ->
          if not (TraitImplId.TreeMap.mem id !kept_impls) then
            find_uses#visit_trait_impl (false, None) { d with def_id = id })
        crate.trait_impls;
      TraitDecls.iter
        (fun _ d -> find_uses#visit_trait_decl (false, None) d)
        crate.trait_decls;
      (* An implementation and its methods go together *)
      TraitImplId.TreeMap.iter
        (fun id _ ->
          let methods = methods_of (TraitImpls.find id crate.trait_impls) in
          if
            not
              (TraitImplId.TreeMap.mem id !kept_impls
              && List.for_all (fun id -> FunDeclId.TreeMap.mem id !kept) methods
              )
          then (
            discard_impl id;
            List.iter
              (fun id -> discard id "its trait implementation isn't owned")
              methods))
        candidates.impls;
      if
        FunDeclId.TreeMap.cardinal !kept
        = FunDeclId.TreeMap.cardinal candidates.funs
        && TraitImplId.TreeMap.cardinal !kept_impls
           = TraitImplId.TreeMap.cardinal candidates.impls
      then (candidates, bodies)
      else filter { funs = !kept; impls = !kept_impls }
    in
    let candidates, bodies = filter { funs; impls } in
    let update (d : fun_decl) : fun_decl =
      match
        ( FunDeclId.TreeMap.find_opt d.def_id candidates.funs,
          FunDeclId.TreeMap.find_opt d.def_id bodies )
      with
      | Some c, Some body ->
          let src =
            match d.src with
            | TraitImplFun (impl_ref, trait_ref, id, default) ->
                let trait_ref =
                  match
                    TraitImplId.TreeMap.find_opt impl_ref.id candidates.impls
                  with
                  | Some impl ->
                      (mark_table_visitor impl)#visit_trait_decl_ref ()
                        trait_ref
                      |> own_visitor#visit_trait_decl_ref ()
                  | None -> trait_ref
                in
                TraitImplFun (impl_ref, trait_ref, id, default)
            | src -> src
          in
          {
            d with
            src;
            signature =
              {
                d.signature with
                inputs = List.map own c.inputs;
                output = own c.output;
              };
            body = StructuredBody body;
          }
      | _ -> d
    in
    let update_impl (impl : trait_impl) : trait_impl =
      match TraitImplId.TreeMap.find_opt impl.def_id candidates.impls with
      | Some c ->
          let mark = mark_table_visitor c in
          let impl_trait =
            mark#visit_trait_decl_ref () impl.impl_trait
            |> own_visitor#visit_trait_decl_ref ()
          in
          let implied_trait_refs =
            List.map
              (fun tr ->
                mark#visit_poly_trait_ref () tr
                |> own_visitor#visit_poly_trait_ref ())
              impl.implied_trait_refs
          in
          { impl with impl_trait; implied_trait_refs }
      | None -> impl
    in
    {
      crate with
      fun_decls = FunDecls.map update crate.fun_decls;
      trait_impls = TraitImpls.map update_impl crate.trait_impls;
    }

(** Structures whose fields are mutable borrows of structures with mutable
    borrows.

    Consider:
    {[
      struct Run<'r> { timer: &'r mut Timer, count: usize }
      struct Round<'x, 'r> { run: &'x mut Run<'r> }

      fn step(round: &mut Round<'_, '_>) { round.run.timer.start(); }
    ]}
    We don't support mutable borrows inside of mutable borrows in structures. But
    if no function of the crate moves, replaces or swaps such a borrow, or
    creates such a structure, the borrow stays in its field, like those in the
    tables above. So we can translate the crate as if the structures owned the
    values:
    {[
      struct Run<'r> { timer: Timer, count: usize }
      struct Round<'x, 'r> { run: Run<'r> }
    ]}
    The structures are always behind a borrow: a function that gets one by value
    would lose what it writes, so we give up. We consider all the functions which
    use the structure, also those without a body: they may only get it behind a
    shared borrow. *)
let own_borrowed_fields (crate : crate) : crate =
  let name_to_string = Print.name_to_string (Print.crate_to_fmt_env crate) in
  let find_decl id = TypeDecls.find_opt id crate.type_decls in
  let field_types (d : type_decl) : ty list =
    match d.kind with
    | Struct fields -> List.map (fun (f : field) -> f.field_ty) fields
    | Enum variants ->
        List.concat_map
          (fun (v : variant) ->
            List.map (fun (f : field) -> f.field_ty) v.fields)
          variants
    | _ -> []
  in
  let has_mut_ref (ty : ty) : bool =
    let visitor =
      object
        inherit [_] iter_ty as super

        method! visit_TRef env r ty kind =
          if kind = RMut then raise Utils.Found;
          super#visit_TRef env r ty kind
      end
    in
    try
      visitor#visit_ty () ty;
      false
    with Utils.Found -> true
  in
  (* The structures with mutable borrows which a type contains, also in the
     fields of other structures *)
  let holders (tys : ty list) : TypeDeclId.TreeSet.t =
    let visited = ref TypeDeclId.TreeSet.empty in
    let found = ref TypeDeclId.TreeSet.empty in
    let visitor =
      object (self)
        inherit [_] iter_ty

        method! visit_type_decl_id _ id =
          if not (TypeDeclId.TreeSet.mem id !visited) then (
            visited := TypeDeclId.TreeSet.add id !visited;
            match find_decl id with
            | Some d ->
                let tys = field_types d in
                if List.exists has_mut_ref tys then
                  found := TypeDeclId.TreeSet.add id !found;
                List.iter (self#visit_ty ()) tys
            | None -> ())
      end
    in
    List.iter (visitor#visit_ty ()) tys;
    !found
  in
  (* Does the type have a mutable borrow of a value which contains others? *)
  let nested_holders ~(direct : bool) (ty : ty) : TypeDeclId.TreeSet.t =
    let found = ref TypeDeclId.TreeSet.empty in
    let visitor =
      object
        inherit [_] iter_ty as super

        method! visit_TRef env r ty kind =
          (match (kind, ty) with
          | RMut, TAdt { id; _ }
            when (not direct) && TypeDeclId.TreeSet.mem id (holders [ ty ]) -> ()
          | RMut, _ -> found := TypeDeclId.TreeSet.union (holders [ ty ]) !found
          | _ -> ());
          super#visit_TRef env r ty kind
      end
    in
    visitor#visit_ty () ty;
    !found
  in
  let can_own id =
    match find_decl id with
    | Some ({ src = ClosureType _; _ } : type_decl) -> false
    | Some d ->
        let visitor =
          object
            inherit [_] iter_ty as super
            method! visit_TFnPtr _ _ = raise Utils.Found
            method! visit_TRawPtr _ _ _ = raise Utils.Found

            method! visit_TRef env r ty kind =
              (match (ty, kind) with
              | (TDynTrait _ | TVar _ | TTraitType _), RMut -> raise Utils.Found
              | _ -> ());
              super#visit_TRef env r ty kind
          end
        in
        (try
           List.iter (visitor#visit_ty ()) (field_types d);
           true
         with Utils.Found -> false)
    | None -> false
  in
  let candidates =
    let found = ref TypeDeclId.TreeSet.empty in
    let add ids = found := TypeDeclId.TreeSet.union ids !found in
    TypeDecls.iter
      (fun id (d : type_decl) ->
        match d.src with
        | ClosureType _ -> ()
        | _ ->
            let ids =
              List.map (nested_holders ~direct:true) (field_types d)
              |> List.fold_left TypeDeclId.TreeSet.union TypeDeclId.TreeSet.empty
            in
            if not (TypeDeclId.TreeSet.is_empty ids) then
              add (TypeDeclId.TreeSet.add id ids))
      crate.type_decls;
    FunDecls.iter
      (fun _ (d : fun_decl) ->
        List.iter
          (fun ty -> add (nested_holders ~direct:false ty))
          d.signature.inputs)
      crate.fun_decls;
    TypeDeclId.TreeSet.filter can_own !found
  in
  let mark_visitor =
    object
      inherit [_] map_ty as super

      method! visit_TRef env r ty kind =
        super#visit_TRef env (if kind = RMut then mark else r) ty kind
    end
  in
  let map_fields (visit : ty -> ty) (d : type_decl) : type_decl =
    let map_field (f : field) = { f with field_ty = visit f.field_ty } in
    let kind =
      match d.kind with
      | Struct fields -> Struct (List.map map_field fields)
      | Enum variants ->
          Enum
            (List.map
               (fun (v : variant) ->
                 { v with fields = List.map map_field v.fields })
               variants)
      | kind -> kind
    in
    { d with kind }
  in
  (* The marked structures that a type mentions, not behind a borrow if
     [by_value], and not behind a shared borrow if [writable] *)
  let mentioned ?(by_value = false) ?(writable = false) (ty : ty) :
      TypeDeclId.TreeSet.t =
    let found = ref TypeDeclId.TreeSet.empty in
    let visited = ref TypeDeclId.TreeSet.empty in
    let visitor =
      object (self)
        inherit [_] iter_ty as super

        method! visit_TRef env r ty kind =
          if by_value || (writable && kind = RShared) then ()
          else super#visit_TRef env r ty kind

        method! visit_type_decl_id _ id =
          if TypeDeclId.TreeSet.mem id !marked_decls then
            found := TypeDeclId.TreeSet.add id !found;
          if not (TypeDeclId.TreeSet.mem id !visited) then (
            visited := TypeDeclId.TreeSet.add id !visited;
            match find_decl id with
            | Some d -> List.iter (self#visit_ty ()) (field_types d)
            | None -> ())
      end
    in
    visitor#visit_ty () ty;
    !found
  in
  let union = List.fold_left TypeDeclId.TreeSet.union TypeDeclId.TreeSet.empty in
  let rec filter (ids : TypeDeclId.TreeSet.t) =
    if TypeDeclId.TreeSet.is_empty ids then None
    else (
      marked_decls := ids;
      let crate' =
        {
          crate with
          type_decls =
            TypeDecls.map
              (fun (d : type_decl) ->
                if TypeDeclId.TreeSet.mem d.def_id ids then
                  map_fields (mark_visitor#visit_ty ()) d
                else d)
              crate.type_decls;
        }
      in
      let discarded = ref TypeDeclId.TreeSet.empty in
      let discard (d : fun_decl) ids msg =
        if not (TypeDeclId.TreeSet.is_empty ids) then (
          [%ltrace
            "Not considering the borrows in structures as owned because of \
             function "
            ^ name_to_string d.item_meta.name
            ^ ": " ^ msg];
          discarded := TypeDeclId.TreeSet.union ids !discarded)
      in
      let bodies =
        FunDecls.fold
          (fun id (d : fun_decl) bodies ->
            let s = d.signature in
            discard d
              (union (List.map (mentioned ~by_value:true) (s.output :: s.inputs)))
              "it gets or returns one by value";
            match d.body with
            | StructuredBody body ->
                let ids =
                  union
                    (List.map
                       (fun (l : local) -> mentioned l.local_ty)
                       body.locals.locals)
                in
                if TypeDeclId.TreeSet.is_empty ids then bodies
                else (
                  try
                    let c =
                      {
                        inputs = s.inputs;
                        types = TySet.empty;
                        output = s.output;
                      }
                    in
                    let body =
                      analyze crate'
                        {
                          funs = FunDeclId.TreeMap.empty;
                          impls = TraitImplId.TreeMap.empty;
                        }
                        c body
                    in
                    FunDeclId.TreeMap.add id body bodies
                  with Give_up msg ->
                    discard d ids msg;
                    bodies)
            | _ ->
                discard d
                  (union (List.map (mentioned ~writable:true) s.inputs))
                  "it has no body";
                bodies)
          crate.fun_decls FunDeclId.TreeMap.empty
      in
      GlobalDecls.iter
        (fun _ (d : global_decl) ->
          discarded := TypeDeclId.TreeSet.union (mentioned d.ty) !discarded)
        crate.global_decls;
      if TypeDeclId.TreeSet.is_empty !discarded then Some (ids, crate', bodies)
      else filter (TypeDeclId.TreeSet.diff ids !discarded))
  in
  let result = filter candidates in
  marked_decls := TypeDeclId.TreeSet.empty;
  match result with
  | None -> crate
  | Some (ids, crate', bodies) ->
      {
        crate' with
        type_decls =
          TypeDecls.map
            (fun (d : type_decl) ->
              if TypeDeclId.TreeSet.mem d.def_id ids then map_fields own d else d)
            crate'.type_decls;
        fun_decls =
          FunDecls.map
            (fun (d : fun_decl) ->
              match FunDeclId.TreeMap.find_opt d.def_id bodies with
              | Some body -> { d with body = StructuredBody body }
              | None -> d)
            crate.fun_decls;
      }
