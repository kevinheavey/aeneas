module
public import Aeneas.Std.IteratorAdapters
public section

namespace Aeneas.Std
open Result core.iter.traits.iterator

/-- Consume the iterator until the first `None`, carrying both the
accumulator and the mutable callback state between calls. -/
@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::fold"]
def core.iter.traits.iterator.Iterator.fold.default {I B F Item : Type _}
    (it : Iterator I Item) (f : core.ops.function.FnMut F (B × Item) B)
    (i : I) (init : B) (op : F) : Result B :=
  loop (fun (i, acc, op) => do
    let (item, i) ← it.next i
    match item with
    | none => ok (.done acc)
    | some x =>
      let (acc, op) ← f.call_mut op (acc, x)
      ok (.cont (i, acc, op))) (i, init, op)

abbrev core.iter.traits.iterator.Iterator.fold {I B F Item : Type _}
    (it : Iterator I Item) (f : core.ops.function.FnMut F (B × Item) B) :=
  Iterator.fold.default it f

@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::fold"]
def core.slice.iter.IteratorSliceIter.fold {T B F : Type _}
    (f : core.ops.function.FnMut F (B × T) B) (i : core.slice.iter.Iter T)
    (init : B) (op : F) : Result B :=
  Iterator.fold.default (IteratorSliceIter T) f i init op

namespace core.slice.iter.IteratorSliceIter

/-- Folding a slice starts at the iterator's current position. The state
of the function object may influence later results. -/
theorem fold_state {T B F S : Type _} (f : core.ops.function.FnMut F (B × T) B)
    (acc : S → B) (op : S → F) (step : S → T → S)
    (call : ∀ state x, f.call_mut (op state) (acc state,x) =
      ok (acc (step state x), op (step state x)))
    (s : Slice T) (i : Nat) (init : S) :
    fold f ⟨s,i⟩ (acc init) (op init) = ok (acc ((s.val.drop i).foldl step init)) := by
  generalize rest : s.val.drop i = xs
  induction xs generalizing i init with
  | nil =>
    have last : s.val.length ≤ i := by simpa using rest
    rw [fold, Iterator.fold.default, loop.eq_def]
    simp [next, Nat.not_lt.mpr last]
  | cons x xs ih =>
    have lt : i < s.val.length := by
      have h := congrArg List.length rest
      simp at h
      omega
    have move : next ⟨s,i⟩ = ok (some x,⟨s,i+1⟩) := by
      have atIndex : s.val[i]? = some x := by rw [← List.head?_drop, rest]; rfl
      simp [next, lt]
      change s.val[i] = x
      simpa [lt] using atIndex
    have tail : s.val.drop (i + 1) = xs := by rw [← List.drop_drop, rest]; rfl
    specialize ih (i+1) (step init x) tail
    unfold fold Iterator.fold.default at ih ⊢
    rw [loop.eq_def]
    simp [move, call, ih]

/-- A stateless callback computes the ordinary left fold of the suffix. -/
theorem fold_eq {T B F : Type _} (f : core.ops.function.FnMut F (B × T) B)
    (op : F) (step : B → T → B)
    (call : ∀ b x, f.call_mut op (b,x) = ok (step b x,op))
    (s : Slice T) (i : Nat) (init : B) :
    fold f ⟨s,i⟩ init op = ok ((s.val.drop i).foldl step init) :=
  fold_state f id (fun _ => op) step call s i init

end core.slice.iter.IteratorSliceIter
end Aeneas.Std
