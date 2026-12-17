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

end Aeneas.Std.core.slice.Slice
