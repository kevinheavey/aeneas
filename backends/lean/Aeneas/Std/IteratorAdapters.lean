module
public import Aeneas.Std.SliceIter
public import Aeneas.Std.Alloc.Vec
public import Aeneas.Std.Core.Default
public import Aeneas.Std.String
public section

namespace Aeneas.Std
open Result

@[expose, rust_fun "core::option::{core::option::Option<@T>}::and_then"]
def core.option.Option.and_then {T U F : Type _}
    (fnOnce : core.ops.function.FnOnce F T (Option U)) (x : Option T) (f : F) :
    Result (Option U) :=
  match x with
  | none => ok none
  | some a => fnOnce.call_once f a

@[expose, rust_fun "core::option::{core::option::Option<core::option::Option<@T>>}::flatten"]
def core.option.OptionOption.flatten {T : Type _} (x : Option (Option T)) : Result (Option T) :=
  ok x.join

@[expose, rust_fun "core::option::{core::option::Option<@T>}::unwrap_or_default"]
def core.option.Option.unwrap_or_default {T : Type _} (d : core.default.Default T)
    (x : Option T) : Result T :=
  match x with
  | some a => ok a
  | none => d.default

@[expose, rust_fun "alloc::vec::{core::default::Default<alloc::vec::Vec<@T>>}::default"]
def alloc.vec.Vec.Insts.CoreDefaultDefault.default (T : Type _) : Result (alloc.vec.Vec T) :=
  ok (alloc.vec.Vec.new T)

@[expose, rust_fun "alloc::string::{core::convert::From<alloc::string::String, &'0 str>}::from"]
def alloc.string.String.Insts.CoreConvertFromShared0Str.from (s : Str) : Result String :=
  match String.fromUTF8? ⟨(s.val.map fun b => b.val.toUInt8).toArray⟩ with
  | some x => ok x
  | none => fail .panic

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::find"]
def core.iter.traits.iterator.Iterator.find.default {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (pred : core.ops.function.FnMut P Item Bool) (i : I) (p : P) :
    Result (Option Item × I) :=
  loop (fun (i, p) => do
    let (x, i) ← it.next i
    match x with
    | none => ok (.done (none, i))
    | some a =>
      let (yes, p) ← pred.call_mut p a
      if yes then ok (.done (some a, i)) else ok (.cont (i, p))) (i, p)

@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::find"]
def core.slice.iter.IteratorSliceIter.find {T P : Type _}
    (pred : core.ops.function.FnMut P T Bool) (i : core.slice.iter.Iter T) (p : P) :
    Result (Option T × core.slice.iter.Iter T) :=
  core.iter.traits.iterator.Iterator.find.default (core.iter.traits.iterator.IteratorSliceIter T) pred i p

@[rust_type "core::iter::adapters::filter_map::FilterMap"]
structure core.iter.adapters.filter_map.FilterMap (I : Type u) (F : Type v) where
  inner : I
  f : F

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::filter_map"]
def core.iter.traits.iterator.Iterator.filter_map.default {I B F Item : Type _}
    (_it : core.iter.traits.iterator.Iterator I Item)
    (_fnMut : core.ops.function.FnMut F Item (Option B)) (i : I) (f : F) :
    Result (core.iter.adapters.filter_map.FilterMap I F) :=
  ok ⟨i, f⟩

@[expose, rust_fun
  "core::iter::adapters::filter_map::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter_map::FilterMap<@I, @F>, @B>}::next"]
def core.iter.adapters.filter_map.FilterMap.next {B I F Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (fnMut : core.ops.function.FnMut F Item (Option B))
    (self : core.iter.adapters.filter_map.FilterMap I F) :
    Result (Option B × core.iter.adapters.filter_map.FilterMap I F) :=
  loop (fun (s : core.iter.adapters.filter_map.FilterMap I F) => do
    let (x, i) ← it.next s.inner
    match x with
    | none => ok (.done (none, ⟨i, s.f⟩))
    | some a =>
      let (y, f) ← fnMut.call_mut s.f a
      match y with
      | none => ok (.cont ⟨i, f⟩)
      | some b => ok (.done (some b, ⟨i, f⟩))) self

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::filter_map::FilterMap<@I, @F>, @B>"]
def core.iter.traits.iterator.IteratorFilterMap {B I F Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (fnMut : core.ops.function.FnMut F Item (Option B)) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.filter_map.FilterMap I F) B where
  next := core.iter.adapters.filter_map.FilterMap.next it fnMut

end Aeneas.Std
