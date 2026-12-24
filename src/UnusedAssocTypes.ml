(** A pass which removes associated types that nothing refers to. *)

open Types
open LlbcAst
open LlbcAstUtils
open Meta

let log = Logging.pre_passes_log

module AssocTypeOf = struct
  type t = TraitDeclId.id * AssocTypeId.id [@@deriving show, ord]

  let to_string = show
  let pp_t = pp
  let show_t = show
end

module AssocTypeSet = Collections.MakeSet (AssocTypeOf)

(** The dependencies of an item, among [ids]. We follow the rules that Charon
    uses to order the declarations ([reorder_decls.rs]). *)
let item_deps (crate : crate) (ids : AnyDeclIdSet.t) (id : item_id) :
    AnyDeclIdSet.t =
  let deps = ref AnyDeclIdSet.empty in
  (* An item of a trait (or of an impl) does not depend on this trait *)
  let parent = ref None in
  (* A definition contains its own id: this is not a use *)
  let seen_self = ref false in
  let add dep =
    if dep = id && not !seen_self then seen_self := true
    else if AnyDeclIdSet.mem dep ids && Some dep <> !parent then
      deps := AnyDeclIdSet.add dep !deps
  in
  let visitor =
    object (self)
      inherit [_] iter_crate
      method! visit_type_decl_id _ id = add (IdType id)
      method! visit_fun_decl_id _ id = add (IdFun id)
      method! visit_global_decl_id _ id = add (IdGlobal id)
      method! visit_trait_decl_id _ id = add (IdTraitDecl id)
      method! visit_trait_impl_id _ id = add (IdTraitImpl id)

      (* A trait declaration only contains the signatures *)
      method! visit_trait_method env m =
        self#visit_fun_sig env m.signature;
        Option.iter
          (fun (d : fun_decl_ref) -> self#visit_generic_args env d.generics)
          m.default

      method! visit_trait_assoc_const env c =
        self#visit_ty env c.ty;
        Option.iter
          (fun (d : global_decl_ref) -> self#visit_generic_args env d.generics)
          c.default

      (* The definitions contain their own ids *)
      method! visit_item_meta _ _ = ()
      method! visit_type_source _ _ = ()
      method! visit_fun_source _ _ = ()
      method! visit_global_source _ _ = ()
      method! visit_trait_decl_source _ _ = ()
      method! visit_trait_impl_source _ _ = ()
    end
  in
  (match id with
  | IdType id ->
      Option.iter
        (visitor#visit_type_decl ())
        (TypeDecls.find_opt id crate.type_decls)
  | IdFun id -> (
      Option.iter
        (fun (d : fun_decl) ->
          (match d.src with
          | TraitDefaultFun (r, _) -> parent := Some (IdTraitDecl r.id)
          | TraitImplFun (r, _, _, _) -> parent := Some (IdTraitImpl r.id)
          | _ -> ());
          visitor#visit_fun_decl () d)
        (FunDecls.find_opt id crate.fun_decls);
      (* We ignored the trait while visiting the function *)
      match !parent with
      | Some (IdTraitDecl _ as p) ->
          parent := None;
          add p
      | _ -> ())
  | IdGlobal id ->
      Option.iter
        (fun (d : global_decl) ->
          (match d.src with
          | TraitDefaultGlobal (r, _) -> parent := Some (IdTraitDecl r.id)
          | TraitImplGlobal (r, _, _, _) -> parent := Some (IdTraitImpl r.id)
          | _ -> ());
          visitor#visit_global_decl () d)
        (GlobalDecls.find_opt id crate.global_decls)
  | IdTraitDecl id ->
      Option.iter
        (fun d -> visitor#visit_trait_decl () { d with vtable = None })
        (TraitDecls.find_opt id crate.trait_decls)
  | IdTraitImpl id ->
      Option.iter
        (visitor#visit_trait_impl ())
        (TraitImpls.find_opt id crate.trait_impls));
  !deps

(** Split a group which may not be recursive anymore *)
let split_group (crate : crate) (group : item_id list) : declaration_group list
    =
  let ids = AnyDeclIdSet.of_list group in
  let deps = List.map (fun id -> (id, item_deps crate ids id)) group in
  let module Scc = SCC.Make (OrderedAnyDeclId) in
  let sccs =
    Scc.compute
      (List.map
         (fun (id, d) -> (id, Scc.S.of_list (AnyDeclIdSet.elements d)))
         deps)
  in
  let mk ids : declaration_group =
    let is_rec =
      match ids with
      (* As Charon does: the declaration of a trait mentions [Self] *)
      | [ IdTraitDecl _ ] -> false
      | [ id ] -> AnyDeclIdSet.mem id (List.assoc id deps)
      | _ -> true
    in
    let group ids =
      match ids with
      | [ id ] when not is_rec -> NonRecGroup id
      | _ -> RecGroup ids
    in
    let all f =
      let l = List.filter_map f ids in
      if List.length l = List.length ids then Some (group l) else None
    in
    let ( <|> ) x f =
      match x with
      | Some _ -> x
      | None -> f ()
    in
    Option.map
      (fun g -> TypeGroup g)
      (all (function
        | IdType id -> Some id
        | _ -> None))
    <|> (fun () ->
    Option.map
      (fun g -> FunGroup g)
      (all (function
        | IdFun id -> Some id
        | _ -> None)))
    <|> (fun () ->
    Option.map
      (fun g -> GlobalGroup g)
      (all (function
        | IdGlobal id -> Some id
        | _ -> None)))
    <|> (fun () ->
    Option.map
      (fun g -> TraitDeclGroup g)
      (all (function
        | IdTraitDecl id -> Some id
        | _ -> None)))
    <|> (fun () ->
    Option.map
      (fun g -> TraitImplGroup g)
      (all (function
        | IdTraitImpl id -> Some id
        | _ -> None)))
    |> Option.value ~default:(MixedGroup (RecGroup ids))
  in
  List.map (fun (_, ids) -> mk ids) (SCC.SccId.Map.bindings sccs.sccs)

(** Remove the associated types with type parameters that nothing refers to.

    A method which returns an [impl Trait] has a hidden associated type:
    {[
      trait Ext: Iterator {
        fn twice<F: Fn(u32) -> u32>(self, f: F) -> Map<Self, impl Fn(u32) -> u32> { .. }
      }
          ~~>
      trait Ext: Iterator {
        type twice_ty<F>: Fn(u32) -> u32 = twice::closure<Self, F>;
        fn twice<F: Fn(u32) -> u32>(self, f: F) -> Map<Self, Self::twice_ty<F>> { .. }
      }
    ]}
    If all the calls use a known implementation, Charon replaces this type by
    its value everywhere, but still lists it in the trait and its impls. We can
    not translate associated types with parameters. This one also makes the
    trait mutually recursive with the type of the closure.

    An associated type is only a field of the trait: if nothing uses it,
    removing it has no effect on the rest of the program. We leave it (and later
    report an error) if there is a single use, be it in an unrelated
    declaration. *)
let remove_unused_assoc_types (crate : crate) : crate =
  let has_params (b : 'a binder) =
    not (TypesUtils.generic_params_only_regions b.binder_params)
  in
  let candidates =
    List.fold_left
      (fun set (d : trait_decl) ->
        AssocTypeId.Map.fold
          (fun ty b set ->
            if has_params b then AssocTypeSet.add (d.def_id, ty) set else set)
          d.types set)
      AssocTypeSet.empty
      (TraitDecls.values crate.trait_decls)
  in
  if AssocTypeSet.is_empty candidates then crate
  else
    let used = ref AssocTypeSet.empty in
    let use (r : trait_ref) id =
      used := AssocTypeSet.add (r.trait_decl_ref.id, id) !used
    in
    let visitor =
      object (self)
        inherit [_] iter_crate as super

        method! visit_TTraitType env r id args =
          use r id;
          super#visit_TTraitType env r id args

        method! visit_ItemClause env r id args clause regions =
          use r id;
          super#visit_ItemClause env r id args clause regions

        (* The definition of a type can mention the type itself, in its own
           bounds. The uses in the definitions of the other types count. *)
        method! visit_trait_decl env d =
          super#visit_trait_decl env { d with types = AssocTypeId.Map.empty };
          AssocTypeId.Map.iter
            (fun id (b : trait_assoc_ty binder) ->
              self#outside_of (d.def_id, id) (fun () ->
                  self#visit_generic_params env b.binder_params;
                  self#visit_trait_assoc_ty env b.binder_value))
            d.types

        method! visit_trait_impl env d =
          super#visit_trait_impl env { d with types = AssocTypeId.Map.empty };
          AssocTypeId.Map.iter
            (fun id (b : trait_assoc_ty_impl binder) ->
              self#outside_of (d.impl_trait.id, id) (fun () ->
                  self#visit_generic_params env b.binder_params;
                  self#visit_trait_assoc_ty_impl env b.binder_value))
            d.types

        method outside_of ty visit =
          let already = AssocTypeSet.mem ty !used in
          visit ();
          if not already then used := AssocTypeSet.remove ty !used
      end
    in
    visitor#visit_crate () crate;
    let removed = AssocTypeSet.diff candidates !used in
    if AssocTypeSet.is_empty removed then crate
    else
      let keep trait types =
        AssocTypeId.Map.filter
          (fun id _ -> not (AssocTypeSet.mem (trait, id) removed))
          types
      in
      let crate =
        {
          crate with
          trait_decls =
            TraitDecls.map
              (fun (d : trait_decl) -> { d with types = keep d.def_id d.types })
              crate.trait_decls;
          trait_impls =
            TraitImpls.map
              (fun (d : trait_impl) ->
                { d with types = keep d.impl_trait.id d.types })
              crate.trait_impls;
        }
      in
      let changed (id : item_id) =
        match id with
        | IdTraitDecl id ->
            AssocTypeSet.exists (fun (trait, _) -> trait = id) removed
        | _ -> false
      in
      let declarations =
        Option.map
          (List.concat_map (fun (g : declaration_group) ->
               match g with
               | MixedGroup (RecGroup ids) when List.exists changed ids ->
                   split_group crate ids
               | _ -> [ g ]))
          crate.declarations
      in
      { crate with declarations }
