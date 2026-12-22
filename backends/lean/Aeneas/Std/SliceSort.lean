module
public import Aeneas.Std.SliceDef
public import Aeneas.Std.Scalar.EqOrd
public section

namespace Aeneas.Std.core.slice.Slice

/-- Rust's sorting algorithm is external. In particular, choosing a stable Lean
sort here would let clients prove an ordering of ties that Rust never promised. -/
@[rust_fun "core::slice::{[@T]}::sort_unstable"]
opaque sort_unstable {T : Type _} (ord : core.cmp.Ord T) (s : Slice T) : Result (Slice T)

/-- An explicit hypothesis for a particular ordering. It requires successful
termination, so callers must restrict it to lawful, non-panicking comparisons. -/
def SortUnstableSpec {T : Type _} (ord : core.cmp.Ord T) : Prop :=
  ∀ s : Slice T, sort_unstable ord s ⦃ out =>
    out.val.Perm s.val ∧ out.val.Pairwise (fun a b => ord.partialOrdInst.le a b = .ok true) ⦄

theorem sort_unstable.u64_spec (h : SortUnstableSpec core.cmp.OrdU64) (s : Slice U64) :
    sort_unstable core.cmp.OrdU64 s ⦃ out =>
      out.val.Perm s.val ∧ out.val.Pairwise (fun a b => a.val ≤ b.val) ⦄ := by
  simpa [core.cmp.OrdU64, core.cmp.PartialOrdU64, core.cmp.impls.PartialOrdU64.le, liftFun2, lift]
    using h s

/-- A concrete library model for Rust's built-in u64 order. Equal keys
are identical values, so any sorted permutation has the same result.
This models the library contract, not the implementation of ipnsort. -/
@[expose] def sort_unstable_u64 (_ : core.cmp.Ord U64) (s : Slice U64) : Result (Slice U64) :=
  .ok (Slice.from (s.val.mergeSort fun a b => decide (a.val ≤ b.val)) (by simp))

@[step]
theorem sort_unstable_u64.spec (s : Slice U64) :
    sort_unstable_u64 core.cmp.OrdU64 s ⦃ out =>
      out.val.Perm s.val ∧ out.val.Pairwise (fun a b => a.val ≤ b.val) ⦄ := by
  simp only [sort_unstable_u64, WP.spec_ok, Slice.from_val]
  refine ⟨List.mergeSort_perm _ _, ?_⟩
  simpa using List.pairwise_mergeSort (le := fun a b : U64 => decide (a.val ≤ b.val))
    (by simp; exact fun _ _ _ => Nat.le_trans) (by simp; exact fun _ _ => Nat.le_total _ _) s.val

/-- Any implementation returning a sorted permutation must agree exactly,
including the multiplicities of repeated values. -/
theorem sort_unstable_u64.unique (s t : Slice U64) (perm : t.val.Perm s.val)
    (sorted : t.val.Pairwise (fun a b => a.val ≤ b.val)) :
    sort_unstable_u64 core.cmp.OrdU64 s = .ok t := by
  have h := sort_unstable_u64.spec s
  simp only [sort_unstable_u64, WP.spec_ok] at h ⊢
  congr 1
  apply (Slice.eq_iff _ _).mpr
  exact List.Perm.eq_of_pairwise
    (fun _ _ _ _ ab ba => UScalar.eq_of_val_eq (Nat.le_antisymm ab ba))
    h.2 sorted (h.1.trans perm.symm)

/-- As for u64, the model for the built-in order of every other unsigned type. -/
@[expose] def sort_unstable_unsigned {ty : UScalarTy} (_ : core.cmp.Ord (UScalar ty))
    (s : Slice (UScalar ty)) : Result (Slice (UScalar ty)) :=
  .ok (Slice.from (s.val.mergeSort fun a b => decide (a.val ≤ b.val)) (by simp))

@[step]
theorem sort_unstable_unsigned.spec {ty : UScalarTy} (ord : core.cmp.Ord (UScalar ty))
    (s : Slice (UScalar ty)) :
    sort_unstable_unsigned ord s ⦃ out =>
      out.val.Perm s.val ∧ out.val.Pairwise (fun a b => a.val ≤ b.val) ⦄ := by
  simp only [sort_unstable_unsigned, WP.spec_ok, Slice.from_val]
  refine ⟨List.mergeSort_perm _ _, ?_⟩
  simpa using List.pairwise_mergeSort (le := fun a b : UScalar ty => decide (a.val ≤ b.val))
    (by simp; exact fun _ _ _ => Nat.le_trans) (by simp; exact fun _ _ => Nat.le_total _ _) s.val

theorem sort_unstable_unsigned.unique {ty : UScalarTy} (ord : core.cmp.Ord (UScalar ty))
    (s t : Slice (UScalar ty)) (perm : t.val.Perm s.val)
    (sorted : t.val.Pairwise (fun a b => a.val ≤ b.val)) :
    sort_unstable_unsigned ord s = .ok t := by
  have h := sort_unstable_unsigned.spec ord s
  simp only [sort_unstable_unsigned, WP.spec_ok] at h ⊢
  congr 1
  apply (Slice.eq_iff _ _).mpr
  exact List.Perm.eq_of_pairwise
    (fun _ _ _ _ ab ba => UScalar.eq_of_val_eq (Nat.le_antisymm ab ba))
    h.2 sorted (h.1.trans perm.symm)

end Aeneas.Std.core.slice.Slice
