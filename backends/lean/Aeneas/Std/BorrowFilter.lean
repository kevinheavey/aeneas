module
public import Aeneas.Std.Core.Default
public import Aeneas.Std.MutAdapters
public section

namespace Aeneas.Std
open Result

/-- Filtering an optional mutable reference can hide the borrow, but
cannot remove its referent. Only a retained reference can be written
back. The predicate sees a shared view and can fail. -/
@[expose]
def core.option.Option.filter_mut {T P : Type _} (pred : core.ops.function.FnOnce P T Bool)
    (x : Option T) (p : P) : Result (Option T × (Option T → Option T)) :=
  match x with
  | none => ok (none, fun _ => none)
  | some a => do
    let keep ← pred.call_once p a
    if keep then
      ok (some a, fun y => match y with | some b => some b | none => x)
    else
      ok (none, fun _ => x)

theorem core.option.Option.filter_mut.accept {T P : Type _} (pred : core.ops.function.FnOnce P T Bool)
    (a : T) (p : P) (keep : pred.call_once p a = ok true) :
    core.option.Option.filter_mut pred (some a) p
      ⦃ r back => r = some a ∧ ∀ b, back (some b) = some b ⦄ := by
  simp [core.option.Option.filter_mut,keep]

theorem core.option.Option.filter_mut.reject {T P : Type _} (pred : core.ops.function.FnOnce P T Bool)
    (a : T) (p : P) (drop : pred.call_once p a = ok false) :
    core.option.Option.filter_mut pred (some a) p = ok (none, fun _ => some a) := by
  simp [core.option.Option.filter_mut,drop]

/-- A residual cannot carry a mutable reference, so its backward
function has no input state to update. -/
@[expose]
def core.option.FromResidual.from_residual_mut (T : Type _) (r : Option Never) :
    Result (Option T × (Option T → Unit)) :=
  match r with
  | none => ok (none, fun _ => ())
  | some v => nomatch v

/-- The default boxed slice is empty, with no bound on its elements. -/
@[expose, rust_fun "alloc::boxed::{core::default::Default<Box<[@T]>>}::default"]
def alloc.boxed.DefaultBoxSlice.default (T : Type _) : Result (Slice T) :=
  ok (Slice.from [] (by simp))

@[expose, reducible, rust_trait_impl "core::default::Default<Box<[@T]>>"]
def alloc.boxed.DefaultBoxSlice (T : Type _) : core.default.Default (Slice T) where
  default := alloc.boxed.DefaultBoxSlice.default T

end Aeneas.Std
