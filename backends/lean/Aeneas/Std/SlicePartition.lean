module
public import Aeneas.Std.Slice
public section

namespace Aeneas.Std.core.slice.Slice

open Result

variable {T P : Type _}

-- Rust's binary_search_by checks base + size / 2 while size > 1, then
-- checks base one last time. An odd-sized left half includes the midpoint.
-- The same element can be visited twice. Keep the order of calls even for
-- a stateful predicate that changes its mind, or one that can fail.
@[expose] def partition_point.search
    (pred : core.ops.function.FnMut P T Bool) (s : Slice T) (p : P)
    (base size : Nat) (bound : base + size ≤ s.val.length) : Result Usize :=
  if more : 1 < size then do
    let mid := base + size / 2
    let (left, p') ← pred.call_mut p (getElem s.val mid (by unfold mid; omega))
    partition_point.search pred s p' (if left then mid else base) (size - size/2)
      (by unfold mid; split <;> omega)
  else if last : 0 < size then do
    let (left, _) ← pred.call_mut p (getElem s.val base (by omega))
    ok (Usize.ofNatCore (if left then base + 1 else base)
      (by have := s.property; split <;> scalar_tac))
  else ok (Usize.ofNatCore base (by have := s.property; scalar_tac))
termination_by size
decreasing_by omega

/-- Model of [slice::partition_point](https://doc.rust-lang.org/std/primitive.slice.html#method.partition_point).
The pivot policy follows the pinned Rust core implementation. -/
@[expose, rust_fun "core::slice::{[@T]}::partition_point"]
def partition_point (pred : core.ops.function.FnMut P T Bool)
    (s : Slice T) (p : P) : Result Usize :=
  partition_point.search pred s p 0 s.val.length (by simp)

theorem partition_point.search_eq
    (pred : core.ops.function.FnMut P T Bool) (s : Slice T) (p : P)
    (cut : Nat) (within : cut ≤ s.val.length)
    (partitioned : ∀ i (hi : i < s.val.length),
      pred.call_mut p s.val[i] = ok (decide (i < cut), p))
    (base size : Nat) (bound : base + size ≤ s.val.length)
    (lo : base ≤ cut) (hi : cut ≤ base + size) :
    search pred s p base size bound =
      ok (Usize.ofNatCore cut (by have := s.property; scalar_tac)) := by
  induction size using Nat.strong_induction_on generalizing base with
  | ind size ih =>
    rw [search]
    split
    · simp only [partitioned, bind_tc_ok]
      apply ih (size - size/2) (by omega) <;> split <;> simp_all only [decide_eq_true_eq] <;> omega
    · split
      · simp only [partitioned, bind_tc_ok]
        by_cases lt : base < cut
        · have e : cut = base + 1 := by omega
          subst cut
          simp
        · have e : cut = base := by omega
          subst cut
          simp
      · have : base = cut := by omega
        subst base
        rfl

/-- A deterministic test that holds on exactly the first cut elements
returns that boundary, including both endpoints. -/
@[step]
theorem partition_point.spec
    (pred : core.ops.function.FnMut P T Bool) (s : Slice T) (p : P)
    (cut : Nat) (within : cut ≤ s.val.length)
    (partitioned : ∀ i (hi : i < s.val.length),
      pred.call_mut p s.val[i] = ok (decide (i < cut), p)) :
    partition_point pred s p ⦃ i => i.val = cut ⦄ := by
  unfold partition_point
  rw [search_eq pred s p cut within partitioned _ _ _ (by omega) (by omega)]
  simp [WP.spec_ok]

end Aeneas.Std.core.slice.Slice
