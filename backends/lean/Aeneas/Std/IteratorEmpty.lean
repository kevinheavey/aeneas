module
public import Aeneas.Std.IteratorTrace
public section

/-! Rust's empty iterator has no item or other runtime state. In
particular, neither creation nor cloning requires a value of T. -/
namespace Aeneas.Std
open Result core.iter.sources

@[rust_type "core::iter::sources::empty::Empty" (body := .opaque)]
structure core.iter.sources.empty.Empty (T : Type u) : Type u where

@[expose, rust_fun "core::iter::sources::empty::empty"]
def core.iter.sources.empty.empty (T : Type _) : Result (empty.Empty T) :=
  ok ⟨⟩

@[expose, rust_fun
  "core::iter::sources::empty::{core::iter::traits::iterator::Iterator<core::iter::sources::empty::Empty<@T>, @T>}::next"]
def core.iter.sources.empty.Empty.next {T : Type _} (s : empty.Empty T) :
    Result (Option T × empty.Empty T) :=
  ok (none, s)

@[expose, rust_fun
  "core::iter::sources::empty::{core::iter::traits::iterator::Iterator<core::iter::sources::empty::Empty<@T>, @T>}::size_hint"]
def core.iter.sources.empty.Empty.size_hint {T : Type _} (_s : empty.Empty T) :
    Result (Usize × Option Usize) :=
  ok (0#usize, some 0#usize)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::sources::empty::Empty<@T>, @T>"]
def core.iter.traits.iterator.IteratorEmpty (T : Type _) :
    core.iter.traits.iterator.Iterator (empty.Empty T) T where
  next := empty.Empty.next
  size_hint := empty.Empty.size_hint

@[expose, rust_fun
  "core::iter::sources::empty::{core::clone::Clone<core::iter::sources::empty::Empty<@T>>}::clone"]
def core.iter.sources.empty.Empty.clone {T : Type _} (s : empty.Empty T) :
    Result (empty.Empty T) :=
  ok s

@[expose, reducible, rust_trait_impl "core::clone::Clone<core::iter::sources::empty::Empty<@T>>"]
def core.clone.CloneEmpty (T : Type _) : core.clone.Clone (empty.Empty T) where
  clone := empty.Empty.clone

namespace core.iter.traits.iterator

theorem Iterator.Yields.empty {T : Type} (s : empty.Empty T) :
    (IteratorEmpty T).Yields s [] :=
  .nil (t := s) rfl

end core.iter.traits.iterator
end Aeneas.Std
