open Values
open Contexts
open Cps
open InterpUtils

(** End a borrow identified by its id, while preserving the invariants.

    If the borrow is inside another borrow/an abstraction or contains loans,
    [end_borrow] will end those borrows/abstractions/loans first. *)
val end_borrow :
  config -> Meta.span -> ?snapshots:bool -> unique_borrow_id -> cm_fun

(** End a set of borrows identified by their ids, while preserving the
    invariants. *)
val end_borrows :
  config -> Meta.span -> ?snapshots:bool -> unique_borrow_id_set -> cm_fun

(** End a loan identified by its id, while preserving the invariants *)
val end_loan : config -> Meta.span -> ?snapshots:bool -> loan_id -> cm_fun

(** End a set of loans identified by their ids, while preserving the invariants
*)
val end_loans : config -> Meta.span -> ?snapshots:bool -> loan_id_set -> cm_fun

(** End an abstraction while preserving the invariants. *)
val end_abs :
  config -> Meta.span -> ?snapshots:bool -> AbsId.id -> int -> cm_fun

(** End a set of abstractions while preserving the invariants. *)
val end_abs_set :
  config -> Meta.span -> ?snapshots:bool -> AbsIdWithLevelSet.t -> cm_fun

(** End a borrow and return the resulting environment, ignoring synthesis *)
val end_borrow_no_synth :
  config ->
  Meta.span ->
  ?snapshots:bool ->
  unique_borrow_id ->
  eval_ctx ->
  eval_ctx

(** End a set of borrows and return the resulting environment, ignoring
    synthesis *)
val end_borrows_no_synth :
  config ->
  Meta.span ->
  ?snapshots:bool ->
  unique_borrow_id_set ->
  eval_ctx ->
  eval_ctx

(** End a loan and return the resulting environment, ignoring synthesis *)
val end_loan_no_synth :
  config -> Meta.span -> ?snapshots:bool -> loan_id -> eval_ctx -> eval_ctx

(** End a set of loans and return the resulting environment, ignoring synthesis
*)
val end_loans_no_synth :
  config -> Meta.span -> ?snapshots:bool -> loan_id_set -> eval_ctx -> eval_ctx

(** End a set of loans and return the resulting environment, ignoring synthesis.

    Contrary to [end_loans_no_synth], the function doesn't fail if one of the
    loan ids actually doesn't exist in the context. *)
val try_end_loans_no_synth :
  config -> Meta.span -> ?snapshots:bool -> loan_id_set -> eval_ctx -> eval_ctx

(** End an abstraction and return the resulting environment, ignoring synthesis
*)
val end_abs_no_synth :
  config ->
  Meta.span ->
  ?snapshots:bool ->
  AbsId.id ->
  abs_level ->
  eval_ctx ->
  eval_ctx

(** End a set of abstractions and return the resulting environment, ignoring
    synthesis *)
val end_abs_set_no_synth :
  config ->
  Meta.span ->
  ?snapshots:bool ->
  AbsIdWithLevelSet.t ->
  eval_ctx ->
  eval_ctx

(** Promote a reserved mut borrow to a mut borrow, while preserving the
    invariants.

    Reserved borrows are special mutable borrows which are created as shared
    borrows then promoted to mutable borrows upon their first use.

    This function replaces the reserved borrow with a mutable borrow, then
    replaces the corresponding shared loan with a mutable loan (after having
    ended the other shared borrows which point to this loan). *)
val promote_reserved_mut_borrow :
  config -> Meta.span -> loan_id -> shared_borrow_id -> cm_fun

(** Return [true] if a symbolic value appears outside of the abstractions *)
val concrete_symbolic_in_ctx : eval_ctx -> symbolic_value_id -> bool

(** Drop the projections of values that have no mutable borrow, which only delay
    the end of shared loans. *)
val drop_shared_projections :
  ?recoverable:bool ->
  Meta.span ->
  eval_ctx ->
  abstract_shared_borrows ->
  abstract_shared_borrows

(** The value has no loans and no borrows, except maybe shared borrows *)
val only_shared_borrows_in_value : Meta.span -> eval_ctx -> tvalue -> bool

(** Drop the shared borrow projections whose loan is in the same abstraction. We
    take the regions to normalize the projection types with. *)
val drop_self_borrows :
  eval_ctx -> (Types.region_set * tavalue) list -> tavalue list

(** Evaluate a loop or a join. If this fails, try again and let
    {!simplify_dummy_values_useless_abs} end all the calls which only keep shared
    borrows (its option [end_shared]). A join compares contexts: if some of them
    ended such a call and others did not, they don't match, so we have to take the
    same decision everywhere. Ending a shared borrow gives nothing back. *)
val retry_ending_shared_calls : (unit -> 'a) -> 'a

(** Give a region to the borrows of a type whose regions are erased *)
val ty_replace_erased_regions : Types.region -> Types.ty -> Types.ty

(** Transform an abstraction to an abstraction where the values are not
    structured.

    For instance:
    {[
      abs {
        (mut_borrow l0, mut_borrow l1, _)
      }

          ~~>

      abs {
        mut_borrow l0
        mut_borrow l1
      }
    ]}

    Rem.: we do this to simplify the merging of abstractions. We can do this
    because for now we don't support nested borrows. In order to implement
    support for nested borrows, we will probably need to maintain the structure
    of the avalues.

    Parameters:
    {ul
     {- [recoverable]: a switch join can retry with separate continuations if
        destructuring would lose nested borrows. Defaults to [false].
     }
     {- [abs_kind] }
     {- [can_end] }
     {- [destructure_shared_values]: if [true], explore shared values and
        whenever we find a shared loan, move it elsewhere by replacing it with
        the same value without the shared loan, and adding another ashared loan
        in the abstraction. For instance:
        {[
          abs { ML l0 (0, ML l1 1) }

              ~~>

          abs {
            ML l0 (0, 1),
            ML l1 1 }
        ]}
     }
     {- [ctx] }
     {- [abs] }
    } *)
val destructure_abs :
  ?recoverable:bool ->
  Meta.span ->
  abs_kind ->
  can_end:bool ->
  destructure_shared_values:bool ->
  eval_ctx ->
  abs ->
  abs

(** Return [true] if the values in an abstraction are destructured.

    We simply destructure it and check that it gives the identity.

    The input boolean is [destructure_shared_value]. See {!destructure_abs}. *)
val abs_is_destructured : Meta.span -> bool -> eval_ctx -> abs -> bool

(** Attempts to eliminate useless ended shared loans.

    TODO: will not be necessary once we destructure the avalues. *)
val eliminate_ended_shared_loans : Meta.span -> eval_ctx -> eval_ctx

(** Simplify the dummy values in a context by removing as many as possible and
    ending as many borrows as possible.

    We remove all the dummy values which:
    - contain no loans/borrows.
    - contain symbolic values (including those containing borrows: it is
      tantamount to ending preemptively the outer borrows)

    We also:
    - end the borrows which are inside dummy and don't themselves contain loans
    - end the region abstractions which can be ended because they contain no
      loans
    - end the loan projectors which can be ended because the corresponding
      symbolic value doesn't appear anywhere else in the context We ignore the
      abstractions which are specified by the set of abstraction ids (we do not
      end them, nor their loans).

    With [end_shared], also end the abstractions which borrow a symbolic value
    of an abstraction that stays, if all these borrows are shared. This can
    leave partially ended projections behind, so only do it if joining the
    contexts fails otherwise. *)
val simplify_dummy_values_useless_abs :
  ?end_shared:bool ->
  config ->
  ?snapshots:bool ->
  ?filter_avalues:bool ->
  Meta.span ->
  cm_fun
