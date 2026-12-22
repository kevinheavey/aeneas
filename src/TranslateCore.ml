(** Some utilities for the translation *)

open Contexts
open ExtractName

(** The local logger *)
let log = Logging.translate_log

type trans_ctx = decls_ctx [@@deriving show]

type fun_and_loops = {
  f : Pure.fun_decl;
  loops : Pure.fun_decl list;
  bodies : Pure.fun_decl list;
}

(** Lookup the function generated for a loop, or for the body of a loop.

    We have to look at the loop ids, because the identifiers of the loops of a
    function are not necessarily contiguous: the micro-passes can eliminate a
    loop. *)
let find_loop_fun (f : fun_and_loops) (loop_id : Pure.LoopId.id * bool) :
    Pure.fun_decl option =
  List.find_opt
    (fun (d : Pure.fun_decl) -> d.loop_id = Some loop_id)
    (if snd loop_id then f.bodies else f.loops)

type pure_fun_translation_no_loops = Pure.fun_decl
type pure_fun_translation = fun_and_loops

let trans_ctx_to_fmt_env (ctx : trans_ctx) : Print.fmt_env =
  Print.Contexts.decls_ctx_to_fmt_env ctx

let trans_ctx_to_pure_fmt_env (ctx : trans_ctx) : PrintPure.fmt_env =
  PrintPure.decls_ctx_to_fmt_env ctx

let name_to_string (ctx : trans_ctx) =
  Print.name_to_string (trans_ctx_to_fmt_env ctx)

let fun_sig_to_string (ctx : trans_ctx) =
  Charon.Print.fun_sig_to_string (trans_ctx_to_fmt_env ctx) "" "  "

let name_to_simple_name (ctx : trans_ctx) (n : Types.name) : string list =
  let mctx = Charon.NameMatcher.ctx_from_crate ctx.crate in
  name_to_simple_name mctx n

let name_with_generics_to_simple_name (ctx : trans_ctx)
    ?(prefix : Types.name option = None) ?(keep_var_generics = false)
    (name : Types.name) (p : Types.generic_params) (g : Types.generic_args) :
    string list =
  let mctx = Charon.NameMatcher.ctx_from_crate ctx.crate in
  name_with_generics_to_simple_name mctx ~prefix ~keep_var_generics name p g

let name_matcher_expr_to_simple_name span (n : NameMatcher.expr) : string =
  name_matcher_expr_to_extract_name span n

let match_name_find_opt (ctx : trans_ctx) (name : Types.name)
    (m : 'a NameMatcher.NameMatcherMap.t) : 'a option =
  let mctx = NameMatcher.ctx_from_crate ctx.crate in
  ExtractBuiltin.NameMatcherMap.find_opt mctx name m

let match_name_with_generics_find_opt (ctx : trans_ctx) (name : Types.name)
    (generics : Types.generic_args) (m : 'a NameMatcher.NameMatcherMap.t) :
    'a option =
  let mctx = NameMatcher.ctx_from_crate ctx.crate in
  ExtractBuiltin.NameMatcherMap.find_with_generics_opt mctx name generics m

let trait_name_with_generics_to_simple_name (ctx : trans_ctx)
    ?(prefix : Types.name option = None) ?(keep_var_generics = false)
    (n : Types.name) (p : Types.generic_params) (g : Types.generic_args) :
    string list =
  name_with_generics_to_simple_name ctx ~prefix ~keep_var_generics n p g

let name_to_pattern_string (span : Meta.span option) (ctx : trans_ctx)
    (n : Types.name) : string =
  let mctx = Charon.NameMatcher.ctx_from_crate ctx.crate in
  let c : Charon.NameMatcher.to_pat_config =
    { tgt = TkPattern; use_trait_decl_refs = match_with_trait_decl_refs }
  in
  let pat = LlbcAstUtils.name_to_pattern span mctx c n in
  Charon.NameMatcher.pattern_to_string { tgt = TkPattern } pat

let name_with_generics_to_pattern_string (span : Meta.span option)
    (ctx : trans_ctx) (n : Types.name) (params : Types.generic_params)
    (args : Types.generic_args) : string =
  let mctx = Charon.NameMatcher.ctx_from_crate ctx.crate in
  let c : Charon.NameMatcher.to_pat_config =
    { tgt = TkPattern; use_trait_decl_refs = match_with_trait_decl_refs }
  in
  let pat =
    LlbcAstUtils.name_with_generics_to_pattern span mctx c params n args
  in
  Charon.NameMatcher.pattern_to_string { tgt = TkPattern } pat
