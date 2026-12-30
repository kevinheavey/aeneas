open Values
open Contexts
open InterpUtils

(** Do we only need the contexts at the end of the evaluation, and not the
    expression? *)
val evaluating_for_context : unit -> bool

(** Compute a fixed-point for the context at the entry of the loop. We also
    return:
    - the contexts at the breaks, if we evaluate the body from the fixed point
    - the sets of fixed ids
    - the map from region group id to the corresponding abstraction appearing in
      the fixed point (this is useful to compute the return type of the loop
      backward functions for instance). Note that this is a partial map: the
      loop doesn't necessarily introduce an abstraction for each input region of
      the function.

    Rem.: the list of symbolic values should be computable by simply exploring
    the fixed point environment and listing all the symbolic values we find. In
    the future, we might want to do something more precise, by listing only the
    values which are read or modified (some symbolic values may be ignored). *)
val compute_loop_entry_fixed_point :
  config ->
  Meta.span ->
  loop_id ->
  (* This function is the function to evaluate the loop body (eval_statement applied
     to the proper arguments). We need to take it as input because [compute_loop_entry_fixed_point]
     is mutually recursive with [eval_statement], but doesn't live in the same module. *)
  Cps.stl_cm_fun ->
  eval_ctx ->
  eval_ctx * eval_ctx list * ids_sets

type break_ctx =
  | NoBreak  (** The loop doesn't contain any break *)
  | Single
      (** There is a single break statement, so we don't join the break contexts
      *)
  | Multiple of (eval_ctx * abs list)  (** We joined multiple break contexts *)

val compute_loop_break_context :
  config ->
  Meta.span ->
  LoopId.id ->
  eval_ctx list ->
  eval_ctx ->
  AbsId.Set.t ->
  DummyVarId.Set.t ->
  break_ctx
