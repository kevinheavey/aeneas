module
public import Aeneas.Std.IteratorAdapters
public section

namespace Aeneas.Std

open Result core.iter.traits.iterator core.iter.traits.collect core.iter.adapters.flatten

/-- The owning iterator for an option has at most one remaining element. -/
@[rust_type "core::option::IntoIter" (body := .opaque)]
structure core.option.IntoIter (A : Type _) where
  remaining : Option A

@[expose, rust_fun
  "core::option::{core::iter::traits::iterator::Iterator<core::option::IntoIter<@A>, @A>}::next"]
def core.option.IntoIter.next {A : Type _} (s : core.option.IntoIter A) :
    Result (Option A × core.option.IntoIter A) :=
  ok (s.remaining, ⟨none⟩)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::option::IntoIter<@A>, @A>"]
def core.iter.traits.iterator.IteratorIntoIterOption (A : Type _) :
    Iterator (core.option.IntoIter A) A where
  next := core.option.IntoIter.next

@[expose, rust_fun
  "core::option::{core::iter::traits::collect::IntoIterator<core::option::Option<@T>, @T, core::option::IntoIter<@T>>}::into_iter"]
def core.option.IntoIter.into_iter {T : Type _} (s : Option T) : Result (core.option.IntoIter T) :=
  ok ⟨s⟩

@[expose, reducible, rust_trait_impl
  "core::iter::traits::collect::IntoIterator<core::option::Option<@T>, @T, core::option::IntoIter<@T>>"]
def core.iter.traits.collect.IntoIteratorOption (T : Type _) :
    IntoIterator (Option T) T (core.option.IntoIter T) where
  iteratorInst := IteratorIntoIterOption T
  into_iter := core.option.IntoIter.into_iter

/-- As in FlatMap, the outer iterator is fused. Keep a partially
consumed inner iterator across successive calls. -/
@[rust_type "core::iter::adapters::flatten::Flatten" (body := .opaque)]
structure core.iter.adapters.flatten.Flatten (I A B J : Type _) where
  outer : Option I
  inner : Option J

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::flatten"]
def core.iter.traits.iterator.Iterator.flatten.default {I A B J : Type _}
    (_ : Iterator I A) (_ : IntoIterator A B J)
    (i : I) : Result (Flatten I A B J) := ok ⟨some i, none⟩

abbrev core.iter.traits.iterator.Iterator.flatten {I A B J : Type _}
    (it : Iterator I A) (into : IntoIterator A B J) :=
  Iterator.flatten.default it into

/-- Flatten is flat_map with a stateless identity function. -/
@[expose]
def core.iter.adapters.flatten.Flatten.identity (A : Type _) : core.ops.function.FnMut Unit A A :=
  ⟨⟨fun _ x => ok x⟩, fun _ x => ok (x, ())⟩

@[expose, rust_fun
  "core::iter::adapters::flatten::{core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::Flatten<@I, @A, @B, @J>, @B>}::next"]
def core.iter.adapters.flatten.Flatten.next {I J A B : Type _}
    (it : Iterator I A) (into : IntoIterator A B J) (inner : Iterator J B)
    (s : Flatten I A B J) : Result (Option B × Flatten I A B J) := do
  let (x, s') ← FlatMap.next it { into with iteratorInst := inner } (Flatten.identity A)
    ⟨s.outer, (), s.inner⟩
  ok (x, ⟨s'.outer, s'.inner⟩)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::Flatten<@I, @A, @B, @J>, @B>"]
def core.iter.traits.iterator.IteratorFlatten {I J A B : Type _}
    (it : Iterator I A) (into : IntoIterator A B J) (inner : Iterator J B) :
    Iterator (Flatten I A B J) B where
  next := Flatten.next it into inner

end Aeneas.Std
