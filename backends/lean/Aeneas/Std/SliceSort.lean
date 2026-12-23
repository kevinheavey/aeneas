module
public import Aeneas.Std.SliceDef
public import Aeneas.Std.Scalar.EqOrd
public import Aeneas.Std.SliceSortByKey
public section

namespace Aeneas.Std.core.slice.Slice
open Result
universe u

/-- `lt` always returns, and answers a strict weak order. -/
@[expose] def SortOrder {T : Type _} (ord : core.cmp.Ord T) (below : T → T → Bool) : Prop :=
  (∀ a b, ord.partialOrdInst.lt a b = ok (below a b)) ∧
  (∀ a b, below a b = true → below b a = false) ∧
  (∀ a b c, below b a = false → below c b = false → below c a = false)

theorem SortOrder.unique {T : Type _} {ord : core.cmp.Ord T} {p q : T → T → Bool}
    (hp : SortOrder ord p) (hq : SortOrder ord q) : p = q := by
  funext a b
  simpa using (hp.1 a b).symm.trans (hq.1 a b)

/-- Insertion sort, only to evaluate `sort_unstable`. The logic does not see
how this orders equal elements. -/
def sort_unstable.insert {T : Type u} (ord : core.cmp.Ord T) (x : T) : List T → Result (List T)
  | [] => ok [x]
  | y :: rest => Std.bind (ord.partialOrdInst.lt x y) fun less =>
      if less then ok (x :: y :: rest)
      else do
        let rest ← insert ord x rest
        ok (y :: rest)

@[inherit_doc sort_unstable.insert]
def sort_unstable.run {T : Type u} (ord : core.cmp.Ord T) (s : Slice T) : Result (Slice T) := do
  let out ← s.val.foldlM (fun out x => insert ord x out) []
  if h : out.length ≤ Usize.max then ok (.from out h) else fail .panic

open Classical in
/-- A sorted permutation. Distinct elements which the order calls equal come
in an unknown order: choosing a stable Lean sort here would let clients prove
an ordering of ties that Rust never promised. Nothing is known about the result
if the order fails, diverges or is not a strict weak order. -/
@[expose, implemented_by sort_unstable.run, rust_fun "core::slice::{[@T]}::sort_unstable"]
def sort_unstable {T : Type u} (ord : core.cmp.Ord T) (s : Slice T) : Result (Slice T) :=
  if h : ∃ below, SortOrder ord below then
    ok (.from ((ties s.val).val.mergeSort fun a b => !h.choose b a) (by
      rw [List.length_mergeSort, (ties s.val).property.length_eq]; exact s.property))
  else unlawful s

theorem sort_unstable.spec {T : Type _} (ord : core.cmp.Ord T) (s : Slice T) (below : T → T → Bool)
    (lawful : SortOrder ord below) :
    sort_unstable ord s ⦃ out =>
      out.val.Perm s.val ∧ out.val.Pairwise (fun a b => below b a = false) ⦄ := by
  have h : ∃ below, SortOrder ord below := ⟨below,lawful⟩
  have is : h.choose = below := h.choose_spec.unique lawful
  simp only [sort_unstable, h, dite_true, is, WP.spec_ok, Slice.from_val]
  refine ⟨(List.mergeSort_perm _ _).trans (ties s.val).property, ?_⟩
  have sorted := List.pairwise_mergeSort (le := fun a b => !below b a)
    (fun a b c ab bc => by simp at *; exact lawful.2.2 a b c ab bc)
    (fun a b => by cases e : below a b <;> simp [lawful.2.1, e]) (ties s.val).val
  simpa using sorted

/-- The contract in terms of `le`. It holds for each `SortOrder` whose `le` agrees. -/
def SortUnstableSpec {T : Type _} (ord : core.cmp.Ord T) : Prop :=
  ∀ s : Slice T, sort_unstable ord s ⦃ out =>
    out.val.Perm s.val ∧ out.val.Pairwise (fun a b => ord.partialOrdInst.le a b = .ok true) ⦄

theorem SortOrder.spec {T : Type _} {ord : core.cmp.Ord T} {below : T → T → Bool} (lawful : SortOrder ord below)
    (le : ∀ a b, below b a = false → ord.partialOrdInst.le a b = ok true) : SortUnstableSpec ord := by
  intro s
  refine WP.spec_mono (sort_unstable.spec ord s below lawful) ?_
  exact fun out h => ⟨h.1, h.2.imp fun {a b} => le a b⟩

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
