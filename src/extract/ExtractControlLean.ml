(** Normal control-flow projection. Operations in a basic block are
    observations, not an implementation of their Rust semantics. The edges,
    switch labels and exits come from typed ULLBC nodes, never from parsing
    pretty-printed MIR. *)

open Charon
open UllbcAst

exception Unsupported of string

let reject fmt = Printf.ksprintf (fun s -> raise (Unsupported s)) fmt

(* Lean and OCaml have different escapes for control characters. Preserve
   non-ASCII UTF-8 verbatim, including in names and literal operands. *)
let quote s =
  let b = Buffer.create 64 in
  Buffer.add_char b '"';
  String.iter
    (function
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | ('\000' .. '\031' | '\127') as c ->
          Printf.bprintf b "\\x%02x" (Char.code c)
      | c -> Buffer.add_char b c)
    s;
  Buffer.add_char b '"';
  Buffer.contents b

let list elts = "[" ^ String.concat ", " elts ^ "]"
let pc = BlockId.to_string

let statement env (s : statement) =
  let record kind =
    Some
      ("." ^ kind ^ " "
      ^ quote (Print.Ullbc.statement_kind_to_string env "" s.kind))
  in
  match s.kind with
  | Assign (p, rv) ->
      Some
        (".assign "
        ^ quote (Print.place_to_string env p)
        ^ " "
        ^ quote (Print.rvalue_to_string env rv))
  | SetDiscriminant _ -> record "tag"
  | Assert _ -> record "check"
  | PlaceMention _ -> record "mention"
  | Nop | StorageLive _ | StorageDead _ | Borrowck _ -> None

let target destinations id =
  match List.nth_opt destinations (BranchId.to_int id) with
  | Some b -> pc b
  | None -> reject "Invalid ULLBC branch index"

let switch env data destinations =
  let target = target destinations in
  let op =
    match data.scrutinee with
    | SwitchValue x -> ".value " ^ quote (Print.operand_to_string env x)
    | SwitchDiscriminant p -> ".variant " ^ quote (Print.place_to_string env p)
  in
  let arm label id = "(" ^ quote label ^ ", " ^ target id ^ ")" in
  let arms, fallback =
    match GAstUtils.switch_as_if data with
    | Some (yes, no) -> ([ arm "true" yes; arm "false" no ], None)
    | None ->
        let case (value, id) =
          let label =
            PrintFmt.pp_to_string (fun fmt ->
                PrintFmt.pp_match_pattern env fmt value)
          in
          arm label id
        in
        (List.map case data.branches, data.fallback)
  in
  let other =
    match fallback with
    | None -> "none"
    | Some id -> "(some " ^ target id ^ ")"
  in
  ".switch (" ^ op ^ ") " ^ list arms ^ " " ^ other

let block env (blocks : block array) idx (b : block) =
  let next id = ".jump " ^ pc id in
  let term = b.terminator.kind in
  let record kind =
    "." ^ kind ^ " " ^ quote (Print.Ullbc.terminator_kind_to_string env "" term)
  in
  (* A normal edge cannot lead into cleanup code. Check this explicitly
     instead of turning an invalid target into a spurious abort. *)
  let validate id =
    let n = BlockId.to_int id in
    if n >= Array.length blocks || blocks.(n).kind <> Regular then
      reject "Invalid normal edge from bb%d to bb%d" idx n
  in
  if b.kind <> Regular then "none"
  else
    let ops = List.filter_map (statement env) b.statements in
    let ops, exit =
      match term with
      | Goto id ->
          validate id;
          (ops, next id)
      | Switch (data, dests) ->
          List.iter validate dests;
          (ops, switch env data dests)
      | Call (call, dest, id, _) ->
          validate id;
          let invoke =
            ".call "
            ^ quote (Print.place_to_string env dest)
            ^ " "
            ^ quote (Print.call_to_string env "" call)
          in
          (ops @ [ invoke ], next id)
      | Drop (_, _, _, id, _) | DropEmptyBox (_, id, _) ->
          validate id;
          (ops @ [ record "drop" ], next id)
      | TAssert (a, id, _) ->
          validate id;
          ( ops @ [ ".check " ^ quote (Print.assertion_to_string env a) ],
            next id )
      | Return -> (ops, ".ret")
      | Panic _ | UndefinedBehavior -> (ops, ".abort")
      | UnwindResume | UnwindTerminate _ ->
          reject "Unwind terminator in a regular block bb%d" idx
      | InlineAsm _ -> reject "Unsupported inline assembly at bb%d" idx
    in
    "some ⟨" ^ list ops ^ ", " ^ exit ^ "⟩"

