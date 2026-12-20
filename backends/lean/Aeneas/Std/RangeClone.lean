module
public import Aeneas.Std.Scalar.CloneCopy
public import Aeneas.Std.Range
public section

namespace Aeneas.Std
open Result core.ops.range

/-- Rust derives Clone for a range by cloning its start, then its end.
In particular, an endpoint type need not be Copy. -/
@[expose, rust_fun
  "core::ops::range::{core::clone::Clone<core::ops::range::Range<@Idx>>}::clone"]
def core.ops.range.CloneRange.clone {I : Type _} (inst : core.clone.Clone I)
    (r : Range I) : Result (Range I) := do
  let start ← inst.clone r.start
  let stop ← inst.clone r.end
  ok ⟨start,stop⟩

@[expose, reducible, rust_trait_impl "core::clone::Clone<core::ops::range::Range<@Idx>>"]
def core.clone.CloneRange {I : Type _} (inst : core.clone.Clone I) :
    core.clone.Clone (Range I) where
  clone := core.ops.range.CloneRange.clone inst

@[simp]
theorem core.ops.range.CloneRange.clone_usize (r : Range Usize) :
    core.ops.range.CloneRange.clone core.clone.CloneUsize r = ok r := by
  cases r
  simp [core.ops.range.CloneRange.clone, liftFun1]

end Aeneas.Std
