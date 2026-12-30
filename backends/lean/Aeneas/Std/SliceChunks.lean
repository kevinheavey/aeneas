module
public import Aeneas.Std.SliceIter
public meta import Aeneas.Std.Core.Iter
public section

namespace Aeneas.Std

open Result

@[rust_type "core::slice::iter::Chunks"]
structure core.slice.iter.Chunks (T : Type _) where
  rest : Slice T
  width : Usize
  positive : 0 < width.val

@[expose, rust_fun "core::slice::{[@T]}::chunks"]
def core.slice.Slice.chunks {T : Type _} (s : Slice T) (width : Usize) :
    Result (core.slice.iter.Chunks T) :=
  if h : 0 < width.val then ok ⟨s,width,h⟩ else fail .panic

@[step]
theorem core.slice.Slice.chunks.spec {T : Type _} (s : Slice T) (n : Usize) (h : 0 < n.val) :
    core.slice.Slice.chunks s n ⦃ it => it.rest = s ∧ it.width = n ⦄ := by
  simp [core.slice.Slice.chunks,h]

/-- Yield a final short slice, and remain exhausted thereafter. -/
@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Chunks<'a, @T>, &'a [@T]>}::next"]
def core.slice.iter.IteratorChunks.next {T : Type _} (it : core.slice.iter.Chunks T) :
    Result (Option (Slice T) × core.slice.iter.Chunks T) :=
  if it.rest.val.isEmpty then ok (none,it) else
  let hd := Slice.from (it.rest.val.take it.width.val) (by
    rw [List.length_take]
    exact le_trans (Nat.min_le_right _ _) it.rest.property)
  let tl := Slice.from (it.rest.val.drop it.width.val) (by
    rw [List.length_drop]
    exact le_trans (Nat.sub_le _ _) it.rest.property)
  ok (some hd, {it with rest := tl})

/-- The last chunk may be short. -/
@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Chunks<'a, @T>, &'a [@T]>}::size_hint"]
def core.slice.iter.IteratorChunks.size_hint {T : Type _} (it : core.slice.iter.Chunks T) :
    Result (Usize × Option Usize) :=
  let n := Usize.ofNatCore ((it.rest.val.length + it.width.val - 1) / it.width.val) (by
    have := it.positive
    have := it.rest.property
    have : (it.rest.val.length + it.width.val - 1) / it.width.val < it.rest.val.length + 1 := by
      rw [Nat.div_lt_iff_lt_mul it.positive, Nat.add_mul, Nat.one_mul]
      have := Nat.le_mul_of_pos_right it.rest.val.length it.positive
      omega
    scalar_tac)
  ok (n, some n)


@[reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::slice::iter::Chunks<'a, @T>, &'a [@T]>"]
impl_def core.iter.traits.iterator.IteratorChunks (T : Type _) :
    core.iter.traits.iterator.Iterator (core.slice.iter.Chunks T) (Slice T) := {
  next := core.slice.iter.IteratorChunks.next
  step_by := core.iter.traits.iterator.Iterator.step_by.trait_default
    (core.iter.traits.iterator.IteratorChunks T)
  enumerate := core.iter.traits.iterator.Iterator.enumerate.trait_default
    (core.iter.traits.iterator.IteratorChunks T)
  take := core.iter.traits.iterator.Iterator.take.trait_default
    (core.iter.traits.iterator.IteratorChunks T)
  size_hint := core.slice.iter.IteratorChunks.size_hint
}

namespace core.slice.iter.IteratorChunks

@[step]
theorem next.spec {T : Type _} (it : Chunks T) (h : it.rest.val ≠ []) :
    next it ⦃ r => ∃ s, r.1 = some s ∧
      s.val = it.rest.val.take it.width.val ∧ r.2.rest.val = it.rest.val.drop it.width.val ∧
      r.2.width = it.width ∧ s.val ++ r.2.rest.val = it.rest.val ∧
      r.2.rest.val.length < it.rest.val.length ⦄ := by
  have := it.positive
  have := List.length_pos_of_ne_nil h
  simp [next,h]
  omega

@[step]
theorem next.exhausted {T : Type _} (it : Chunks T) (h : it.rest.val = []) :
    next it ⦃ r => r = (none,it) ⦄ := by
  simp [next,h]

end core.slice.iter.IteratorChunks
end Aeneas.Std