(* Keep these observations separate from the view over control-flow events.
   They are generated only for selected functions. No step reparses a
   pretty-printed instruction to recover its operator or operands. *)
module Data = struct
  open Expressions

  let scalar ty = "." ^ Print.scalar_type_to_string ty

  let arg env (x : operand) =
    let place op (p : place) =
      let ty =
        match p.ty with
        | TScalar ty -> scalar ty
        | _ -> ".other"
      in
      Printf.sprintf "(.%s %s %s)" op (quote (Print.place_to_string env p)) ty
    in
    match x with
    | Move p -> place "move" p
    | Read p -> place "read" p
    | Copy (p, _) -> place "copy" p
    | Constant { kind = CBool b; _ } -> Printf.sprintf "(.bool %b)" b
    | Constant { kind = CInteger v; ty = TScalar ty } ->
        let n =
          match v with
          | UnsignedInteger (_, n) | SignedInteger (_, n) -> n
        in
        Printf.sprintf "(.int %s (%s))" (scalar ty) (Print.big_int_to_string n)
    | Constant _ -> "(.constant " ^ quote (Print.operand_to_string env x) ^ ")"

  let overflow = function
    | OPanic -> ".panic"
    | OUB -> ".ub"
    | OWrap -> ".wrap"

  let bin op =
    let arith name mode = "(." ^ name ^ " " ^ overflow mode ^ ")" in
    match op with
    | BitXor -> ".xor"
    | BitAnd -> ".and"
    | BitOr -> ".or"
    | Eq -> ".eq"
    | Lt -> ".lt"
    | Le -> ".le"
    | Ne -> ".ne"
    | Ge -> ".ge"
    | Gt -> ".gt"
    | Cmp -> ".cmp"
    | Add mode -> arith "add" mode
    | Sub mode -> arith "sub" mode
    | Mul mode -> arith "mul" mode
    | Div mode -> arith "div" mode
    | Rem mode -> arith "rem" mode
    | Shl mode -> arith "shl" mode
    | Shr mode -> arith "shr" mode

  let args env xs = list (List.map (arg env) xs)

  let value env rv =
    let a = arg env in
    match rv with
    | Use (x, _) -> ".use " ^ a x
    | UnaryOp (Not, x) -> ".not " ^ a x
    | UnaryOp (Neg mode, x) -> ".neg " ^ overflow mode ^ " " ^ a x
    | UnaryOp (Cast (CastScalar ty), x) -> ".cast " ^ scalar ty ^ " " ^ a x
    | BinaryOp (op, x, y) ->
        Printf.sprintf ".binary %s %s %s" (bin op) (a x) (a y)
    | Aggregate (AggregatedArray _, xs) -> ".array " ^ args env xs
    | Aggregate (AggregatedAdt (ty, v, None), xs) ->
        let variant =
          match v with
          | None -> "none"
          | Some v -> "(some " ^ Types.VariantId.to_string v ^ ")"
        in
        Printf.sprintf ".construct %s %s %s"
          (quote (Print.type_decl_ref_to_string env ty))
          variant (args env xs)
    | _ -> ".other " ^ quote (Print.rvalue_to_string env rv)

  let row env (b : block) =
    if b.kind <> Regular then "none"
    else
      let write p rhs =
        Printf.sprintf "⟨%s, %s⟩" (quote (Print.place_to_string env p)) rhs
      in
      let assignment (s : statement) =
        match s.kind with
        | Assign (p, rv) -> Some (write p (value env rv))
        | _ -> None
      in
      let writes = List.filter_map assignment b.statements in
      let writes =
        match b.terminator.kind with
        | Call ({ func; args = xs; _ }, dest, _, _) ->
            let callee =
              match func with
              | FnOpRegular ptr ->
                  ".call " ^ quote (Print.fn_ptr_kind_to_string env ptr.kind)
              | FnOpDynamic (x, _) -> ".indirect " ^ arg env x
            in
            writes @ [ write dest (callee ^ " " ^ args env xs) ]
        | _ -> writes
      in
      "some " ^ list writes

  (* Same normal edges as the event program. Preserve the typed operand
     rather than relying on the formatting of a switch label. *)
  let edge env (b : block) =
    if b.kind <> Regular then "none"
    else
      let step =
        match b.terminator.kind with
        | Goto id
        | Call (_, _, id, _)
        | Drop (_, _, _, id, _)
        | DropEmptyBox (_, id, _)
        | TAssert (_, id, _) -> ".jump " ^ pc id
        | Switch (data, dests) -> (
            match (data.scrutinee, GAstUtils.switch_as_if data) with
            | SwitchValue x, Some (yes, no) ->
                Printf.sprintf ".branch %s %s %s" (arg env x) (target dests yes)
                  (target dests no)
            | _ -> ".other")
        | Return -> ".ret"
        | Panic _
        | UndefinedBehavior
        | UnwindResume
        | UnwindTerminate _
        | InlineAsm _ -> ".other"
      in
      "some (" ^ step ^ ")"
