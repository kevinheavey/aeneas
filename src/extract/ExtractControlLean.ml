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

let switch env data destinations =
  let target id =
    match List.nth_opt destinations (BranchId.to_int id) with
    | Some b -> pc b
    | None -> reject "Invalid ULLBC branch index"
  in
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

let emit env (decl : fun_decl) body =
  let env = PrintUtils.fmt_env_push_generics_and_preds env decl.generics in
  let blocks : block array = Array.of_list body in
  if Array.length blocks = 0 || blocks.(0).kind <> Regular then
    reject "Expected a regular entry block";
  Array.mapi (block env blocks) blocks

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
let selector index spec =
  let name, path =
    match String.index_opt spec '=' with
    | Some i ->
        let alias = String.sub spec 0 i in
        if not (valid_name alias) then
          reject "Invalid control projection alias %s" alias;
        ("fn_" ^ alias, String.sub spec (i + 1) (String.length spec - i - 1))
    | None -> ("body" ^ string_of_int index, spec)
  in
  let pieces = List.map Str.quote (String.split_on_char '*' path) in
  let pattern = Str.regexp ("^\\(.*::\\)?" ^ String.concat ".*" pieces ^ "$") in
  (name, fun key -> Str.string_match pattern key 0)

let select crate names =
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
    match List.filter (fun (name, _) -> matches name) items with
    | [ item ] -> (alias, item)
    | [] -> reject "No local ULLBC body matching %s" spec
    | _ -> reject "Ambiguous ULLBC function name %s" spec
  in
  let items =
    if names = [] then
      List.mapi (fun i item -> ("body" ^ string_of_int i, item)) items
    else List.mapi lookup names
  in
  if items = [] then reject "No local ULLBC functions";
  let unique f =
    List.length (List.sort_uniq String.compare (List.map f items))
    = List.length items
  in
  if not (unique fst && unique (fun (_, (key, _)) -> key)) then
    reject "Duplicate function name or alias in control projection";
  List.map
    (fun (alias, (name, (d, body))) -> (alias, name, emit env d body))
    items

let extract (crate : crate) dir functions =
  let items = select crate functions in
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
      line "import Aeneas.Control\n";
      line "open Aeneas.Control";
      line "namespace %s\n" name;
      line "set_option maxRecDepth 8192";
      line "set_option maxHeartbeats 4000000\n";
      (* Large array literals can use several GiB during Lean elaboration.
         Keep each expression small while preserving the original indices. *)
      List.iteri
        (fun i (alias, _, code) ->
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
                let key = Printf.sprintf "blocks%d_%d" i j in
                line "private def %s : Program := #[\n  %s]" key part;
                key)
          in
          line "def %s : Program :=\n  %s\n" alias (String.concat " ++ " parts))
        items;
      line "def programs : List (String × Program) :=";
      line "  [%s]\n"
        (String.concat ",\n   "
           (List.map
              (fun (alias, key, _) ->
                Printf.sprintf "(%s, %s)" (quote key) alias)
              items));
      line "end %s" name)
