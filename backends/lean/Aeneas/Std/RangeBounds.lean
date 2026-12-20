module
public import Aeneas.Data.Discriminant
public import Aeneas.Std.Range
public import Aeneas.Std.Core.Core
public section

namespace Aeneas.Std.core.ops.range

@[rust_type "core::ops::range::RangeToInclusive"]
structure RangeToInclusive (I : Type u) where
  «end» : I

@[discriminant isize, rust_type "core::ops::range::Bound"]
inductive Bound (T : Type u) where
  | Included : T → Bound T
  | Excluded : T → Bound T
  | Unbounded : Bound T

@[rust_trait "core::ops::range::RangeBounds"]
structure RangeBounds (R : Type u) (T : Type v) where
  start_bound : R → Result (Bound T)
  end_bound : R → Result (Bound T)

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFrom<@T>, @T>}::start_bound"]
def BoundsRangeFrom.start_bound {T : Type _} (r : RangeFrom T) : Result (Bound T) :=
  .ok (.Included r.start)

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFrom<@T>, @T>}::end_bound"]
def BoundsRangeFrom.end_bound {T : Type _} (_ : RangeFrom T) : Result (Bound T) :=
  .ok (.Unbounded)

@[expose, reducible, rust_trait_impl "core::ops::range::RangeBounds<core::ops::range::RangeFrom<@T>, @T>"]
def BoundsRangeFrom (T : Type _) : RangeBounds (RangeFrom T) T where
  start_bound := BoundsRangeFrom.start_bound
  end_bound := BoundsRangeFrom.end_bound

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeTo<@T>, @T>}::start_bound"]
def BoundsRangeTo.start_bound {T : Type _} (_ : RangeTo T) : Result (Bound T) :=
  .ok (.Unbounded)

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeTo<@T>, @T>}::end_bound"]
def BoundsRangeTo.end_bound {T : Type _} (r : RangeTo T) : Result (Bound T) :=
  .ok (.Excluded r.end)

@[expose, reducible, rust_trait_impl "core::ops::range::RangeBounds<core::ops::range::RangeTo<@T>, @T>"]
def BoundsRangeTo (T : Type _) : RangeBounds (RangeTo T) T where
  start_bound := BoundsRangeTo.start_bound
  end_bound := BoundsRangeTo.end_bound

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeToInclusive<@T>, @T>}::start_bound"]
def BoundsRangeToInclusive.start_bound {T : Type _} (_ : RangeToInclusive T) : Result (Bound T) :=
  .ok (.Unbounded)

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeToInclusive<@T>, @T>}::end_bound"]
def BoundsRangeToInclusive.end_bound {T : Type _} (r : RangeToInclusive T) : Result (Bound T) :=
  .ok (.Included r.end)

@[expose, reducible, rust_trait_impl "core::ops::range::RangeBounds<core::ops::range::RangeToInclusive<@T>, @T>"]
def BoundsRangeToInclusive (T : Type _) : RangeBounds (RangeToInclusive T) T where
  start_bound := BoundsRangeToInclusive.start_bound
  end_bound := BoundsRangeToInclusive.end_bound

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::Range<@T>, @T>}::start_bound"]
def BoundsRange.start_bound {T : Type _} (r : Range T) : Result (Bound T) :=
  .ok (.Included r.start)

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::Range<@T>, @T>}::end_bound"]
def BoundsRange.end_bound {T : Type _} (r : Range T) : Result (Bound T) :=
  .ok (.Excluded r.end)

@[expose, reducible, rust_trait_impl "core::ops::range::RangeBounds<core::ops::range::Range<@T>, @T>"]
def BoundsRange (T : Type _) : RangeBounds (Range T) T where
  start_bound := BoundsRange.start_bound
  end_bound := BoundsRange.end_bound

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeInclusive<@T>, @T>}::start_bound"]
def BoundsRangeInclusive.start_bound {T : Type _} (r : RangeInclusive T) : Result (Bound T) :=
  .ok (.Included r.start)

/-- An exhausted inclusive iterator denotes the empty interval
[start, start), including when the endpoint is the largest value. -/
@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeInclusive<@T>, @T>}::end_bound"]
def BoundsRangeInclusive.end_bound {T : Type _} (r : RangeInclusive T) : Result (Bound T) :=
  .ok (if r.exhausted then .Excluded r.start else .Included r.end)

@[expose, reducible, rust_trait_impl "core::ops::range::RangeBounds<core::ops::range::RangeInclusive<@T>, @T>"]
def BoundsRangeInclusive (T : Type _) : RangeBounds (RangeInclusive T) T where
  start_bound := BoundsRangeInclusive.start_bound
  end_bound := BoundsRangeInclusive.end_bound

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFull, @T>}::start_bound"]
def BoundsRangeFull.start_bound {T : Type _} (_ : RangeFull) : Result (Bound T) :=
  .ok (.Unbounded)

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFull, @T>}::end_bound"]
def BoundsRangeFull.end_bound {T : Type _} (_ : RangeFull) : Result (Bound T) :=
  .ok (.Unbounded)

@[expose, reducible, rust_trait_impl "core::ops::range::RangeBounds<core::ops::range::RangeFull, @T>"]
def BoundsRangeFull (T : Type _) : RangeBounds (RangeFull) T where
  start_bound := BoundsRangeFull.start_bound
  end_bound := BoundsRangeFull.end_bound

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<(core::ops::range::Bound<@T>, core::ops::range::Bound<@T>), @T>}::start_bound"]
def BoundsPair.start_bound {T : Type _} (r : Bound T × Bound T) : Result (Bound T) :=
  .ok (r.1)

@[expose, rust_fun
  "core::ops::range::{core::ops::range::RangeBounds<(core::ops::range::Bound<@T>, core::ops::range::Bound<@T>), @T>}::end_bound"]
def BoundsPair.end_bound {T : Type _} (r : Bound T × Bound T) : Result (Bound T) :=
  .ok (r.2)

@[expose, reducible, rust_trait_impl "core::ops::range::RangeBounds<(core::ops::range::Bound<@T>, core::ops::range::Bound<@T>), @T>"]
def BoundsPair (T : Type _) : RangeBounds (Bound T × Bound T) T where
  start_bound := BoundsPair.start_bound
  end_bound := BoundsPair.end_bound

end Aeneas.Std.core.ops.range