end

let emit env (decl : fun_decl) body data boolean =
  let env = PrintUtils.fmt_env_push_generics_and_preds env decl.generics in
  let blocks : block array = Array.of_list body in
  if Array.length blocks = 0 || blocks.(0).kind <> Regular then
    reject "Expected a regular entry block";
  let code = Array.mapi (block env blocks) blocks in
  let writes =
    if data || boolean then Some (Array.map (Data.row env) blocks) else None
  in
  let edges =
    if boolean then Some (Array.map (Data.edge env) blocks) else None
  in
  (code, writes, edges)

let valid_name s =
  s <> ""
  && String.for_all
       (function
         | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' -> true
         | _ -> false)
       s

(* A shortened path can select a method even in the presence of complex
   type arguments. Match wildcard segments literally except for '*' and
   require exactly one match. Never guess which of two methods was meant. *)
let matches_path path =
  let pieces = List.map Str.quote (String.split_on_char '*' path) in
  let pattern = Str.regexp ("^\\(.*::\\)?" ^ String.concat ".*" pieces ^ "$") in
  fun key -> Str.string_match pattern key 0

let selector ?(prefix = "fn_") index spec =
  let name, path =
    match String.index_opt spec '=' with
    | Some i ->
        let alias = String.sub spec 0 i in
        if not (valid_name alias) then
          reject "Invalid control projection alias %s" alias;
        (prefix ^ alias, String.sub spec (i + 1) (String.length spec - i - 1))
    | None -> ("body" ^ string_of_int index, spec)
  in
  (name, matches_path path)

(* Source fragments only disambiguate paths. The emitted program still
   comes entirely from the chosen ULLBC body. *)
let source_filter spec =
  match String.index_opt spec '=' with
  | Some i when i + 1 < String.length spec ->
      let alias = String.sub spec 0 i in
      if not (valid_name alias) then
        reject "Invalid -control-source alias %s" alias;
      let text = String.sub spec (i + 1) (String.length spec - i - 1) in
      let pattern = Str.regexp_string text in
      let contains source =
        try
          ignore (Str.search_forward pattern source 0);
          true
        with Not_found -> false
      in
      ("fn_" ^ alias, contains)
  | _ -> reject "Expected -control-source alias=text"

