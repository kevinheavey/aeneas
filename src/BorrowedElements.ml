(** A pass which selects the models of the library functions that move values
    holding mutable borrows. *)

open Types
open LlbcAst
open LlbcAstUtils

(** The functions which have such a model. The type of the elements is always
    the first type parameter. *)
let functions : (string * string) list =
  [
    ("alloc::vec::{alloc::vec::Vec<@T>}::push", "push_borrowed");
    ("alloc::vec::{alloc::vec::Vec<@T>}::pop", "pop_borrowed");
    ( "alloc::vec::{core::iter::traits::collect::IntoIterator<alloc::vec::Vec<@T>, \
       @T, alloc::vec::into_iter::IntoIter<@T, @A>>}::into_iter",
      "into_iter_borrowed" );
    ( "alloc::vec::into_iter::{core::iter::traits::iterator::Iterator<alloc::vec::into_iter::IntoIter<@T, \
       @A>, @T>}::next",
      "next_borrowed" );
    ("core::mem::take", "take_borrowed");
  ]

(** The model of a library function such as [Vec::push] says what the function
    returns and how it updates its arguments. This is not enough if the elements
    are themselves mutable borrows:
    {[
      fn pair<'a>(a: &'a mut [u8], b: &'a mut [u8]) -> Vec<&'a mut [u8]> {
        let mut out = Vec::new();
        out.push(a);
        out.push(b);
        out
      }
    ]}
    The caller of [pair] can write through the elements, so its translation has
    a backward function which splits the final vector into the final values of
    [a] and [b]. It is composed of a backward function for each call to [push],
    which the interpreter introduces for the lifetime inside the elements:
    {[
      let (out, push_back) <- push_borrowed Vec.new a
      let (out1, push_back1) <- push_borrowed out b
      let back := fun v =>
        let (v1, b) := push_back1 v
        let (_, a) := push_back v1
        (a, b)
    ]}
    What it does depends on the function, and the type of the function does not
    tell. For the functions above, the library has a second model which returns
    it. We redirect the calls with such elements to a copy of the declaration
    which has the name of this model.

    We do not change the calls to the other functions: as their model does not
    return the function that the caller expects, Lean rejects the result. *)
let select_models (crate : crate) : crate =
  let patterns =
    List.map
      (fun (pattern, model) -> (NameMatcher.parse_pattern pattern, model))
      functions
  in
  let models =
    FunDecls.fold
      (fun id (f : fun_decl) models ->
        if f.item_meta.is_local then models
        else
          match
            List.find_opt
              (fun (pattern, _) ->
                ExtractName.match_name crate pattern f.item_meta.name)
              patterns
          with
          | Some (_, model) -> FunDeclId.TreeMap.add id model models
          | None -> models)
      crate.fun_decls FunDeclId.TreeMap.empty
  in
  if FunDeclId.TreeMap.is_empty models then crate
  else
    let infos =
      let decls, _, _, _, _, _ =
        split_declarations (Option.get crate.declarations)
      in
      List.fold_left
        (fun infos decl ->
          (* The errors are reported by the actual analysis *)
          try TypesAnalysis.analyze_type_declaration_group None crate infos decl
          with Errors.CFailure _ -> infos)
        TypeDeclId.TreeMap.empty decls
    in
    let next_id =
      ref
        (List.fold_left
           (fun n (id, _) -> max n (FunDeclId.to_int id + 1))
           0
           (FunDeclId.Map.bindings crate.fun_decls))
    in
    (* From the function to its copy *)
    let copies = ref FunDeclId.TreeMap.empty in
    let copy_of (id : fun_decl_id) : fun_decl_id =
      match FunDeclId.TreeMap.find_opt id !copies with
      | Some id -> id
      | None ->
          let id' = FunDeclId.of_int !next_id in
          incr next_id;
          copies := FunDeclId.TreeMap.add id id' !copies;
          id'
    in
    let visitor =
      object
        inherit [_] map_statement as super

        method! visit_fn_ptr env f =
          let f = super#visit_fn_ptr env f in
          match (f.kind, f.generics.types) with
          | Fun id, ty :: _
            when FunDeclId.TreeMap.mem id models
                 && TypesUtils.ty_has_mut_borrows infos ty ->
              { f with kind = Fun (copy_of id) }
          | _ -> f
      end
    in
    let fun_decls =
      FunDecls.map
        (fun (f : fun_decl) ->
          match f.body with
          | StructuredBody body ->
              let body =
                { body with body = visitor#visit_block () body.body }
              in
              { f with body = StructuredBody body }
          | _ -> f)
        crate.fun_decls
    in
    if FunDeclId.TreeMap.is_empty !copies then crate
    else
      let copy_decl ((id, id') : fun_decl_id * fun_decl_id) =
        let f = Option.get (FunDecls.find_opt id crate.fun_decls) in
        let model = FunDeclId.TreeMap.find id models in
        let name =
          match List.rev f.item_meta.name with
          | PeIdent (_, d) :: name -> List.rev (PeIdent (model, d) :: name)
          | _ -> f.item_meta.name
        in
        ( id',
          Ok
            {
              f with
              def_id = id';
              item_meta = { f.item_meta with name };
              body = OpaqueBody;
            } )
      in
      let fun_decls =
        FunDeclId.Map.of_list
          (FunDeclId.Map.bindings fun_decls
          @ List.map copy_decl (FunDeclId.TreeMap.bindings !copies))
      in
      let declarations =
        Option.map
          (List.concat_map (fun (g : declaration_group) ->
               match g with
               | FunGroup (NonRecGroup id) -> (
                   match FunDeclId.TreeMap.find_opt id !copies with
                   | Some id' -> [ g; FunGroup (NonRecGroup id') ]
                   | None -> [ g ])
               | _ -> [ g ]))
          crate.declarations
      in
      { crate with fun_decls; declarations }
