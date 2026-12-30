module
public import Aeneas.Std.IteratorAdapters
public section

namespace Aeneas.Std
open Result

/-- Copying does not change a value, so only the inner iterator remains.
Rust spells the item type of the iterator as `&T`, which has the model `T`. -/
@[rust_type "core::iter::adapters::copied::Copied"]
structure core.iter.adapters.copied.Copied (I : Type _) where
  it : I

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::copied"]
def core.iter.traits.iterator.Iterator.copied.default {I T Item : Type _}
    (_ : core.iter.traits.iterator.Iterator I T) (_ : core.marker.Copy T)
    (_ : core.iter.traits.iterator.Iterator I Item) (i : I) :
    Result (core.iter.adapters.copied.Copied I) := ok ⟨i⟩

@[expose, rust_fun
  "core::iter::adapters::copied::{core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, @T>}::next"]
def core.iter.adapters.copied.IteratorCopied.next {I T : Type _}
    (inner : core.iter.traits.iterator.Iterator I T) (_ : core.marker.Copy T)
    (i : core.iter.adapters.copied.Copied I) :
    Result (Option T × core.iter.adapters.copied.Copied I) := do
  let (x, i) ← inner.next i.it
  ok (x, ⟨i⟩)

@[expose, rust_fun
  "core::iter::adapters::copied::{core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, @T>}::size_hint"]
def core.iter.adapters.copied.IteratorCopied.size_hint {I T : Type _}
    (inner : core.iter.traits.iterator.Iterator I T) (_ : core.marker.Copy T)
    (i : core.iter.adapters.copied.Copied I) : Result (Usize × Option Usize) :=
  inner.size_hint i.it

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, @T>"]
def core.iter.traits.iterator.IteratorCopied {I T : Type _}
    (inner : core.iter.traits.iterator.Iterator I T) (copy : core.marker.Copy T) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.copied.Copied I) T where
  next := core.iter.adapters.copied.IteratorCopied.next inner copy
  size_hint := core.iter.adapters.copied.IteratorCopied.size_hint inner copy

end Aeneas.Std
