(** Normalize the concrete integer operations of fearless_simd before trait
    analysis. A single Simd bound otherwise pulls in mutually recursive
    associated types for the entire instruction set. *)

open Types
open TypesUtils
open Expressions
open LlbcAst
open LlbcAstUtils

exception Unsupported of string

let reject span what =
  raise
    (Unsupported
       ("Unsupported fearless_simd " ^ what ^ "\n" ^ Errors.span_to_string span))

let external_simd (m : item_meta) =
  match m.name with
  | PeIdent ("fearless_simd", _) :: _ -> not m.is_local
  | _ -> false

let simd_type (m : item_meta) =
  match m.name with
  | [ _; PeIdent ("generated", _); PeIdent (modname, _); PeIdent (name, _) ]
    when external_simd m -> (
      match (modname, name) with
      | "avx2", "Avx2"
      | "sse2", "Sse2"
      | ( "simd_types",
          ( "u8x16"
          | "u8x32"
          | "u16x8"
          | "u32x4"
          | "u64x2"
          | "u32x8"
          | "mask8x16"
          | "mask8x32" ) ) -> Some name
      | _ -> None)
  | _ -> None

let operand_ty = function
  | Copy (p, _) | Read p | Move p -> p.ty
  | Constant c -> c.ty

(** Specialize local helpers with a single [S : Simd] bound at concrete call
    sites. Resolve associated types and methods from Charon's impl evidence, so
    this never relies on a particular supertrait index or ordering. *)
