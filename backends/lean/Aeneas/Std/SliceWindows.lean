module
public import Aeneas.Std.SliceIter
public meta import Aeneas.Std.Core.Iter
public section

namespace Aeneas.Std
open Result

@[rust_type "core::slice::iter::Windows"]
structure core.slice.iter.Windows (T : Type _) where
  rest : Slice T
  width : Usize
  positive : 0 < width.val

/-- A zero width panics. -/
@[expose, rust_fun "core::slice::{[@T]}::windows"]
def core.slice.Slice.windows {T : Type _} (s : Slice T) (width : Usize) :
    Result (core.slice.iter.Windows T) :=
  if h : 0 < width.val then ok ⟨s,width,h⟩ else fail .panic

/-- Every window is full: a shorter remainder ends the iteration. -/
@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Windows<'a, @T>, &'a [@T]>}::next"]
def core.slice.iter.IteratorWindows.next {T : Type _} (it : core.slice.iter.Windows T) :
    Result (Option (Slice T) × core.slice.iter.Windows T) :=
  if it.width.val ≤ it.rest.val.length then
    ok (some (.from (it.rest.val.take it.width.val) (by
        rw [List.length_take]; exact (Nat.min_le_right _ _).trans it.rest.property)),
      {it with rest := .from (it.rest.val.drop 1) (by
        rw [List.length_drop]; exact (Nat.sub_le _ _).trans it.rest.property)})
  else ok (none,it)

/-- One window starts at each place that has a full one. -/
@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Windows<'a, @T>, &'a [@T]>}::size_hint"]
def core.slice.iter.IteratorWindows.size_hint {T : Type _} (it : core.slice.iter.Windows T) :
    Result (Usize × Option Usize) :=
  let n := Usize.ofNatCore (it.rest.val.length + 1 - it.width.val) (by
    have := it.positive
    have := it.rest.property
    scalar_tac)
  ok (n, some n)


@[reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::slice::iter::Windows<'a, @T>, &'a [@T]>"]
impl_def core.iter.traits.iterator.IteratorWindows (T : Type _) :
    core.iter.traits.iterator.Iterator (core.slice.iter.Windows T) (Slice T) := {
  next := core.slice.iter.IteratorWindows.next
  step_by := core.iter.traits.iterator.Iterator.step_by.trait_default
    (core.iter.traits.iterator.IteratorWindows T)
  enumerate := core.iter.traits.iterator.Iterator.enumerate.trait_default
    (core.iter.traits.iterator.IteratorWindows T)
  take := core.iter.traits.iterator.Iterator.take.trait_default
    (core.iter.traits.iterator.IteratorWindows T)
  size_hint := core.slice.iter.IteratorWindows.size_hint
}

end Aeneas.Std
