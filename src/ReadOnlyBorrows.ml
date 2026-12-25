(** Mutable borrows in structures which are only read.

    Consider:
    {[
      struct Files<'a> { ids: Vec<&'a mut [u32]>, names: Vec<&'a [u8]> }

      fn names<'a>(files: &Files<'a>) -> Vec<&'a [u8]> { ... }
    ]}
    Behind the shared borrow nobody can write through the mutable borrows in
    [ids]: they are like shared borrows. But we don't support mutable borrows
    inside of shared borrows in general, for instance when a loop keeps a borrow
    of one of the names.

    So we replace a type [&mut T] with [&T], everywhere in the crate, if:
    - it is in the type of a field of a structure or enumeration
    - no signature mentions it, or a structure which contains it, except behind
      a shared borrow. So the functions that we translate can neither create nor
      change such a structure, and the values that they return don't change.
    - no function body creates a borrow of this type, writes through one, or
      gives one to a function
    - this doesn't change the type of a generic item: for instance [f::<T>] may
      return [&mut T] for all [T]. *)

open Types
open TypesUtils
open Expressions
open LlbcAst
open Charon.GAstUtils

exception Unsupported

let is_closed (ty : ty) : bool =
  let visitor =
    object
      inherit [_] iter_ty
      method! visit_TVar _ _ = raise Utils.Found
      method! visit_CVar _ _ = raise Utils.Found
      method! visit_TTraitType _ _ _ _ = raise Utils.Found
    end
  in
  try
    visitor#visit_ty () ty;
    true
  with Utils.Found -> false

let field_types (d : type_decl) : ty list =
  let types = List.map (fun (f : field) -> f.field_ty) in
  match d.kind with
  | Struct fields | Union fields -> types fields
  | Enum variants ->
      List.concat_map (fun (v : variant) -> types v.fields) variants
  | Alias ty -> [ ty ]
  | Opaque | TDeclError _ -> []

(** The types [T] such that [&mut T] is inside of the type of a field, without
    regions *)