let specialize (crate : crate) =
  let module Sub = Charon.Substitute in
  let trait id n =
    match TraitDecls.find_opt id crate.trait_decls with
    | Some d when external_simd d.item_meta -> (
        match d.item_meta.name with
        | [
         _; PeIdent ("generated", _); PeIdent ("simd_trait", _); PeIdent (s, _);
        ] -> s = n
        | _ -> false)
    | _ -> false
  in
  let generic (d : fun_decl) =
    match d.generics with
    | {
     types = [ v ];
     trait_clauses = [ c ];
     const_generics = [];
     trait_type_constraints = [];
     _;
    } ->
        let t = c.trait.binder_value in
        d.item_meta.is_local && d.src = NormalFun && trait t.id "Simd"
        && t.generics.types = [ TVar (Free v.index) ]
    | _ -> false
  in
  let next = ref 0 and copies : (_, fun_decl) Hashtbl.t = Hashtbl.create 8 in
  let fresh () =
    while FunDeclId.Map.mem (FunDeclId.of_int !next) crate.fun_decls do
      incr next
    done;
    let id = FunDeclId.of_int !next in
    incr next;
    id
  in
  let instantiate (d : fun_decl) (g : generic_args) =
    let span = d.item_meta.span in
    let missing what = reject span ("specialization of " ^ what) in
    let get what = function
      | Some x -> x
      | None -> missing what
    in
    let ty, evidence, suffix =
      match (g.types, g.trait_refs) with
      | ( [ (TAdt t as ty) ],
          [ { binder_regions = []; binder_value = evidence; _ } ] ) -> (
          let tok = get "token" (TypeDecls.find_opt t.id crate.type_decls) in
          match simd_type tok.item_meta with
          | Some (("Avx2" | "Sse2") as suffix) -> (ty, evidence, suffix)
          | _ -> missing "backend")
      | _ -> missing "generic arguments"
    in
    let rec resolve (r : trait_ref) =
      match r.kind with
      | TraitImpl i ->
          let impl =
            get "implementation" (TraitImpls.find_opt i.id crate.trait_impls)
          in
          (impl, i.generics)
      | ParentClause (r, idx, { regions = [] }) ->
          let impl, args = resolve r in
          let p =
            get "supertrait"
              (List.nth_opt impl.implied_trait_refs (TraitClauseId.to_int idx))
          in
          if p.binder_regions <> [] then missing "higher-ranked trait";
          let subst = Sub.make_subst_from_generics impl.generics args Self in
          resolve (Sub.trait_ref_substitute subst p.binder_value)
      | _ -> missing "trait reference"
    in
    let impl, _ = resolve evidence in
    match Hashtbl.find_opt copies (d.def_id, impl.def_id) with
    | Some copy -> copy.def_id
    | None ->
        let visitor =
          object (self)
            inherit [_] map_crate as super

            method! visit_TVar env v =
              match v with
              | Free _ -> ty
              | _ -> super#visit_TVar env v

            method! visit_Clause env v regions =
              match v with
              | Free _ -> evidence.kind
              | _ -> super#visit_Clause env v regions

            method! visit_TTraitType env r id args =
              if trait r.trait_decl_ref.id "Simd" then
                let impl, _ = resolve (self#visit_trait_ref env r) in
                let t =
                  get "associated type" (AssocTypeId.Map.find_opt id impl.types)
                in
                t.binder_value.value
              else super#visit_TTraitType env r id args

            method! visit_fn_ptr env f =
              let f = super#visit_fn_ptr env f in
              match f.kind with
              | TraitMethod (r, id)
                when trait r.trait_decl_ref.id "SimdBase"
                     || trait r.trait_decl_ref.id "SimdMask" ->
                  let impl, args = resolve r in
                  let fn =
                    get "method"
                      (Sub.lookup_and_subst_trait_impl_method impl id args
                         f.generics)
                  in
                  { kind = Fun fn.id; generics = fn.generics }
              | Fun id -> (
                  match FunDecls.find_opt id crate.fun_decls with
                  | Some fn when generic fn -> missing "nested generic helper"
                  | _ -> f)
              | _ -> f

            method! visit_CTraitConst env r id =
              if trait r.trait_decl_ref.id "SimdBase" then (
                let decl =
                  TraitDecls.find r.trait_decl_ref.id crate.trait_decls
                in
                let c =
                  get "constant" (AssocConstId.Map.find_opt id decl.consts)
                in
                if c.name <> "LEN" then missing c.name;
                let n =
                  match
                    (self#visit_trait_ref env r).trait_decl_ref.generics.types
                  with
                  | TAdt t :: _ -> (
                      let td =
                        get "vector" (TypeDecls.find_opt t.id crate.type_decls)
                      in
                      match simd_type td.item_meta with
                      | Some "u8x16" -> 16
                      | Some "u8x32" -> 32
                      | _ -> missing "LEN")
                  | _ -> missing "LEN"
                in
                CInteger (UnsignedInteger (Usize, Z.of_int n)))
              else super#visit_CTraitConst env r id
          end
        in
        let name =
          match List.rev d.item_meta.name with
          | PeIdent (n, i) :: rest ->
              List.rev (PeIdent (n ^ "_" ^ suffix, i) :: rest)
          | _ -> missing "function name"
        in
        let generics = { d.generics with types = []; trait_clauses = [] } in
        let copy =
          visitor#visit_fun_decl ()
            {
              d with
              def_id = fresh ();
              generics;
              item_meta = { d.item_meta with name };
            }
        in
        Hashtbl.add copies (d.def_id, impl.def_id) copy;
        copy.def_id
  in
  let rewrite =
    object
      inherit [_] map_crate as super

      method! visit_fn_ptr env f =
        match f.kind with
        | Fun id -> (
            match FunDecls.find_opt id crate.fun_decls with
            | Some d when generic d ->
                let id = instantiate d f.generics in
                {
                  kind = Fun id;
                  generics =
                    { empty_generic_args with regions = f.generics.regions };
                }
            | _ -> super#visit_fn_ptr env f)
        | _ -> super#visit_fn_ptr env f
    end
  in
  let fun_decls =
    FunDecls.map
      (fun (d : fun_decl) ->
        if d.item_meta.is_local && not (generic d) then
          rewrite#visit_fun_decl () d
        else d)
      crate.fun_decls
  in
  let copies_of id =
    Hashtbl.fold
      (fun (src, _) (d : fun_decl) acc -> if src = id then d :: acc else acc)
      copies []
    |> List.sort (fun (a : fun_decl) (b : fun_decl) ->
           compare a.item_meta.name b.item_meta.name)
  in
  let groups =
    List.concat_map
      (function
        | FunGroup (NonRecGroup id) as group -> (
            match FunDecls.find_opt id fun_decls with
            | Some d when generic d ->
                let ds = copies_of id in
                if ds = [] then
                  reject d.item_meta.span
                    "generic helper without concrete callers";
                List.map
                  (fun (d : fun_decl) -> FunGroup (NonRecGroup d.def_id))
                  ds
            | _ -> [ group ])
        | FunGroup (RecGroup ids) as group ->
            List.iter
              (fun id ->
                match FunDecls.find_opt id fun_decls with
                | Some d when generic d ->
                    reject d.item_meta.span "recursive generic helper"
                | _ -> ())
              ids;
            [ group ]
        | group -> [ group ])
      (Option.get crate.declarations)
  in
  (* Leave generic declarations in other groups intact so unsupported
     recursion and indirect references are diagnosed instead of dangling. *)
  let replaced = Hashtbl.create 8 in
  Hashtbl.iter (fun (id, _) _ -> Hashtbl.replace replaced id ()) copies;
  let originals =
    FunDecls.filter (fun id _ -> not (Hashtbl.mem replaced id)) fun_decls
  in
  let fun_decls =
    FunDeclId.Map.of_list
      (Hashtbl.fold
         (fun _ (d : fun_decl) acc -> (d.def_id, Ok d) :: acc)
         copies
         (FunDeclId.Map.bindings originals))
  in
  { crate with fun_decls; declarations = Some groups }

let lower (crate : crate) =
  let lookup id = TypeDecls.find_opt id crate.type_decls in
  let name id = Option.bind (lookup id) (fun d -> simd_type d.item_meta) in
  let rec shape = function
    | TAdt { builtin = Some TTuple; generics = { types = [ a; b ]; _ }; _ } ->
        shape a ^ "," ^ shape b
    | TAdt { id; _ } -> Option.value ~default:"?" (name id)
    | TScalar (Charon.Values.TInteger (Unsigned U8)) -> "u8"
    | TScalar (Charon.Values.TInteger (Unsigned U32)) -> "u32"
    | TScalar (Charon.Values.TInteger (Unsigned U64)) -> "u64"
    | TRef (_, TSlice (t, _), RShared) -> "&[" ^ shape t ^ "]"
    | _ -> "?"
  in
  let operation span (meta : item_meta) inputs output =
    match meta.name with
    | [ _; PeIdent ("generated", _); PeIdent (m, _); PeImpl _; PeIdent (op, _) ]
      -> (
        let args = List.map shape inputs and res = shape output in
        match (m, op, args, res) with
        | "avx2", "assume_supported", [], "Avx2" -> "avx2"
        | "sse2", "assume_supported", [], "Sse2" -> "sse2"
        | "simd_types", "from_slice", [ ("Avx2" | "Sse2"); "&[u8]" ], "u8x16" ->
            "bytes16"
        | "simd_types", "from_slice", [ ("Avx2" | "Sse2"); "&[u8]" ], "u8x32" ->
            "bytes32"
        | "simd_types", "from_slice", [ ("Avx2" | "Sse2"); "&[u32]" ], "u32x8"
          -> "words"
        | "simd_types", "simd_eq", [ "u8x16"; "u8x16" ], "mask8x16" ->
            "equalBytes"
        | "simd_types", "splat", [ ("Avx2" | "Sse2"); "u32" ], "u32x4" ->
            "splat32"
        | "simd_types", "splat", [ ("Avx2" | "Sse2"); "u64" ], "u64x2" ->
            "splat64"
        | "simd_types", "to_bytes", [ "u32x4" ], "u8x16" -> "wordBytes"
        | "simd_types", "to_bytes", [ "u64x2" ], "u8x16" -> "doubleWordBytes"
        | "ops", "bitor", [ "mask8x16"; "mask8x16" ], "mask8x16" -> "eitherMask"
        | "simd_types", "simd_eq", [ "u8x16"; "u8" ], "mask8x16" -> "eq16"
        | "simd_types", "simd_eq", [ "u8x32"; "u8" ], "mask8x32" -> "eq32"
        | "simd_types", "to_bitmask", [ "mask8x16" ], "u64" -> "bits16"
        | "simd_types", "to_bitmask", [ "mask8x32" ], "u64" -> "bits32"
        | "simd_types", "simd_gt", [ "u8x16"; "u8" ], "mask8x16" -> "gt"
        | "simd_types", "simd_lt", [ "u8x16"; "u8" ], "mask8x16" -> "lt"
        | "ops", "bitand", [ "mask8x16"; "mask8x16" ], "mask8x16" -> "both"
        | "ops", "bitor", [ "u8x16"; "u8" ], "u8x16" -> "orByte"
        | "simd_types", "select", [ "mask8x16"; "u8x16"; "u8x16" ], "u8x16" ->
            "select"
        | "simd_types", "widen", [ "u8x16" ], "u16x8,u16x8" -> "widen"
        | "simd_types", "widen", [ "u16x8" ], "u32x4,u32x4" -> "extend"
        | "simd_types", "combine", [ "u32x4"; "u32x4" ], "u32x8" -> "join"
        | "ops", "mul", [ "u32x8"; "u32x8" ], "u32x8" -> "mul"
        | "ops", "add", [ "u32x8"; "u32x8" ], "u32x8" -> "add"
        | "simd_types", "reduce_sum", [ "u32x8" ], "u32" -> "sum"
        | _ -> reject span (op ^ "(" ^ String.concat ", " args ^ ") -> " ^ res))
    | _ -> reject span "function path"
  in
  (* Follow references only after erasing the Simd evidence. Retain local
     declarations and explicit Charon roots, including unrelated traits. *)
  let seen = Hashtbl.create 64 and pending = Queue.create () in
  let enqueue key =
    if not (Hashtbl.mem seen key) then (
      Hashtbl.add seen key ();
      Queue.push key pending)
  in
  let root key (m : item_meta) =
    if m.is_local || m.started_from then enqueue key
  in
  FunDecls.iter
    (fun id (d : fun_decl) -> root (IdFun id) d.item_meta)
    crate.fun_decls;
  TypeDecls.iter
    (fun id (d : type_decl) -> root (IdType id) d.item_meta)
    crate.type_decls;
  GlobalDecls.iter
    (fun id (d : global_decl) -> root (IdGlobal id) d.item_meta)
    crate.global_decls;
  TraitDecls.iter
    (fun id (d : trait_decl) -> root (IdTraitDecl id) d.item_meta)
    crate.trait_decls;
  TraitImpls.iter
    (fun id (d : trait_impl) -> root (IdTraitImpl id) d.item_meta)
    crate.trait_impls;
  let fun_decls, type_decls, trait_decls, trait_impls, global_decls =
    (ref [], ref [], ref [], ref [], ref [])
  in
  (* A single generic method (e.g. simd_eq) can be instantiated with
     both scalar and vector operands. Give each lowered signature its own
     declaration, independent of which call is visited first. *)
  let builtins = Hashtbl.create 20 and ids = Hashtbl.create 20 in
  let next = ref 0 in
  let builtin_id key =
    match Hashtbl.find_opt ids key with
    | Some id -> id
    | None ->
        while FunDeclId.Map.mem (FunDeclId.of_int !next) crate.fun_decls do
          incr next
        done;
        let id = FunDeclId.of_int !next in
        incr next;
        Hashtbl.add ids key id;
        id
  in
  let visitor =
    object (self)
      inherit [_] map_crate as super

      method! visit_type_decl_id _ id =
        enqueue (IdType id);
        id

      method! visit_fun_decl_id _ id =
        enqueue (IdFun id);
        id

      method! visit_global_decl_id _ id =
        enqueue (IdGlobal id);
        id

      method! visit_trait_decl_id _ id =
        enqueue (IdTraitDecl id);
        id

      method! visit_trait_impl_id _ id =
        enqueue (IdTraitImpl id);
        id

      method! visit_statement _ st = super#visit_statement st.span st

      method! visit_TAdt span t =
        match name t.id with
        | None -> super#visit_TAdt span t
        | Some n ->
            (match (n, t.generics.types) with
            | ("Sse2" | "Avx2"), [] -> ()
            | _, [ s ] when List.mem (shape s) [ "Sse2"; "Avx2" ] -> ()
            | _ -> reject span ("backend for " ^ n));
            super#visit_TAdt span { t with generics = empty_generic_args }

      method! visit_operand span op =
        match op with
        | Copy (({ ty = TAdt t; _ } as p), _) when Option.is_some (name t.id) ->
            super#visit_operand span (Read p)
        | _ -> super#visit_operand span op

      method! visit_Call span call dest unwind =
        let normal () = super#visit_Call span call dest unwind in
        match call.func with
        | FnOpRegular { kind = Fun id; generics = g } -> (
            match FunDecls.find_opt id crate.fun_decls with
            | Some d when external_simd d.item_meta ->
                let inputs = List.map operand_ty call.args in
                let tag = operation span d.item_meta inputs dest.ty in
                (* Preserve the slice lifetime and the token type parameter for
                   loads. Other supported operations have monomorphic lane types. *)
                let params, args, inputs =
                  match inputs with
                  | [ _; TRef (_, TSlice _, RShared) ] ->
                      ( {
                          empty_generic_params with
                          types = d.generics.types;
                          regions = d.generics.regions;
                        },
                        {
                          empty_generic_args with
                          types = g.types;
                          regions = g.regions;
                        },
                        d.signature.inputs )
                  | _ -> (empty_generic_params, empty_generic_args, inputs)
                in
                let name =
                  List.map
                    (fun n -> PeIdent (n, Disambiguator.zero))
                    [ "fearless_simd"; "aeneas"; tag ]
                in
                let id = builtin_id (id, tag) in
                let signature = { d.signature with inputs; output = dest.ty } in
                let d =
                  {
                    def_id = id;
                    item_meta = { d.item_meta with name };
                    src = NormalFun;
                    generics = params;
                    signature;
                    body = OpaqueBody;
                  }
                in
                Hashtbl.replace builtins id (self#visit_fun_decl span d);
                let func = FnOpRegular { kind = Fun id; generics = args } in
                super#visit_Call span { call with func } dest unwind
            | _ -> normal ())
        | _ -> normal ()
    end
  in
  while not (Queue.is_empty pending) do
    match Queue.pop pending with
    | IdFun id ->
        if not (Hashtbl.mem builtins id) then
          Option.iter
            (fun (d : fun_decl) ->
              if external_simd d.item_meta then
                reject d.item_meta.span "indirect call";
              let d = visitor#visit_fun_decl d.item_meta.span d in
              fun_decls := (id, Ok d) :: !fun_decls)
            (FunDecls.find_opt id crate.fun_decls)
    | IdType id ->
        Option.iter
          (fun (d : type_decl) ->
            let d =
              match simd_type d.item_meta with
              | Some _ ->
                  {
                    d with
                    generics = empty_generic_params;
                    kind = Opaque;
                    monomorphic_layouts = [];
                  }
              | None ->
                  if external_simd d.item_meta then
                    reject d.item_meta.span "vector type";
                  d
            in
            let d = visitor#visit_type_decl d.item_meta.span d in
            type_decls := (id, Ok d) :: !type_decls)
          (TypeDecls.find_opt id crate.type_decls)
    | IdTraitDecl id ->
        Option.iter
          (fun (d : trait_decl) ->
            if external_simd d.item_meta then
              reject d.item_meta.span "trait dispatch";
            let d = visitor#visit_trait_decl d.item_meta.span d in
            trait_decls := (id, Ok d) :: !trait_decls)
          (TraitDecls.find_opt id crate.trait_decls)
    | IdTraitImpl id ->
        Option.iter
          (fun (d : trait_impl) ->
            if external_simd d.item_meta then
              reject d.item_meta.span "trait dispatch";
            let d = visitor#visit_trait_impl d.item_meta.span d in
            trait_impls := (id, Ok d) :: !trait_impls)
          (TraitImpls.find_opt id crate.trait_impls)
    | IdGlobal id ->
        Option.iter
          (fun (d : global_decl) ->
            let d = visitor#visit_global_decl d.item_meta.span d in
            global_decls := (id, Ok d) :: !global_decls)
          (GlobalDecls.find_opt id crate.global_decls)
  done;
  let keep key id = if Hashtbl.mem seen key then Some id else None in
  let filter =
    object
      inherit [_] filter_decl_id
      method! visit_fun_decl_id () id = keep (IdFun id) id

      method! visit_type_decl_id () id =
        if Option.is_some (name id) then None else keep (IdType id) id

      method! visit_trait_decl_id () id = keep (IdTraitDecl id) id
      method! visit_trait_impl_id () id = keep (IdTraitImpl id) id
      method! visit_global_decl_id () id = keep (IdGlobal id) id
    end
  in
  (* The original dependency groups still place vector types in a cycle
     with Simd. The erased opaque types have no dependencies. *)
  let types =
    List.filter_map
      (fun (id, _) ->
        Option.map (fun _ -> TypeGroup (NonRecGroup id)) (name id))
      !type_decls
  in
  let operations =
    Hashtbl.to_seq builtins |> List.of_seq
    |> List.sort (fun (a, _) (b, _) -> FunDeclId.compare_id a b)
    |> List.map (fun (id, d) ->
           fun_decls := (id, Ok d) :: !fun_decls;
           FunGroup (NonRecGroup id))
  in
  let declarations =
    Option.map
      (fun groups ->
        types @ operations @ filter#visit_declaration_groups () groups)
      crate.declarations
  in
  {
    crate with
    declarations;
    fun_decls = FunDeclId.Map.of_list !fun_decls;
    type_decls = TypeDeclId.Map.of_list !type_decls;
    trait_decls = TraitDeclId.Map.of_list !trait_decls;
    trait_impls = TraitImplId.Map.of_list !trait_impls;
    global_decls = GlobalDeclId.Map.of_list !global_decls;
  }

let apply (crate : crate) =
  if
    TypeDeclId.Map.exists
      (fun _ -> function
        | Ok (d : type_decl) -> external_simd d.item_meta
        | Error _ -> false)
      crate.type_decls
  then lower (specialize crate)
  else crate
