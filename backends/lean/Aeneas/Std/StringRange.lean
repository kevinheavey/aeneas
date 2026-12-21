module
public import Aeneas.Std.StringIter
public section

namespace Aeneas.Std
open Result

@[expose, rust_fun "core::str::{str}::get"]
def core.str.Str.get {I O : Type _} (inst : core.slice.index.SliceIndex I Str O)
    (s : Str) (i : I) : Result (Option O) :=
  inst.get i s

@[expose, rust_fun "core::str::traits::{core::ops::index::Index<str, @I, @O>}::index"]
def core.str.traits.Str.index {I O : Type _} (inst : core.slice.index.SliceIndex I Str O)
    (s : Str) (i : I) : Result O :=
  inst.index i s

/-- Prefixes and suffixes have one variable endpoint. At a non-boundary,
`get` returns `None` and indexing panics. For mutable ranges use the byte
slice writeback after checking that endpoint. -/
@[expose]
def Str.rangeIndex {I : Type} (endpoint : I → Usize) (part : Str × Str → Str)
    (bytes : core.slice.index.SliceIndex I (Slice U8) (Slice U8)) :
    core.slice.index.SliceIndex I Str Str where
  get r s :=
    if Str.boundary s (endpoint r).val then do
      let pair ← core.str.Str.split_at s (endpoint r)
      ok (some (part pair))
    else ok none
  index r s := do
    let pair ← core.str.Str.split_at s (endpoint r)
    ok (part pair)
  get_mut r s :=
    if Str.boundary s (endpoint r).val then bytes.get_mut r s
    else ok (none, fun _ => s)
  index_mut r s :=
    if Str.boundary s (endpoint r).val then bytes.index_mut r s
    else fail .panic
  get_unchecked := bytes.get_unchecked
  get_unchecked_mut := bytes.get_unchecked_mut

@[expose, reducible, rust_trait_impl
  "core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, str>"]
def core.str.traits.SliceIndexRangeToUsizeStr :
    core.slice.index.SliceIndex (core.ops.range.RangeTo Usize) Str Str :=
  Str.rangeIndex (fun r => r.end) Prod.fst (core.slice.index.SliceIndexRangeToUsizeSlice U8)

@[expose, reducible, rust_trait_impl
  "core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, str>"]
def core.str.traits.SliceIndexRangeFromUsizeStr :
    core.slice.index.SliceIndex (core.ops.range.RangeFrom Usize) Str Str :=
  Str.rangeIndex (fun r => r.start) Prod.snd (core.slice.index.SliceIndexRangeFromUsizeSlice U8)

-- Direct calls through a concrete SliceIndex implementation and calls
-- through its trait dictionary must have the same semantics.
@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, str>}::get"]
def core.str.traits.SliceIndexRangeToUsizeStr.get :=
  core.slice.index.SliceIndex.get core.str.traits.SliceIndexRangeToUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, str>}::get_mut"]
def core.str.traits.SliceIndexRangeToUsizeStr.get_mut :=
  core.slice.index.SliceIndex.get_mut core.str.traits.SliceIndexRangeToUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, str>}::index"]
def core.str.traits.SliceIndexRangeToUsizeStr.index :=
  core.slice.index.SliceIndex.index core.str.traits.SliceIndexRangeToUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, str>}::index_mut"]
def core.str.traits.SliceIndexRangeToUsizeStr.index_mut :=
  core.slice.index.SliceIndex.index_mut core.str.traits.SliceIndexRangeToUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, str>}::get_unchecked"]
def core.str.traits.SliceIndexRangeToUsizeStr.get_unchecked :=
  core.slice.index.SliceIndex.get_unchecked core.str.traits.SliceIndexRangeToUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, str>}::get_unchecked_mut"]
def core.str.traits.SliceIndexRangeToUsizeStr.get_unchecked_mut :=
  core.slice.index.SliceIndex.get_unchecked_mut core.str.traits.SliceIndexRangeToUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, str>}::get"]
def core.str.traits.SliceIndexRangeFromUsizeStr.get :=
  core.slice.index.SliceIndex.get core.str.traits.SliceIndexRangeFromUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, str>}::get_mut"]
def core.str.traits.SliceIndexRangeFromUsizeStr.get_mut :=
  core.slice.index.SliceIndex.get_mut core.str.traits.SliceIndexRangeFromUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, str>}::index"]
def core.str.traits.SliceIndexRangeFromUsizeStr.index :=
  core.slice.index.SliceIndex.index core.str.traits.SliceIndexRangeFromUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, str>}::index_mut"]
def core.str.traits.SliceIndexRangeFromUsizeStr.index_mut :=
  core.slice.index.SliceIndex.index_mut core.str.traits.SliceIndexRangeFromUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, str>}::get_unchecked"]
def core.str.traits.SliceIndexRangeFromUsizeStr.get_unchecked :=
  core.slice.index.SliceIndex.get_unchecked core.str.traits.SliceIndexRangeFromUsizeStr

@[expose, rust_fun
  "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, str>}::get_unchecked_mut"]
def core.str.traits.SliceIndexRangeFromUsizeStr.get_unchecked_mut :=
  core.slice.index.SliceIndex.get_unchecked_mut core.str.traits.SliceIndexRangeFromUsizeStr

theorem Str.rangeIndex.valid {I : Type} (endpoint : I → Usize) (part : Str × Str → Str)
    (bytes : core.slice.index.SliceIndex I (Slice U8) (Slice U8)) (s : Str) (r : I)
    (h : Str.boundary s (endpoint r).val) :
    ∃ p, core.str.Str.split_at s (endpoint r) = ok p ∧
      core.str.Str.get (Str.rangeIndex endpoint part bytes) s r = ok (some (part p)) ∧
      core.str.traits.Str.index (Str.rangeIndex endpoint part bytes) s r = ok (part p) := by
  simp [core.str.Str.get, core.str.traits.Str.index, Str.rangeIndex, core.str.Str.split_at, h]

theorem Str.rangeIndex.invalid {I : Type} (endpoint : I → Usize) (part : Str × Str → Str)
    (bytes : core.slice.index.SliceIndex I (Slice U8) (Slice U8)) (s : Str) (r : I)
    (h : ¬ Str.boundary s (endpoint r).val) :
    core.str.Str.get (Str.rangeIndex endpoint part bytes) s r = ok none ∧
    core.str.traits.Str.index (Str.rangeIndex endpoint part bytes) s r = fail .panic := by
  simp [core.str.Str.get, core.str.traits.Str.index, Str.rangeIndex, core.str.Str.split_at, h]

end Aeneas.Std
