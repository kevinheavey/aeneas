module
public import Aeneas.Std.SliceIter
public section

namespace Aeneas.Std
open Result

/-- The default method counts down from the exact length before testing
each element, including the one that stops the search. -/
@[expose]
def core.iter.traits.iterator.Iterator.rpositionStep {I P Item : Type _}
    (back : core.iter.traits.double_ended.DoubleEndedIterator I Item)
    (pred : core.ops.function.FnMut P Item Bool) (state : I × P × Usize) :
    Result (ControlFlow (I × P × Usize) (Option Usize × I)) := do
  let (iter, f, n) := state
  let (x, iter') ← back.next_back iter
  match x with
  | none => ok (.done (none, iter'))
  | some a =>
    let i ← n - 1#usize
    let (hit, f') ← pred.call_mut f a
    if hit then ok (.done (some i, iter'))
    else ok (.cont (iter', f', i))

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::rposition"]
def core.iter.traits.iterator.Iterator.rposition.default {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (pred : core.ops.function.FnMut P Item Bool)
    (_ : core.iter.traits.exact_size.ExactSizeIterator I Item)
    (back : core.iter.traits.double_ended.DoubleEndedIterator I Item) (i : I) (p : P) :
    Result (Option Usize × I) := do
  let (lo, hi) ← it.size_hint i
  if hi = some lo then
    loop (core.iter.traits.iterator.Iterator.rpositionStep back pred) (i, p, lo)
  else fail .undef

end Aeneas.Std

namespace Aeneas.Std.core.slice.iter
open Result

universe u v
variable {T : Type u} {P : Type v}

/-- On the reversed remainder, the length of the tail is the forward
index of the current element. Pass the predicate state from right to left. -/
@[expose]
def reversePosition (pred : core.ops.function.FnMut P T Bool) (p : P)
    (xs : List T) (bound : xs.length ≤ Usize.max) : Result (Option Usize) :=
  match xs with
  | [] => ok none
  | x :: xs => do
    let (hit, p') ← pred.call_mut p x
    if hit then ok (some (Usize.ofNatCore xs.length (by simp at bound; scalar_tac)))
    else reversePosition pred p' xs (by simp at bound; omega)

/-- The slice specialization of `Iterator::rposition` consumes the match
and every element to its right. Positions are relative to the current
front of the iterator, even after a prior call to `next`. -/
@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::rposition"]
def IteratorSliceIter.rposition (pred : core.ops.function.FnMut P T Bool)
    (_ : core.iter.traits.exact_size.ExactSizeIterator (Iter T) T)
    (_ : core.iter.traits.double_ended.DoubleEndedIterator (Iter T) T)
    (it : Iter T) (p : P) : Result (Option Usize × Iter T) := do
  let r ← reversePosition pred p (it.slice.val.drop it.i).reverse
    (by simp; have := it.slice.property; omega)
  let n := it.i + (r.map (·.val)).getD 0
  let s := Slice.from (it.slice.val.take n) (by simp)
  ok (r, { it with slice := s })

/-- Characterize both the returned position and the elements still available. -/
def LastMatch (key : T → Bool) (words : List T) : Option Usize → Prop
  | none => ∀ x ∈ words, key x = false
  | some n => ∃ before x after, words = before ++ x :: after ∧
      n.val = before.length ∧ key x = true ∧ ∀ y ∈ after, key y = false

private theorem last_reverse (pred : core.ops.function.FnMut P T Bool) (p : P)
    (key : T → Bool) (xs : List T) (bound : xs.length ≤ Usize.max)
    (pure : ∀ x ∈ xs, pred.call_mut p x = ok (key x, p)) :
    ∃ r, reversePosition pred p xs bound = ok r ∧ LastMatch key xs.reverse r := by
  induction xs with
  | nil => exact ⟨none, rfl, by simp [LastMatch]⟩
  | cons x xs ih =>
    simp only [List.length_cons] at bound
    have step := pure x (by simp)
    cases hit : key x with
    | true =>
      refine ⟨some (Usize.ofNatCore xs.length (by scalar_tac)), ?_, xs.reverse, x, [], ?_⟩
      · simp [reversePosition, step, hit]
      · simp [hit]
    | false =>
      obtain ⟨r, eq, last⟩ := ih (by omega) (fun y h => pure y (List.mem_cons_of_mem _ h))
      refine ⟨r, by simp [reversePosition, step, hit, eq], ?_⟩
      cases r with
      | none =>
        simp only [LastMatch, List.reverse_cons, List.forall_mem_append]
        exact ⟨last, by simp [hit]⟩
      | some n =>
        obtain ⟨l, z, rest, shape, pos, found, miss⟩ := last
        refine ⟨l, z, rest ++ [x], by simp [shape], pos, found, ?_⟩
        rw [List.forall_mem_append]
        exact ⟨miss, by simp [hit]⟩

theorem IteratorSliceIter.rposition.spec (pred : core.ops.function.FnMut P T Bool) (p : P)
    (e : core.iter.traits.exact_size.ExactSizeIterator (Iter T) T)
    (d : core.iter.traits.double_ended.DoubleEndedIterator (Iter T) T)
    (key : T → Bool) (it : Iter T)
    (pure : ∀ x ∈ it.slice.val.drop it.i, pred.call_mut p x = ok (key x, p)) :
    ∃ r next, IteratorSliceIter.rposition pred e d it p = ok (r, next) ∧
      LastMatch key (it.slice.val.drop it.i) r ∧ next.i = it.i ∧
      next.slice.val = it.slice.val.take (it.i + (r.map (·.val)).getD 0) := by
  obtain ⟨r, eq, last⟩ := last_reverse pred p key (it.slice.val.drop it.i).reverse
    (by simp; have := it.slice.property; omega) (by simpa using pure)
  rw [List.reverse_reverse] at last
  simp [IteratorSliceIter.rposition, eq, last]

end Aeneas.Std.core.slice.iter
