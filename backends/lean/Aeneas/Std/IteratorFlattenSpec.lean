module
public import Aeneas.Std.IteratorFlatten
public import Aeneas.Std.Alloc.Vec.IntoIter
import all Aeneas.Std.Alloc.Vec.IntoIter
public section

namespace Aeneas.Std.core.iter.adapters.flatten.Flatten

open Result core.iter.traits.iterator core.iter.traits.collect alloc.vec
variable {T : Type} {n : Usize}

abbrev Options (T : Type) (n : Usize) :=
  Flatten (core.array.iter.IntoIter (Option T) n) (Option T) T (core.option.IntoIter T)

abbrev options (T : Type) (n : Usize) : Iterator (Options T n) T :=
  IteratorFlatten (IteratorIntoIterArray (Option T) n)
    (IntoIteratorOption T) (IteratorIntoIterOption T)

abbrev start (xs : List (Option T)) : Options T n :=
  ⟨some ⟨xs⟩, none⟩

abbrev resumed (xs : List (Option T)) : Options T n :=
  ⟨some ⟨xs⟩, some ⟨none⟩⟩

theorem finish : (options T n).next (start []) = ok (none, ⟨none, none⟩) := by
  simp only [next]
  rw [FlatMap.finish _ _ _ _ ⟨[]⟩ _ rfl]
  simp

theorem resume (xs : List (Option T)) :
    (options T n).next (resumed xs) = (options T n).next (start xs) := by
  simp only [next]
  rw [FlatMap.skipEmpty _ _ _ _ _ _ ⟨none⟩ rfl]

theorem skip (xs : List (Option T)) :
    (options T n).next (start (none :: xs)) = (options T n).next (start xs) := by
  rw [← resume xs]
  simp only [next]
  rw [FlatMap.mapNext _ _ _ _ ⟨xs⟩ _ () none none ⟨none⟩ rfl rfl rfl]

theorem take (x : T) (xs : List (Option T)) :
    (options T n).next (start (some x :: xs)) = ok (some x, resumed xs) := by
  simp only [next]
  rw [FlatMap.mapNext _ _ _ _ ⟨xs⟩ _ () (some x) (some x) ⟨some x⟩ rfl rfl rfl]
  rw [FlatMap.yieldItem _ _ _ _ _ _ ⟨none⟩ x rfl]
  simp

private theorem same (i j : Options T n) (acc : List T)
    (h : (options T n).next i = (options T n).next j) :
    FromIteratorVec.iterToList (options T n) i acc =
    FromIteratorVec.iterToList (options T n) j acc := by
  rw [FromIteratorVec.iterToList.eq_1, FromIteratorVec.iterToList.eq_1 _ j, h]

theorem contents (xs : List (Option T)) (acc : List T) :
    FromIteratorVec.iterToList (options T n) (start xs) acc =
      ok (acc.reverse ++ xs.filterMap id) := by
  induction xs generalizing acc with
  | nil => rw [FromIteratorVec.iterToList.eq_1, finish]; simp
  | cons x xs ih =>
    cases x with
    | none =>
      rw [same _ _ _ (skip xs), ih]
      simp
    | some x =>
      rw [FromIteratorVec.iterToList.eq_1, take]
      simp only [bind_ok, uncurry]
      rw [same _ _ _ (resume xs), ih]
      simp

/-- Collecting a flattened array retains every present value, in
order, including repetitions. No separate capacity hypothesis is needed. -/
theorem collect (a : Array (Option T) n) :
    ∃ v, Iterator.collect.default (options T n) (FromIteratorVec T) (start a.val) = ok v ∧
      v.val = a.val.filterMap id := by
  have small : (a.val.filterMap id).length ≤ Usize.max := by
    have bound := List.length_filterMap_le id a.val
    rw [Array.property] at bound
    rw [← UScalar.max_USize_eq, UScalar.max]
    have := n.hBounds
    omega
  refine ⟨Vec.from _ small, ?_, Vec.from_val _ _⟩
  simp only [Iterator.collect.default, FromIteratorVec.from_iter,
    IntoIterator.Blanket.into_iter, bind_ok]
  rw [contents]
  simp only [bind_ok, List.reverse_nil, List.nil_append, small, ↓reduceDIte]

end Aeneas.Std.core.iter.adapters.flatten.Flatten