let select crate names sources data boolean =
  let filters = List.map source_filter sources in
  let aliases = List.map fst filters in
  if List.length aliases <> List.length (List.sort_uniq String.compare aliases)
  then reject "Duplicate -control-source alias";
  let env = Print.crate_to_fmt_env crate in
  let items = ref [] in
  GAstUtils.FunDecls.iter
    (fun _ (d : fun_decl) ->
      if d.item_meta.is_local then
        match d.body with
        | UnstructuredBody body ->
            let name = Print.name_to_string env d.item_meta.name in
            items := (name, (d, body.body)) :: !items
        | StructuredBody _ ->
            reject "Use Charon --ullbc for the Lean control projection"
        | ErrorBody _ -> reject "Charon reported an error in a local body"
        | _ -> ())
    crate.fun_decls;
  let items = List.sort (fun (a, _) (b, _) -> String.compare a b) !items in
  let lookup i spec =
    let alias, matches = selector i spec in
    let source = List.assoc_opt alias filters in
    let accepts (name, ((d : fun_decl), _)) =
      matches name
      &&
      match source with
      | None -> true
      | Some contains ->
          Option.fold ~none:false ~some:contains d.item_meta.source_text
    in
    match List.filter accepts items with
    | [ item ] -> (alias, item)
    | [] -> reject "No local ULLBC body matching %s" spec
    | _ -> reject "Ambiguous ULLBC function name %s" spec
  in
  let items =
    if names = [] then
      List.mapi (fun i item -> ("body" ^ string_of_int i, item)) items
    else List.mapi lookup names
  in
  List.iter
    (fun alias ->
      if not (List.mem_assoc alias items) then
        reject "Unknown -control-source function alias: %s" alias)
    aliases;
  if items = [] then reject "No local ULLBC functions";
  let unique f =
    List.length (List.sort_uniq String.compare (List.map f items))
    = List.length items
  in
  if not (unique fst && unique (fun (_, (key, _)) -> key)) then
    reject "Duplicate function name or alias in control projection";
  let check flag xs =
    let aliases = List.map (fun s -> "fn_" ^ s) xs in
    List.iter
      (fun alias ->
        if not (List.mem_assoc alias items) then
          reject "Unknown %s function alias: %s" flag alias)
      aliases;
    aliases
  in
  let aliases = check "-control-data" data in
  let decisions = check "-control-boolean" boolean in
  List.map
    (fun (alias, (name, (d, body))) ->
      ( alias,
        name,
        emit env d body (List.mem alias aliases) (List.mem alias decisions) ))
    items

(* Do not infer field widths by adding up their declared types. Charon
   records the offsets actually chosen by rustc, even for packed and
   padded records. Require a unique target and reject symbolic sizes. *)
let layouts (crate : crate) specs =
  let open Types in
  let env = Print.crate_to_fmt_env crate in
  let chosen what name (n : size) =
    match n.chosen with
    | Some
        (SizeExprConstant { kind = CInteger (UnsignedInteger (Usize, n)); _ })
      -> Print.big_int_to_string n
    | _ -> reject "No concrete %s for %s" what name
  in
  let select spec =
    if not (String.contains spec '=') then
      reject "Expected -control-layout alias=path";
    let alias, matches = selector ~prefix:"layout_" 0 spec in
    let candidates =
      GAstUtils.TypeDecls.fold
        (fun _ (d : type_decl) acc ->
          let name = Print.name_to_string env d.item_meta.name in
          if d.item_meta.is_local && matches name then (name, d) :: acc else acc)
        crate.type_decls []
    in
    match candidates with
    | [] -> reject "No local type matching %s" spec
    | [
     ( name,
       {
         kind = Struct fields;
         layout =
           [
             ( target,
               {
                 size;
                 align;
                 variant_layouts = [ Some { field_offsets; _ } ];
                 _;
               } );
           ];
         _;
       } );
    ] ->
        let field (f : field) (off : offset_expr) =
          match off.chosen with
          | Some offset when offset >= 0 ->
              Printf.sprintf "(%s, %d)" (quote f.field_name) offset
          | _ -> reject "No chosen offset for %s.%s" name f.field_name
        in
        if List.length fields <> List.length field_offsets then
          reject "Wrong field count for %s" name;
        let offsets = List.map2 field fields field_offsets in
        ( alias,
          Printf.sprintf "⟨%s, %s, %s, %s, %s⟩" (quote name) (quote target)
            (chosen "size" name size)
            (chosen "alignment" name align)
            (list offsets) )
    | [ (name, _) ] ->
        reject "Expected a single-target struct layout for %s" name
    | _ -> reject "Ambiguous local type matching %s" spec
  in
  let layouts = List.map select specs in
  if
    List.length (List.sort_uniq String.compare (List.map fst layouts))
    <> List.length layouts
  then reject "Duplicate control layout alias";
  layouts

