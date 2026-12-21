module
public import Aeneas.Std.IteratorFold
public import Aeneas.Std.IteratorTrace
public section

namespace Aeneas.Std.core.iter.traits.iterator
open Result

/-- The stateless callback in Rust's default `last` discards its old accumulator. -/
@[expose]
def Iterator.keepLast (T : Type _) : core.ops.function.FnMut Unit (Option T × T) (Option T) :=
  ⟨⟨fun _ p => ok (some p.2)⟩, fun _ p => ok (some p.2, ())⟩

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::last"]
def Iterator.last.default {I T : Type _} (it : Iterator I T) (i : I) : Result (Option T) :=
  Iterator.fold.default it (Iterator.keepLast T) i none ()

namespace Iterator.Yields
variable {I T : Type} {it : Iterator I T} {i : I} {xs : List T}

theorem first (h : it.Yields i xs) : ∃ j, it.next i = ok (xs.head?, j) := by
  cases h with
  | nil stop => exact ⟨_, stop⟩
  | cons step _ => exact ⟨_, step⟩

theorem last (h : it.Yields i xs) :
    Iterator.last.default it i = ok xs.getLast? := by
  have aux : ∀ r : Option T, Iterator.fold.default it (Iterator.keepLast T) i r () = ok (xs.getLast?.or r) := by
    induction h with
    | nil stop =>
      intro r
      rw [Iterator.fold.default, loop.eq_def]
      simp [stop]
    | @cons s t x ys step _ ih =>
      intro r
      specialize ih (some x)
      unfold Iterator.fold.default at ih ⊢
      rw [loop.eq_def]
      simp [Iterator.keepLast, step] at ih ⊢
      rw [ih]
      cases ys with
      | nil => rfl
      | cons y ys => simp [List.getLast?_eq_some_getLast (List.cons_ne_nil y ys)]
  simpa [Iterator.last.default] using aux none

end Iterator.Yields
end Aeneas.Std.core.iter.traits.iterator

namespace Aeneas.Std.core.slice.iter
open Result Aeneas.Std.core.iter.traits.iterator

@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::last"]
def IteratorSliceIter.last {T : Type _} (it : Iter T) : Result (Option T) :=
  Iterator.last.default (IteratorSliceIter T) it

theorem IteratorSliceIter.last.spec {T : Type} (it : Iter T) :
    IteratorSliceIter.last it = ok (it.slice.val.drop it.i).getLast? :=
  (Iterator.Yields.ofSlice it.slice it.i).last

end Aeneas.Std.core.slice.iter
