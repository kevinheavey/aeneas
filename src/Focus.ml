(** Select LLBC entry points after Charon has named anonymous functions. A
    closure can be reached through its parent even if Rust path resolution
    cannot name it as a Charon starting point. Keep complete declaration groups
    and all references, including implementations and initializers. Never
    replace an unselected callee by an opaque declaration. *)
open Charon

open LlbcAst
open GAstUtils
open Meta

let apply (crate : crate) roots =
  let reject = ExtractControlLean.reject in
  let env = Print.crate_to_fmt_env crate in
  let select path =
    if path = "" then reject "Empty LLBC function pattern";
    let matches = ExtractControlLean.matches_path path in
    let candidates =
      FunDecls.fold
        (fun id (f : fun_decl) acc ->
          if matches (Print.name_to_string env f.item_meta.name) then
            (id, f) :: acc
          else acc)
        crate.fun_decls []
    in
    match candidates with
    | [] -> reject "No LLBC function matching %s" path
    | [ (id, { body = StructuredBody _; _ }) ] -> IdFun id
    | [ _ ] -> reject "Expected a structured body for %s" path
    | _ -> reject "Ambiguous LLBC function name %s" path
  in
  let groups =
    match crate.declarations with
    | Some ds -> ds
    | None -> reject "LLBC function selection requires ordered declarations"
  in
  let members =
    List.fold_left
      (fun m g ->
        let ids = declaration_group_to_list g in
        List.fold_left (fun m id -> AnyDeclIdMap.add id ids m) m ids)
      AnyDeclIdMap.empty groups
  in
  let seen = ref AnyDeclIdSet.empty in
  let pending = Queue.create () in
  let add id =
    if not (AnyDeclIdSet.mem id !seen) then (
      seen := AnyDeclIdSet.add id !seen;
      Queue.push id pending)
  in
  let visitor =
    object
      inherit [_] LlbcAstUtils.iter_crate
      method! visit_type_decl_id () id = add (IdType id)
      method! visit_fun_decl_id () id = add (IdFun id)
      method! visit_global_decl_id () id = add (IdGlobal id)
      method! visit_trait_decl_id () id = add (IdTraitDecl id)
      method! visit_trait_impl_id () id = add (IdTraitImpl id)
    end
  in
  List.iter
    (fun path ->
      let id = select path in
      if not (AnyDeclIdMap.mem id members) then
        reject "Function outside ordered declarations: %s" path;
      add id)
    roots;
  while not (Queue.is_empty pending) do
    let id = Queue.pop pending in
    Option.iter (List.iter add) (AnyDeclIdMap.find_opt id members);
    match id with
    | IdFun x ->
        Option.iter
          (visitor#visit_fun_decl ())
          (FunDecls.find_opt x crate.fun_decls)
    | IdType x ->
        Option.iter
          (visitor#visit_type_decl ())
          (TypeDecls.find_opt x crate.type_decls)
    | IdGlobal x ->
        Option.iter
          (visitor#visit_global_decl ())
          (GlobalDecls.find_opt x crate.global_decls)
    | IdTraitDecl x ->
        Option.iter
          (visitor#visit_trait_decl ())
          (TraitDecls.find_opt x crate.trait_decls)
    | IdTraitImpl x ->
        Option.iter
          (visitor#visit_trait_impl ())
          (TraitImpls.find_opt x crate.trait_impls)
  done;
  let keep id = AnyDeclIdSet.mem id !seen in
  {
    crate with
    declarations =
      Some
        (List.filter
           (fun g -> List.exists keep (declaration_group_to_list g))
           groups);
    fun_decls =
      FunDeclId.Map.filter (fun id _ -> keep (IdFun id)) crate.fun_decls;
    type_decls =
      TypeDeclId.Map.filter (fun id _ -> keep (IdType id)) crate.type_decls;
    global_decls =
      GlobalDeclId.Map.filter
        (fun id _ -> keep (IdGlobal id))
        crate.global_decls;
    trait_decls =
      TraitDeclId.Map.filter
        (fun id _ -> keep (IdTraitDecl id))
        crate.trait_decls;
    trait_impls =
      TraitImplId.Map.filter
        (fun id _ -> keep (IdTraitImpl id))
        crate.trait_impls;
    entry_point = None;
  }