let extract (crate : crate) dir functions sources data boolean layout_specs =
  let layouts = layouts crate layout_specs in
  let items =
    if
      layouts <> [] && functions = [] && sources = [] && data = []
      && boolean = []
    then []
    else select crate functions sources data boolean
  in
  let name = "Control_" ^ crate.name in
  if not (valid_name name) then
    reject "Expected an ASCII crate identifier for the output module";
  let rec mkdir dir =
    if not (Sys.file_exists dir) then (
      mkdir (Filename.dirname dir);
      Sys.mkdir dir 0o777)
  in
  mkdir dir;
  let file = Filename.concat dir (name ^ ".lean") in
  let out = open_out file in
  Fun.protect
    ~finally:(fun () -> close_out out)
    (fun () ->
      let line fmt = Printf.fprintf out (fmt ^^ "\n") in
      line "-- Normal control flow extracted by Aeneas from Charon ULLBC.";
      line "import Aeneas.Control%s\n"
        (if boolean <> [] then ".Boolean"
         else if data = [] && layouts = [] then ""
         else ".Data");
      line "open Aeneas.Control";
      line "namespace %s\n" name;
      line "set_option maxRecDepth 8192";
      line "set_option maxHeartbeats 4000000\n";
      (* Large array literals can use several GiB during Lean elaboration.
         Keep each expression small while preserving the original indices. *)
      List.iter
        (fun (alias, value) ->
          line "def %s : Aeneas.Control.Data.Layout :=\n  %s\n" alias value)
        layouts;
      let emit_table i kind alias code =
        let prefix, rows, ty =
          match kind with
          | `Blocks -> ("blocks", "Program", "Program")
          | `Edges _ ->
              ( "edges",
                "Aeneas.Control.Boolean.Edges",
                "Aeneas.Control.Boolean.Graph" )
          | `Writes ->
              ("writes", "Aeneas.Control.Data.Rows", "Aeneas.Control.Data.Table")
        in
        let chunk = 16 in
        let n = Array.length code in
        let parts =
          List.init
            ((n + chunk - 1) / chunk)
            (fun j ->
              let start = j * chunk in
              let part =
                Array.sub code start (min (n - start) chunk)
                |> Array.to_list |> String.concat ",\n  "
              in
              let key = Printf.sprintf "%s%d_%d" prefix i j in
              line "private def %s : %s := #[\n  %s]" key rows part;
              key)
        in
        let body =
          match kind with
          | `Edges table ->
              Printf.sprintf ".ofChunks %s %d #%s" table chunk (list parts)
          | `Writes -> Printf.sprintf ".ofChunks %d #%s" chunk (list parts)
          | `Blocks -> String.concat " ++ " parts
        in
        line "def %s : %s :=\n  %s\n" alias ty body
      in
      List.iteri
        (fun i (alias, _, (code, writes, edges)) ->
          emit_table i `Blocks alias code;
          let table = "data_" ^ alias in
          Option.iter (emit_table i `Writes table) writes;
          Option.iter (emit_table i (`Edges table) ("bool_" ^ alias)) edges)
        items;
      line "def programs : List (String × Program) :=";
      line "  [%s]\n"
        (String.concat ",\n   "
           (List.map
              (fun (alias, key, _) ->
                Printf.sprintf "(%s, %s)" (quote key) alias)
              items));
      line "end %s" name)
