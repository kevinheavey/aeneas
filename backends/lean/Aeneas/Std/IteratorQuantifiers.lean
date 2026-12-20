module
public import Aeneas.Std.IteratorAdapters
public section

namespace Aeneas.Std
open Result core.iter.traits.iterator

/-- Negate only the Boolean result. The predicate may update its state,
fail or diverge. -/
@[expose]
def core.ops.function.FnMut.negate {P T : Type _} (pred : core.ops.function.FnMut P T Bool) :
    core.ops.function.FnMut P T Bool where
  FnOnceInst := ⟨fun p x => do let answer ← pred.FnOnceInst.call_once p x; ok (!answer)⟩
  call_mut := fun p x => do
    let (answer, p) ← pred.call_mut p x
    ok (!answer, p)

/-- Stop at the first counterexample. In particular, all elements of
an empty iterator satisfy the predicate and it is never called. -/
@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::all"]
def core.iter.traits.iterator.Iterator.all.default {I P Item : Type _}
    (it : Iterator I Item) (pred : core.ops.function.FnMut P Item Bool) (i : I) (p : P) :
    Result (Bool × I) := do
  let (bad, rest) ← Iterator.find.default it pred.negate i p
  ok (bad.isNone, rest)

/-- A call on a generic `I : Iterator` is extracted as `it.all`. The
iterator dictionary carries `next`, from which the default is derived. -/
abbrev core.iter.traits.iterator.Iterator.all {I P Item : Type _}
    (it : Iterator I Item) (pred : core.ops.function.FnMut P Item Bool) :=
  Iterator.all.default it pred

@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::all"]
def core.slice.iter.IteratorSliceIter.all {T P : Type _}
    (pred : core.ops.function.FnMut P T Bool) (i : core.slice.iter.Iter T) (p : P) :
    Result (Bool × core.slice.iter.Iter T) :=
  Iterator.all.default (IteratorSliceIter T) pred i p

namespace core.slice.iter.IteratorSliceIter

/-- The first match has also been consumed when the search returns. -/
def visits {T : Type _} (hit : T → Bool) : List T → Nat
  | [] => 0
  | x :: xs => if hit x then 1 else visits hit xs + 1

theorem find_eq {T P : Type _} (pred : core.ops.function.FnMut P T Bool) (p : P)
    (key : T → Bool) (call : ∀ x, pred.call_mut p x = ok (key x,p))
    (s : Slice T) (i : Nat) (xs : List T) (rest : s.val.drop i = xs) :
    Iterator.find.default (IteratorSliceIter T) pred ⟨s,i⟩ p =
      ok (xs.find? key, ⟨s, i + visits key xs⟩) := by
  induction xs generalizing i with
  | nil =>
    have last : s.val.length ≤ i := by simpa using rest
    rw [Iterator.find.default, loop.eq_def]
    simp [next, Nat.not_lt.mpr last, visits]
  | cons x xs ih =>
    have lt : i < s.val.length := by
      have h := congrArg List.length rest
      simp at h
      omega
    have step : next ⟨s,i⟩ = ok (some x,⟨s,i+1⟩) := by
      have atIndex : s.val[i]? = some x := by rw [← List.head?_drop, rest]; rfl
      simp [next, lt]
      change s.val[i] = x
      simpa [lt] using atIndex
    have tail : s.val.drop (i + 1) = xs := by rw [← List.drop_drop, rest]; rfl
    specialize ih (i+1) tail
    unfold Iterator.find.default at ih ⊢
    rw [loop.eq_def]
    cases h : key x <;> simp [step, call, h, visits, ih, Nat.add_assoc, Nat.add_comm 1]

theorem any_eq {T P : Type _} (pred : core.ops.function.FnMut P T Bool) (p : P)
    (key : T → Bool) (call : ∀ x, pred.call_mut p x = ok (key x,p))
    (s : Slice T) (i : Nat) :
    any pred ⟨s,i⟩ p =
      ok ((s.val.drop i).any key, ⟨s,i + visits key (s.val.drop i)⟩) := by
  simp [any, Iterator.any.default, find_eq pred p key call s i _ rfl]
  exact List.isSome_find?

theorem all_eq {T P : Type _} (pred : core.ops.function.FnMut P T Bool) (p : P)
    (key : T → Bool) (call : ∀ x, pred.call_mut p x = ok (key x,p))
    (s : Slice T) (i : Nat) :
    all pred ⟨s,i⟩ p =
      ok ((s.val.drop i).all key, ⟨s,i + visits (fun x => !key x) (s.val.drop i)⟩) := by
  have flipped : ∀ x, pred.negate.call_mut p x = ok (!key x,p) := by
    intro x
    simp [core.ops.function.FnMut.negate, call]
  simp [all, Iterator.all.default, find_eq pred.negate p (fun x => !key x) flipped s i _ rfl]
  apply Bool.eq_iff_iff.mpr
  simp

end core.slice.iter.IteratorSliceIter
end Aeneas.Std