let candidates (crate : crate) : ty list =
  let found = ref [] in
  let visitor =
    object
      inherit [_] iter_ty as super

      method! visit_TRef env r ty kind =
        (if kind = RMut then
           let ty = ty_erase_regions ty in
           if is_closed ty && not (List.mem ty !found) then
             found := ty :: !found);
        super#visit_TRef env r ty kind
    end
  in
  TypeDecls.iter
    (fun _ (d : type_decl) ->
      match d.src with
      | ClosureType _ -> ()
      | _ -> List.iter (visitor#visit_ty ()) (field_types d))
    crate.type_decls;
  List.rev !found

(** Can an instance of [pattern], with type arguments among [args], be [ty]?
    This may answer yes too often. *)
let may_match (args : ty list) (pattern : ty) (ty : ty) : bool =
  let rec go (pattern : ty) (ty : ty) =
    match (pattern, ty) with
    | TVar _, _ -> List.mem ty args
    | TTraitType _, _ -> true
    | TSlice (p, _), TSlice (t, _) | TArray (p, _, _), TArray (t, _, _) ->
        go p t
    | TRef (_, p, k), TRef (_, t, k') | TRawPtr (p, k), TRawPtr (t, k') ->
        k = k' && go p t
    | TAdt p, TAdt t ->
        p.id = t.id
        && List.compare_lengths p.generics.types t.generics.types = 0
        && List.for_all2 go p.generics.types t.generics.types
    | (TSlice _ | TArray _ | TRef _ | TRawPtr _ | TAdt _ | TScalar _), _ ->
        pattern = ty
    | _ -> true
  in
  go pattern ty

(** The crate only reads through the borrows of type [&mut target] *)
let is_read_only (crate : crate) (target : ty) : bool =
  let is_target ty = ty_erase_regions ty = target in
  let is_borrow = function
    | TRef (_, ty, RMut) -> is_target ty
    | _ -> false
  in
  (* Look for a borrow, also in the fields of structures. Stop at shared borrows
     if [cut]. *)
  let mentions ~(cut : bool) (ty : ty) : bool =
    let visited = ref TypeDeclId.TreeSet.empty in
    let visitor =
      object (self)
        inherit [_] iter_ty as super

        method! visit_TRef env r ty kind =
          if kind = RMut && is_target ty then raise Utils.Found;
          if kind = RMut || not cut then super#visit_TRef env r ty kind

        method! visit_type_decl_ref env tref =
          if not (TypeDeclId.TreeSet.mem tref.id !visited) then (
            visited := TypeDeclId.TreeSet.add tref.id !visited;
            match TypeDecls.find_opt tref.id crate.type_decls with
            | Some d -> List.iter (self#visit_ty env) (field_types d)
            | None -> ());
          super#visit_type_decl_ref env tref
      end
    in
    try
      visitor#visit_ty () ty;
      false
    with Utils.Found -> true
  in
  (* Give up if an instance of a generic item, whose types are [types], mentions
     a mutable borrow of the target *)
  let check_instance (args : ty list) (types : ty list) =
    let args = List.map ty_erase_regions args in
    let visitor =
      object
        inherit [_] iter_ty as super

        method! visit_TRef env r ty kind =
          let ty' = ty_erase_regions ty in
          if kind = RMut && (not (is_closed ty')) && may_match args ty' target
          then raise Unsupported;
          super#visit_TRef env r ty kind
      end
    in
    if args <> [] then List.iter (visitor#visit_ty ()) types
  in
  let through_borrow (p : place) =
    let rec go (p : place) =
      match p.kind with
      | PlaceProjection (p, elem) -> (elem = Deref && is_borrow p.ty) || go p
      | _ -> false
    in
    go p
  in
  let check_written p = if through_borrow p then raise Unsupported in
  let check_borrowed (p : place) =
    if is_target p.ty then raise Unsupported;
    check_written p
  in
  let check_given (p : place) = if is_borrow p.ty then raise Unsupported in
  let visitor =
    object (self)
      inherit [_] LlbcAstUtils.iter_crate as super

      method! visit_type_decl_ref env tref =
        (match TypeDecls.find_opt tref.id crate.type_decls with
        | Some d -> check_instance tref.generics.types (field_types d)
        | None -> ());
        super#visit_type_decl_ref env tref

      method! visit_trait_impl_ref env iref =
        (match TraitImpls.find_opt iref.id crate.trait_impls with
        | Some d ->
            let types = ref d.impl_trait.generics.types in
            AssocTypeId.Map.iter
              (fun _ (ty : trait_assoc_ty_impl binder) ->
                types := ty.binder_value.value :: !types)
              d.types;
            check_instance iref.generics.types !types
        | None -> ());
        super#visit_trait_impl_ref env iref

      method! visit_fn_ptr env ptr =
        let check args (s : fun_sig) =
          check_instance args (s.output :: s.inputs)
        in
        (match ptr.kind with
        | Fun id -> (
            match FunDecls.find_opt id crate.fun_decls with
            | Some d -> check ptr.generics.types d.signature
            | None -> ())
        | TraitMethod (tref, id) -> (
            let trait = tref.trait_decl_ref in
            match TraitDecls.find_opt trait.id crate.trait_decls with
            | Some d -> (
                match TraitMethodId.Map.find_opt id d.methods with
                | Some m ->
                    check
                      (trait.generics.types @ ptr.generics.types)
                      m.binder_value.signature
                | None -> ())
            | None -> ()));
        super#visit_fn_ptr env ptr

      method! visit_TFnPtr env f =
        if mentions ~cut:false (TFnPtr f) then raise Unsupported;
        super#visit_TFnPtr env f

      method! visit_TDynTrait env d =
        if mentions ~cut:false (TDynTrait d) then raise Unsupported;
        super#visit_TDynTrait env d

      method! visit_UnaryOp env op x =
        (match op with
        | Cast kind ->
            let visitor =
              object
                inherit [_] iter_statement as super

                method! visit_TRef env r ty kind =
                  if kind = RMut && is_target ty then raise Unsupported;
                  super#visit_TRef env r ty kind
              end
            in
            visitor#visit_cast_kind () kind
        | _ -> ());
        super#visit_UnaryOp env op x

      method! visit_RvRef env p kind metadata =
        if kind <> BShared && kind <> BShallow then check_borrowed p;
        super#visit_RvRef env p kind metadata

      method! visit_RawPtr env p kind metadata =
        if kind = RMut then check_borrowed p;
        super#visit_RawPtr env p kind metadata

      method! visit_Move env p =
        check_written p;
        super#visit_Move env p

      method! visit_Assign env p rv =
        check_written p;
        super#visit_Assign env p rv

      method! visit_SetDiscriminant env p id =
        check_written p;
        super#visit_SetDiscriminant env p id

      method! visit_Drop env p fn kind unwind =
        check_written p;
        super#visit_Drop env p fn kind unwind

      method! visit_Call env call dest unwind =
        check_written dest;
        check_given dest;
        List.iter
          (function
            | Move p | Copy (p, _) -> check_given p
            | _ -> ())
          call.args;
        super#visit_Call env call dest unwind

      method! visit_fun_sig env s =
        List.iter
          (fun ty -> if mentions ~cut:true ty then raise Unsupported)
          (s.output :: s.inputs);
        super#visit_fun_sig env s

      method! visit_global_decl env d =
        if mentions ~cut:false d.ty then raise Unsupported;
        super#visit_global_decl env d

      method! visit_trait_impl env d =
        List.iter
          (fun ty -> if mentions ~cut:false ty then raise Unsupported)
          d.impl_trait.generics.types;
        super#visit_trait_impl env d

      method! visit_type_decl env (d : type_decl) =
        (* Nothing else in it matters *)
        List.iter (self#visit_ty env) (field_types d)
    end
  in
  try
    TypeDecls.iter (fun _ d -> visitor#visit_type_decl () d) crate.type_decls;
    FunDecls.iter (fun _ d -> visitor#visit_fun_decl () d) crate.fun_decls;
    GlobalDecls.iter
      (fun _ d -> visitor#visit_global_decl () d)
      crate.global_decls;
    TraitImpls.iter (fun _ d -> visitor#visit_trait_impl () d) crate.trait_impls;
    true
  with Unsupported -> false

(** Replace the mutable borrows that the crate only reads through with shared
    borrows: see the comments at the top of the file. *)
let share_read_only_borrows (crate : crate) : crate =
  match List.filter (is_read_only crate) (candidates crate) with
  | [] -> crate
  | targets ->
      let is_target ty = List.mem (ty_erase_regions ty) targets in
      let visitor =
        object
          inherit [_] LlbcAstUtils.map_crate as super

          method! visit_TRef env r ty kind =
            if kind = RMut && is_target ty then
              super#visit_TRef env r ty RShared
            else super#visit_TRef env r ty kind
        end
      in
      {
        crate with
        type_decls = TypeDecls.map (visitor#visit_type_decl ()) crate.type_decls;
        fun_decls = FunDecls.map (visitor#visit_fun_decl ()) crate.fun_decls;
        global_decls =
          GlobalDecls.map (visitor#visit_global_decl ()) crate.global_decls;
        trait_decls =
          TraitDecls.map (visitor#visit_trait_decl ()) crate.trait_decls;
        trait_impls =
          TraitImpls.map (visitor#visit_trait_impl ()) crate.trait_impls;
      }
