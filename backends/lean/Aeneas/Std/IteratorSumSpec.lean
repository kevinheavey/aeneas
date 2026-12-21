module
public import Aeneas.Std.IteratorSum
public section

namespace Aeneas.Std.core.iter.traits.iterator.Iterator.Yields
open Result core.iter.traits.accum

variable {I : Type} {ty : UScalarTy} {it : Iterator I (UScalar ty)}
    {i : I} {xs : List (UScalar ty)}

/-- A wrapping sum returns the low bits of the mathematical sum even if
several additions overflow. -/
theorem wrappingSum (h : it.Yields i xs) (acc : UScalar ty) :
    ∃ r, integerSum acc (fun a b => ok (a.wrapping_add b)) it i = ok r ∧
      r.val = (acc.val + (xs.map UScalar.val).sum) % UScalar.size ty := by
  unfold integerSum
  induction h generalizing acc with
  | nil stop =>
    refine ⟨acc,?_,?_⟩
    · rw [loop.eq_def]
      simp [sumStep,stop]
    · have small : acc.val < UScalar.size ty := by
        rw [UScalar.size_def]
        exact acc.bv.isLt
      simp [Nat.mod_eq_of_lt small]
  | @cons _ _ x xs step _ ih =>
    obtain ⟨r,run,value⟩ := ih (acc.wrapping_add x)
    refine ⟨r,?_,?_⟩
    · rw [loop.eq_def]
      simp [sumStep,step,run]
    · simpa [Nat.add_assoc,Nat.mod_add_mod] using value

/-- Nonnegative inputs make the bound on the final sum sufficient for
every intermediate check. -/
theorem checkedSum (h : it.Yields i xs) (acc : UScalar ty)
    (fits : acc.val + (xs.map UScalar.val).sum ≤ UScalar.max ty) :
    ∃ r, integerSum acc (fun a b => a + b) it i = ok r ∧
      r.val = acc.val + (xs.map UScalar.val).sum := by
  unfold integerSum
  induction h generalizing acc with
  | nil stop =>
    refine ⟨acc,?_,by simp⟩
    rw [loop.eq_def]
    simp [sumStep,stop]
  | @cons _ _ x xs step _ ih =>
    simp only [List.map_cons,List.sum_cons] at fits ⊢
    have small : acc.val + x.val ≤ UScalar.max ty := by omega
    have spec := UScalar.add_spec (x := acc) (y := x) small
    cases add : acc + x <;> rw [add] at spec <;> simp at spec
    rename_i n
    obtain ⟨r,run,value⟩ := ih n (by omega)
    refine ⟨r,?_,by omega⟩
    rw [loop.eq_def]
    simp [sumStep,step,add,run]

/-- Both inherited overflow settings agree when the mathematical
population fits in a platform-sized unsigned integer. -/
theorem sumUsize {it : Iterator I Usize} {xs : List Usize} (h : it.Yields i xs)
    (fits : (xs.map UScalar.val).sum ≤ Usize.max) :
    ∃ r, it.sum checked.SumUsize i = ok r ∧ it.sum wrapping.SumUsize i = ok r ∧
      r.val = (xs.map UScalar.val).sum := by
  obtain ⟨r,run,value⟩ := h.checkedSum 0#usize (by simpa [UScalar.max_USize_eq] using fits)
  obtain ⟨w,wrapped,low⟩ := h.wrappingSum 0#usize
  have small : (xs.map UScalar.val).sum < Usize.size := by
    rw [Usize.size]
    have lower : 0 < 2 ^ Usize.numBits := Nat.pow_pos (by decide)
    rw [Usize.max] at fits
    omega
  simp [Nat.mod_eq_of_lt small] at low value
  have same : w = r := UScalar.eq_of_val_eq (low.trans value.symm)
  subst w
  exact ⟨r,run,wrapped,value⟩

end Aeneas.Std.core.iter.traits.iterator.Iterator.Yields
