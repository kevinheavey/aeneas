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

/-- One step of Iterator::position. Thread the updated predicate through
misses and consume the matching item before returning its relative index. -/
@[expose]
def core.iter.traits.iterator.Iterator.positionStep {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (pred : core.ops.function.FnMut P Item Bool) (state : I × P × Usize) :
    Result (ControlFlow (I × P × Usize) (Option Usize × I)) := do
  let (iter, f, i) := state
  let (x, iter') ← it.next iter
  match x with
  | none => ok (.done (none, iter'))
  | some a =>
    let (hit, f') ← pred.call_mut f a
    if hit then ok (.done (some i, iter'))
    else
      let j ← i + 1#usize
      ok (.cont (iter', f', j))

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::position"]
def core.iter.traits.iterator.Iterator.position.default {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (pred : core.ops.function.FnMut P Item Bool) (i : I) (p : P) :
    Result (Option Usize × I) :=
  loop (core.iter.traits.iterator.Iterator.positionStep it pred) (i, p, 0#usize)

@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::position"]
def core.slice.iter.IteratorSliceIter.position {T P : Type _}
    (pred : core.ops.function.FnMut P T Bool) (i : core.slice.iter.Iter T) (p : P) :
    Result (Option Usize × core.slice.iter.Iter T) :=
  core.iter.traits.iterator.Iterator.position.default (core.iter.traits.iterator.IteratorSliceIter T) pred i p

open core.iter.traits.iterator.Iterator (positionStep) in
private theorem positionLoop {T P : Type} (pred : core.ops.function.FnMut P T Bool)
    (p : P) (key : T → Bool) (pure : ∀ x, pred.call_mut p x = ok (key x, p))
    (s : Slice T) (i : Usize) (hi : i.val ≤ s.val.findIdx key) :
    loop (positionStep (core.iter.traits.iterator.IteratorSliceIter T) pred) (⟨s, i.val⟩, p, i) =
      if h : s.val.findIdx key < s.val.length then
        ok (some (Usize.ofNatCore (s.val.findIdx key) (by have := s.property; scalar_tac)),
            ⟨s, s.val.findIdx key + 1⟩)
      else ok (none, ⟨s, s.val.length⟩) := by
  have bound : s.val.findIdx key ≤ s.val.length := List.findIdx_le_length
  let step := positionStep (core.iter.traits.iterator.IteratorSliceIter T) pred
  rw [loop.eq_def]
  by_cases h : i.val < s.val.length
  · have hn : core.slice.iter.IteratorSliceIter.next ⟨s, i.val⟩ =
        ok (some s.val[i.val], ⟨s, i.val+1⟩) := by
      simp [core.slice.iter.IteratorSliceIter.next, h]
      rfl
    have hs : step (⟨s, i.val⟩, p, i) = (do
        if key s.val[i.val] then ok (.done (some i, ⟨s, i.val+1⟩))
        else
          let j ← i + 1#usize
          ok (.cont (⟨s, i.val+1⟩, p, j))) := by
      simp [step, positionStep, hn, pure]
    unfold step at hs
    rw [hs]
    by_cases he : i.val = s.val.findIdx key
    · have hit := ((List.findIdx_eq (p := key) h).mp he.symm).1
      have found : s.val.findIdx key < s.val.length := he ▸ h
      rw [dite_eq_left found, ite_eq_left hit]
      simp [he]
      apply UScalar.eq_of_val_eq
      simp [he]
    · have miss := List.not_of_lt_findIdx (show i.val < s.val.findIdx key by omega)
      have add : ∃ j, i + 1#usize = ok j ∧ j.val = i.val + 1 := by
        have spec := Usize.add_spec (x := i) (y := 1#usize) (by have := s.property; scalar_tac)
        cases eq : i + 1#usize <;> simp_all
      obtain ⟨j, hj, hv⟩ := add
      simp only [miss, Bool.false_eq_true, ite_false, hj, bind_ok, ← hv]
      have hd : s.val.length - j.val < s.val.length - i.val := by omega
      exact positionLoop pred p key pure s j (by omega)
  · have hs : step (⟨s,i.val⟩, p, i) = ok (.done (none, ⟨s,i.val⟩)) := by
      simp [step, positionStep, core.slice.iter.IteratorSliceIter.next, h]
    unfold step at hs
    rw [dite_eq_right (show ¬ s.val.findIdx key < s.val.length by omega)]
    rw [hs]
    simp [show i.val = s.val.length by omega]
termination_by s.val.length - i.val
decreasing_by exact hd

/-- On a fresh slice, a pure predicate finds exactly the first match. -/
theorem core.slice.iter.IteratorSliceIter.position_eq {T P : Type}
    (pred : core.ops.function.FnMut P T Bool) (p : P) (key : T → Bool)
    (pure : ∀ x, pred.call_mut p x = ok (key x, p)) (s : Slice T) :
    core.slice.iter.IteratorSliceIter.position pred ⟨s, 0⟩ p =
      if h : s.val.findIdx key < s.val.length then
        ok (some (Usize.ofNatCore (s.val.findIdx key) (by have := s.property; scalar_tac)),
            ⟨s, s.val.findIdx key + 1⟩)
      else ok (none, ⟨s, s.val.length⟩) :=
  positionLoop pred p key pure s 0#usize (by simp)

@[rust_type "core::iter::adapters::filter_map::FilterMap" (body := .struct [⟨"iter", "inner"⟩])]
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

/-- Any item may be dropped. -/
@[expose, rust_fun
  "core::iter::adapters::filter_map::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter_map::FilterMap<@I, @F>, @B>}::size_hint"]
def core.iter.adapters.filter_map.FilterMap.size_hint {B I F Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (_fnMut : core.ops.function.FnMut F Item (Option B))
    (self : core.iter.adapters.filter_map.FilterMap I F) : Result (Usize × Option Usize) := do
  let (_, upper) ← it.size_hint self.inner
  ok (0#usize, upper)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::filter_map::FilterMap<@I, @F>, @B>"]
def core.iter.traits.iterator.IteratorFilterMap {B I F Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (fnMut : core.ops.function.FnMut F Item (Option B)) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.filter_map.FilterMap I F) B where
  next := core.iter.adapters.filter_map.FilterMap.next it fnMut
  size_hint := core.iter.adapters.filter_map.FilterMap.size_hint it fnMut

@[expose, rust_fun
  "core::option::{core::option::Option<core::result::Result<@T, @E>>}::transpose"]
def core.option.OptionResult.transpose {T E : Type _} :
    Option (core.result.Result T E) → Result (core.result.Result (Option T) E)
  | none => ok (.Ok none)
  | some (.Ok x) => ok (.Ok (some x))
  | some (.Err e) => ok (.Err e)

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::map"]
def core.iter.traits.iterator.Iterator.map.default {I B F A : Type _}
    (_it : core.iter.traits.iterator.Iterator I A)
    (_fnMut : core.ops.function.FnMut F A B) (i : I) (f : F) :
    Result (core.iter.adapters.map.Map I F) :=
  ok ⟨i, f⟩

@[expose, rust_fun
  "core::iter::adapters::map::{core::iter::traits::iterator::Iterator<core::iter::adapters::map::Map<@I, @F>, @B>}::next"]
def core.iter.adapters.map.Map.next {B I F A : Type _}
    (it : core.iter.traits.iterator.Iterator I A)
    (fnMut : core.ops.function.FnMut F A B)
    (s : core.iter.adapters.map.Map I F) :
    Result (Option B × core.iter.adapters.map.Map I F) := do
  let (x, i) ← it.next s.iter
  match x with
  | none => ok (none, ⟨i, s.f⟩)
  | some a =>
    let (b, f) ← fnMut.call_mut s.f a
    ok (some b, ⟨i, f⟩)

@[expose, rust_fun
  "core::iter::adapters::map::{core::iter::traits::iterator::Iterator<core::iter::adapters::map::Map<@I, @F>, @B>}::size_hint"]
def core.iter.adapters.map.Map.size_hint
    {B I F A : Type _} (it : core.iter.traits.iterator.Iterator I A)
    (_fnMut : core.ops.function.FnMut F A B) (s : core.iter.adapters.map.Map I F) :
    Result (Usize × Option Usize) :=
  it.size_hint s.iter

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::map::Map<@I, @F>, @B>"]
def core.iter.traits.iterator.IteratorMap {B I F A : Type _}
    (it : core.iter.traits.iterator.Iterator I A)
    (fnMut : core.ops.function.FnMut F A B) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.map.Map I F) B where
  next := core.iter.adapters.map.Map.next it fnMut
  size_hint := core.iter.adapters.map.Map.size_hint it fnMut

/-- Stop at the first missing item. A later callback can panic or diverge.
Only specialize to Vec, as a custom collector may stop even earlier. -/
def core.option.collectVec {T I : Type}
    (it : core.iter.traits.iterator.Iterator I (Option T))
    (i : I) (acc : List T) : Result (Option (alloc.vec.Vec T)) := do
  let (x, i) ← it.next i
  match x with
  | none =>
    if h : acc.reverse.length ≤ Usize.max then ok (some (.from acc.reverse h))
    else fail .panic
  | some none => ok none
  | some (some a) => core.option.collectVec it i (a :: acc)
partial_fixpoint

@[expose, rust_fun
  "core::option::{core::iter::traits::collect::FromIterator<core::option::Option<@V>, core::option::Option<@T>>}::from_iter"]
def core.option.FromIteratorOptionVec.from_iter {T I J : Type}
    (_vec : core.iter.traits.collect.FromIterator (alloc.vec.Vec T) T)
    (into : core.iter.traits.collect.IntoIterator I (Option T) J) (x : I) :
    Result (Option (alloc.vec.Vec T)) := do
  let i ← into.into_iter x
  core.option.collectVec into.iteratorInst i []

@[expose, reducible, rust_trait_impl
  "core::iter::traits::collect::FromIterator<core::option::Option<@V>, core::option::Option<@T>>"]
def core.iter.traits.collect.FromIteratorOptionVec {T : Type}
    (vec : core.iter.traits.collect.FromIterator (alloc.vec.Vec T) T) :
    core.iter.traits.collect.FromIterator (Option (alloc.vec.Vec T)) (Option T) where
  from_iter := core.option.FromIteratorOptionVec.from_iter vec

@[expose, rust_fun "core::option::{core::option::Option<@T>}::filter"]
def core.option.Option.filter {T P : Type _} (pred : core.ops.function.FnOnce P T Bool)
    (x : Option T) (p : P) : Result (Option T) := do
  match x with
  | none => ok none
  | some a =>
    let keep ← pred.call_once p a
    ok (if keep then some a else none)

@[expose, rust_fun "core::option::{core::option::Option<@T>}::or_else"]
def core.option.Option.or_else {T F : Type _} (fnOnce : core.ops.function.FnOnce F Unit (Option T))
    (x : Option T) (f : F) : Result (Option T) :=
  match x with
  | none => fnOnce.call_once f ()
  | some a => ok (some a)

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::any"]
def core.iter.traits.iterator.Iterator.any.default {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (pred : core.ops.function.FnMut P Item Bool) (i : I) (p : P) :
    Result (Bool × I) := do
  let (found, rest) ← core.iter.traits.iterator.Iterator.find.default it pred i p
  ok (found.isSome, rest)

@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::any"]
def core.slice.iter.IteratorSliceIter.any {T P : Type _}
    (pred : core.ops.function.FnMut P T Bool) (i : core.slice.iter.Iter T) (p : P) :
    Result (Bool × core.slice.iter.Iter T) :=
  core.iter.traits.iterator.Iterator.any.default (core.iter.traits.iterator.IteratorSliceIter T) pred i p

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::find_map"]
def core.iter.traits.iterator.Iterator.find_map.default {I B F Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (f : core.ops.function.FnMut F Item (Option B)) (i : I) (state : F) :
    Result (Option B × I) :=
  loop (fun (i, state) => do
    let (x, i) ← it.next i
    match x with
    | none => ok (.done (none, i))
    | some a =>
      let (y, state) ← f.call_mut state a
      match y with
      | none => ok (.cont (i, state))
      | some b => ok (.done (some b, i))) (i, state)

@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, &'a @T>}::find_map"]
def core.slice.iter.IteratorSliceIter.find_map {T B F : Type _}
    (f : core.ops.function.FnMut F T (Option B)) (i : core.slice.iter.Iter T) (state : F) :
    Result (Option B × core.slice.iter.Iter T) :=
  core.iter.traits.iterator.Iterator.find_map.default (core.iter.traits.iterator.IteratorSliceIter T) f i state

@[rust_type "core::iter::sources::once::Once" (body := .opaque)]
structure core.iter.sources.once.Once (T : Type u) where
  item : Option T

@[expose, rust_fun "core::iter::sources::once::once"]
def core.iter.sources.once.make {T : Type _} (item : T) :
    Result (core.iter.sources.once.Once T) :=
  ok ⟨some item⟩

@[expose, rust_fun
  "core::iter::sources::once::{core::iter::traits::iterator::Iterator<core::iter::sources::once::Once<@T>, @T>}::next"]
def core.iter.sources.once.Once.next {T : Type _} (self : core.iter.sources.once.Once T) :
    Result (Option T × core.iter.sources.once.Once T) :=
  ok (self.item, ⟨none⟩)

@[expose, rust_fun
  "core::iter::sources::once::{core::iter::traits::iterator::Iterator<core::iter::sources::once::Once<@T>, @T>}::size_hint"]
def core.iter.sources.once.Once.size_hint {T : Type _} (self : core.iter.sources.once.Once T) :
    Result (Usize × Option Usize) :=
  match self.item with
  | none => ok (0#usize, some 0#usize)
  | some _ => ok (1#usize, some 1#usize)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::sources::once::Once<@T>, @T>"]
def core.iter.traits.iterator.IteratorOnce (T : Type _) :
    core.iter.traits.iterator.Iterator (core.iter.sources.once.Once T) T where
  next := core.iter.sources.once.Once.next

  size_hint := core.iter.sources.once.Once.size_hint

/-- Forward iteration through a chain. Rust discards the first iterator
on its first None. The second can resume after returning None. -/
@[rust_type "core::iter::adapters::chain::Chain" (body := .opaque)]
structure core.iter.adapters.chain.Chain (A : Type u) (B : Type v) where
  first : Option A
  second : B

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::chain"]
def core.iter.traits.iterator.Iterator.chain.default {A U Item B : Type _}
    (_it : core.iter.traits.iterator.Iterator A Item)
    (into : core.iter.traits.collect.IntoIterator U Item B) (a : A) (u : U) :
    Result (core.iter.adapters.chain.Chain A B) := do
  let b ← into.into_iter u
  ok ⟨some a, b⟩

@[expose, rust_fun
  "core::iter::adapters::chain::{core::iter::traits::iterator::Iterator<core::iter::adapters::chain::Chain<@A, @B>, @Clause0_Item>}::next"]
def core.iter.adapters.chain.Chain.next {A B Item : Type _}
    (left : core.iter.traits.iterator.Iterator A Item)
    (right : core.iter.traits.iterator.Iterator B Item)
    (self : core.iter.adapters.chain.Chain A B) :
    Result (Option Item × core.iter.adapters.chain.Chain A B) := do
  match self.first with
  | some a =>
    let (x, a') ← left.next a
    match x with
    | some v => ok (some v, ⟨some a', self.second⟩)
    | none =>
      let (y, b') ← right.next self.second
      ok (y, ⟨none, b'⟩)
  | none =>
    let (y, b') ← right.next self.second
    ok (y, ⟨none, b'⟩)

/-- Forward iteration only fuses the first iterator. The lower bound
saturates on overflow, while an overflowing upper bound becomes unknown. -/
@[expose, rust_fun
  "core::iter::adapters::chain::{core::iter::traits::iterator::Iterator<core::iter::adapters::chain::Chain<@A, @B>, @Clause0_Item>}::size_hint"]
def core.iter.adapters.chain.Chain.size_hint {A B Item : Type _}
    (left : core.iter.traits.iterator.Iterator A Item)
    (right : core.iter.traits.iterator.Iterator B Item)
    (self : core.iter.adapters.chain.Chain A B) :
    Result (Usize × Option Usize) := do
  match self.first with
  | none => right.size_hint self.second
  | some a =>
    let (lo₁, hi₁) ← left.size_hint a
    let (lo₂, hi₂) ← right.size_hint self.second
    let hi := do
      let x ← hi₁
      let y ← hi₂
      core.num.checked_add_UScalar x y
    ok (UScalar.saturating_add lo₁ lo₂, hi)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::chain::Chain<@A, @B>, @Clause0_Item>"]
def core.iter.traits.iterator.IteratorChain {A B Item : Type _}
    (left : core.iter.traits.iterator.Iterator A Item)
    (right : core.iter.traits.iterator.Iterator B Item) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.chain.Chain A B) Item where
  next := core.iter.adapters.chain.Chain.next left right
  size_hint := core.iter.adapters.chain.Chain.size_hint left right

@[rust_type "core::iter::adapters::filter::Filter"]
structure core.iter.adapters.filter.Filter (I : Type u) (P : Type v) where
  inner : I
  pred : P

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::filter"]
def core.iter.traits.iterator.Iterator.filter.default {I P Item : Type _}
    (_it : core.iter.traits.iterator.Iterator I Item)
    (_fnMut : core.ops.function.FnMut P Item Bool) (i : I) (p : P) :
    Result (core.iter.adapters.filter.Filter I P) :=
  ok ⟨i, p⟩

/-- Advance until the predicate accepts a value. Preserve changes to the
predicate even when it rejects the value or the iterator runs out. -/
@[expose, rust_fun
  "core::iter::adapters::filter::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter::Filter<@I, @P>, @Clause0_Item>}::next"]
def core.iter.adapters.filter.Filter.next {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (fnMut : core.ops.function.FnMut P Item Bool)
    (self : core.iter.adapters.filter.Filter I P) :
    Result (Option Item × core.iter.adapters.filter.Filter I P) :=
  loop (fun (s : core.iter.adapters.filter.Filter I P) => do
    let (x, i) ← it.next s.inner
    match x with
    | none => ok (.done (none, ⟨i, s.pred⟩))
    | some a =>
      let (take, p) ← fnMut.call_mut s.pred a
      if take then ok (.done (some a, ⟨i, p⟩)) else ok (.cont ⟨i, p⟩)) self

/-- Any item may be dropped. -/
@[expose, rust_fun
  "core::iter::adapters::filter::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter::Filter<@I, @P>, @Clause0_Item>}::size_hint"]
def core.iter.adapters.filter.Filter.size_hint {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (_fnMut : core.ops.function.FnMut P Item Bool)
    (self : core.iter.adapters.filter.Filter I P) : Result (Usize × Option Usize) := do
  let (_, upper) ← it.size_hint self.inner
  ok (0#usize, upper)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::filter::Filter<@I, @P>, @Clause0_Item>"]
def core.iter.traits.iterator.IteratorFilter {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (fnMut : core.ops.function.FnMut P Item Bool) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.filter.Filter I P) Item where
  next := core.iter.adapters.filter.Filter.next it fnMut
  size_hint := core.iter.adapters.filter.Filter.size_hint it fnMut

@[expose, rust_fun
  "alloc::vec::{core::iter::traits::collect::IntoIterator<&'a alloc::vec::Vec<@T>, &'a @T, core::slice::iter::Iter<'a, @T>>}::into_iter"
  (keepParams := [true, false])]
def alloc.vec.IntoIteratorSharedVec.into_iter {T : Type _} (v : alloc.vec.Vec T) :
    Result (core.slice.iter.Iter T) :=
  core.slice.Slice.iter v.deref

@[expose, reducible, rust_trait_impl
  "core::iter::traits::collect::IntoIterator<&'a alloc::vec::Vec<@T>, &'a @T, core::slice::iter::Iter<'a, @T>>"
  (keepParams := [true, false])]
def core.iter.traits.collect.IntoIteratorSharedVec (T : Type _) :
    core.iter.traits.collect.IntoIterator (alloc.vec.Vec T) T (core.slice.iter.Iter T) where
  iteratorInst := core.iter.traits.iterator.IteratorSliceIter T
  into_iter := alloc.vec.IntoIteratorSharedVec.into_iter

@[expose, rust_fun "core::result::{core::result::Result<@T, @E>}::is_err"]
def core.result.Result.is_err {T E : Type _} : core.result.Result T E → Aeneas.Std.Result Bool
  | .Err _ => ok true
  | .Ok _ => ok false

@[expose, rust_fun
  "core::iter::adapters::rev::{core::iter::traits::iterator::Iterator<core::iter::adapters::rev::Rev<@I>, @Clause0_Clause0_Item>}::size_hint"]
def core.iter.adapters.rev.Rev.size_hint {I Item : Type _}
    (it : core.iter.traits.double_ended.DoubleEndedIterator I Item)
    (self : core.iter.adapters.rev.Rev I) : Result (Usize × Option Usize) :=
  it.iteratorInst.size_hint self.iter

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::rev::Rev<@I>, @Clause0_Clause0_Item>"]
def core.iter.traits.iterator.IteratorRev {I Item : Type _}
    (it : core.iter.traits.double_ended.DoubleEndedIterator I Item) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.rev.Rev I) Item where
  next := core.iter.adapters.rev.Rev.Insts.CoreIterTraitsIteratorIterator.next it
  size_hint := core.iter.adapters.rev.Rev.size_hint it

/-- Nothing is left once the predicate has rejected an item. -/
@[expose, rust_fun
  "core::iter::adapters::take_while::{core::iter::traits::iterator::Iterator<core::iter::adapters::take_while::TakeWhile<@I, @P>, @Clause0_Item>}::size_hint"]
def core.iter.adapters.take_while.TakeWhile.size_hint {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (_fnMut : core.ops.function.FnMut P Item Bool)
    (self : core.iter.adapters.take_while.TakeWhile I P) : Result (Usize × Option Usize) :=
  if self.flag then ok (0#usize, some 0#usize)
  else do
    let (_, upper) ← it.size_hint self.iter
    ok (0#usize, upper)

-- Use the existing next model for the whole trait. In particular,
-- TakeWhile can itself be the receiver of map or another adapter.
@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::take_while::TakeWhile<@I, @P>, @Clause0_Item>"]
def core.iter.traits.iterator.IteratorTakeWhile {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (fnMut : core.ops.function.FnMut P Item Bool) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.take_while.TakeWhile I P) Item where
  next := core.iter.adapters.take_while.TakeWhile.Insts.CoreIterTraitsIteratorIterator.next it fnMut
  size_hint := core.iter.adapters.take_while.TakeWhile.size_hint it fnMut


@[expose, rust_fun "core::option::{core::option::Option<@T>}::ok_or_else"]
def core.option.Option.ok_or_else {T E F : Type _}
    (fnOnce : core.ops.function.FnOnce F Unit E) (x : Option T) (f : F) :
    Result (core.result.Result T E) :=
  match x with
  | some a => ok (.Ok a)
  | none => do
    let e ← fnOnce.call_once f ()
    ok (.Err e)

@[expose, rust_fun
  "core::convert::num::{core::convert::TryFrom<i32, i64, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.TryFromI32I64.try_from (i : I64) :
    Result (core.result.Result I32 core.num.error.TryFromIntError) :=
  if h : -2^31 ≤ i.val ∧ i.val < 2^31 then ok (.Ok (.ofIntCore i.val h))
  else ok (.Err ())


@[expose, rust_fun "core::option::{core::option::Option<@T>}::map_or"]
def core.option.Option.map_or {T U F : Type _}
    (fnOnce : core.ops.function.FnOnce F T U) (x : Option T) (fallback : U) (f : F) :
    Result U :=
  match x with
  | none => ok fallback
  | some a => fnOnce.call_once f a

-- This is the consuming array iterator. It moves the values out in
-- increasing index order and remains exhausted after returning None.
@[rust_type "core::array::iter::IntoIter" (body := .opaque)]
structure core.array.iter.IntoIter (T : Type _) (_N : Usize) where
  remaining : List T

@[expose, rust_fun
  "core::array::iter::{core::iter::traits::collect::IntoIterator<[@T; @N], @T, core::array::iter::IntoIter<@T, @N>>}::into_iter"]
def core.array.iter.IntoIter.into_iter {T : Type _} {N : Usize} (a : Array T N) :
    Result (core.array.iter.IntoIter T N) :=
  ok ⟨a.val⟩

@[expose, rust_fun
  "core::array::iter::{core::iter::traits::iterator::Iterator<core::array::iter::IntoIter<@T, @N>, @T>}::next"]
def core.array.iter.IntoIter.next {T : Type _} {N : Usize} (it : core.array.iter.IntoIter T N) :
    Result (Option T × core.array.iter.IntoIter T N) :=
  match it.remaining with
  | [] => ok (none, it)
  | x :: xs => ok (some x, ⟨xs⟩)

/-- Consuming an array leaves an exact count. Abstract states with more
elements than a machine word can hold cannot originate from an array. -/
@[expose, rust_fun
  "core::array::iter::{core::iter::traits::iterator::Iterator<core::array::iter::IntoIter<@T, @N>, @T>}::size_hint"]
def core.array.iter.IntoIter.size_hint {T : Type _} {N : Usize} (it : core.array.iter.IntoIter T N) :
    Result (Usize × Option Usize) :=
  if h : it.remaining.length ≤ Usize.max then
    let n := Usize.ofNatCore it.remaining.length (by scalar_tac)
    ok (n, some n)
  else fail .maximumSizeExceeded

@[step]
theorem core.array.iter.IntoIter.size_hint.spec {T : Type _} {N : Usize}
    (it : core.array.iter.IntoIter T N) (h : it.remaining.length ≤ N.val) :
    it.size_hint ⦃ p => p.1.val = it.remaining.length ∧ p.2 = some p.1 ⦄ := by
  have bound : it.remaining.length ≤ Usize.max := by scalar_tac
  simp [size_hint,bound]

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::array::iter::IntoIter<@T, @N>, @T>"]
def core.iter.traits.iterator.IteratorIntoIterArray (T : Type _) (N : Usize) :
    core.iter.traits.iterator.Iterator (core.array.iter.IntoIter T N) T where
  next := core.array.iter.IntoIter.next
  size_hint := core.array.iter.IntoIter.size_hint

@[expose, reducible, rust_trait_impl
  "core::iter::traits::collect::IntoIterator<[@T; @N], @T, core::array::iter::IntoIter<@T, @N>>"]
def core.iter.traits.collect.IntoIteratorArray (T : Type _) (N : Usize) :
    core.iter.traits.collect.IntoIterator (Array T N) T (core.array.iter.IntoIter T N) where
  iteratorInst := core.iter.traits.iterator.IteratorIntoIterArray T N
  into_iter := core.array.iter.IntoIter.into_iter


@[expose, rust_fun "core::result::{core::result::Result<@T, @E>}::is_ok_and"]
def core.result.Result.is_ok_and {T E F : Type _}
    (fnOnce : core.ops.function.FnOnce F T Bool) (r : core.result.Result T E) (f : F) :
    Std.Result Bool :=
  match r with
  | .Err _ => .ok false
  | .Ok x => fnOnce.call_once f x

@[expose, rust_fun
  "core::convert::num::{core::convert::TryFrom<u32, i64, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.TryFromU32I64.try_from (i : I64) :
    Result (core.result.Result U32 core.num.error.TryFromIntError) :=
  if h : 0 ≤ i.val ∧ i.val < 2^32 then
    ok (.Ok (.ofNatCore i.val.toNat (by change i.val.toNat < 2^32; omega)))
  else ok (.Err ())

/-- `!(self.start < self.end)`, so incomparable bounds are empty. -/
@[expose, rust_fun "core::ops::range::{core::ops::range::Range<@Idx>}::is_empty"]
def core.ops.range.Range.is_empty {Idx : Type _} (_ord inst : core.cmp.PartialOrd Idx Idx)
    (r : core.ops.range.Range Idx) : Result Bool := do
  let less ← inst.lt r.start r.«end»
  ok (!less)

/-- Follow RangeBounds::contains, including comparison order. -/
@[expose, rust_fun "core::ops::range::{core::ops::range::Range<@Idx>}::contains"]
def core.ops.range.Range.contains {Idx U : Type _}
    (_ord : core.cmp.PartialOrd Idx Idx) (lower : core.cmp.PartialOrd Idx U)
    (upper : core.cmp.PartialOrd U Idx) (r : core.ops.range.Range Idx)
    (x : U) : Result Bool := do
  let fromStart ← lower.le r.start x
  if !fromStart then ok false else upper.lt x r.«end»

/-- Follow RangeBounds::contains, including comparison order. An
exhausted RangeInclusive has Excluded(start) as its upper bound. -/
@[expose, rust_fun "core::ops::range::{core::ops::range::RangeInclusive<@Idx>}::contains"]
def core.ops.range.RangeInclusive.contains {Idx U : Type _}
    (_ord : core.cmp.PartialOrd Idx Idx) (lower : core.cmp.PartialOrd Idx U)
    (upper : core.cmp.PartialOrd U Idx) (r : core.ops.range.RangeInclusive Idx)
    (x : U) : Result Bool := do
  let fromStart ← lower.le r.start x
  if !fromStart then ok false
  else if r.exhausted then upper.lt x r.start
  else upper.le x r.«end»

-- As for TryFromSliceError, formatting is outside the model of expect.
@[expose, rust_fun
  "core::num::error::{core::fmt::Debug<core::num::error::TryFromIntError>}::fmt"]
def core.num.error.DebugTryFromIntError.fmt
    (_ : core.num.error.TryFromIntError) (f : core.fmt.Formatter) :
    Result ((core.result.Result Unit core.fmt.Error) × core.fmt.Formatter) :=
  ok (.Ok (), f)

@[expose, reducible, rust_trait_impl "core::fmt::Debug<core::num::error::TryFromIntError>"]
def core.fmt.DebugTryFromIntError : core.fmt.Debug core.num.error.TryFromIntError where
  fmt := core.num.error.DebugTryFromIntError.fmt

namespace alloc.vec

/-- Visit each element once from left to right. Thread the predicate state
    even on a miss, and stop if a call fails or diverges. -/
@[expose]
def retainList {T F : Type} (pred : core.ops.function.FnMut F T Bool) :
    F → List T → Result (List T)
  | _, [] => ok []
  | f, x :: xs => do
    let (keep, next) ← pred.call_mut f x
    let ys ← retainList pred next xs
    ok (if keep then x :: ys else ys)

@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::retain" (keepParams := [true, false, true])]
def Vec.retain {T F : Type} (pred : core.ops.function.FnMut F T Bool)
    (v : Vec T) (f : F) : Result (Vec T) := do
  let ys ← retainList pred f v.val
  if h : ys.length ≤ Usize.max then ok (.from ys h)
  else fail .maximumSizeExceeded

/-- Not a function of the library. Aeneas unfolds `retain` with it if the closure
    writes to what it captures: it takes the elements out of the vector. -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::take_all" (keepParams := [true, false])]
def Vec.take_all {T : Type _} (v : Vec T) : Result (Vec T × Vec T) :=
  ok (v, Vec.new T)

/-- Not a function of the library either: remove the first element. -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::take_first" (keepParams := [true, false])]
def Vec.take_first {T : Type _} (v : Vec T) : Result (Option T × Vec T) :=
  match h : v.val with
  | [] => ok (none, v)
  | x :: xs => ok (some x, Vec.from xs (by have := v.property; simp_all; omega))

theorem Vec.take_first_nil {T : Type _} (v : Vec T) (h : v.val = []) :
    v.take_first = ok (none, v) := by
  unfold Vec.take_first
  split <;> simp_all

theorem Vec.take_first_cons {T : Type _} (v : Vec T) (x : T) (xs : List T)
    (h : v.val = x :: xs) :
    ∃ rest : Vec T, rest.val = xs ∧ v.take_first = ok (some x, rest) := by
  unfold Vec.take_first
  split
  · simp_all
  · rename_i y ys e
    have := h.symm.trans e
    simp only [List.cons.injEq] at this
    obtain ⟨rfl, rfl⟩ := this
    exact ⟨_, by simp, rfl⟩

theorem retainList_filter {T F : Type} (pred : core.ops.function.FnMut F T Bool)
    (f : F) (p : T → Bool) (stable : ∀ x, pred.call_mut f x = ok (p x, f)) (xs : List T) :
    retainList pred f xs = ok (xs.filter p) := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    rw [retainList, stable]
    cases h : p x <;> simp [ih, h]

theorem Vec.retain_filter {T F : Type} (pred : core.ops.function.FnMut F T Bool)
    (v : Vec T) (f : F) (p : T → Bool) (stable : ∀ x, pred.call_mut f x = ok (p x, f)) :
    Vec.retain pred v f =
      ok (Vec.from (v.val.filter p) ((List.length_filter_le _ _).trans v.property)) := by
  unfold Vec.retain
  rw [retainList_filter pred f p stable]
  simp [(List.length_filter_le p v.val).trans v.property]

end alloc.vec

/-- Forward state of Rust's `FlattenCompat<Map<I, F>, J>`. The outer
iterator is fused. A completed inner iterator is discarded before polling
the outer iterator again, even if the inner iterator is not fused. -/
@[rust_type "core::iter::adapters::flatten::FlatMap"]
structure core.iter.adapters.flatten.FlatMap (I U F B J : Type _) where
  outer : Option I
  callback : F
  inner : Option J

open core.iter.adapters.flatten core.iter.traits.iterator core.iter.traits.collect

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::flat_map"]
def core.iter.traits.iterator.Iterator.flat_map.default {I U F A B J : Type _}
    (_ : Iterator I A) (_ : IntoIterator U B J) (_ : core.ops.function.FnMut F A U)
    (i : I) (f : F) : Result (FlatMap I U F B J) := ok ⟨some i, f, none⟩

@[expose, rust_fun
  "core::iter::adapters::flatten::{core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::FlatMap<@I, @U, @F, @B, @J>, @B>}::next"]
def core.iter.adapters.flatten.FlatMap.next {I U F A B J : Type _}
    (it : Iterator I A) (into : IntoIterator U B J) (fn : core.ops.function.FnMut F A U)
    (s : FlatMap I U F B J) : Result (Option B × FlatMap I U F B J) :=
  loop (fun (st : FlatMap I U F B J) => do
    match st.inner with
    | some j =>
      let (x, next) ← into.iteratorInst.next j
      match x with
      | some b => ok (.done (some b, { st with inner := some next }))
      | none => ok (.cont { st with inner := none })
    | none =>
      match st.outer with
      | none => ok (.done (none, st))
      | some i =>
        let (x, next) ← it.next i
        match x with
        | none => ok (.done (none, { st with outer := none }))
        | some a =>
          let (mapped, f) ← fn.call_mut st.callback a
          let j ← into.into_iter mapped
          ok (.cont ⟨some next, f, some j⟩)) s

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::FlatMap<@I, @U, @F, @B, @J>, @B>"]
def core.iter.traits.iterator.IteratorFlatMap {I U F A B J : Type _}
    (it : Iterator I A) (into : IntoIterator U B J) (fn : core.ops.function.FnMut F A U) :
    Iterator (FlatMap I U F B J) B where
  next := FlatMap.next it into fn

namespace core.iter.adapters.flatten.FlatMap

variable {I U F A B J : Type _} (it : Iterator I A) (into : IntoIterator U B J)
  (fn : core.ops.function.FnMut F A U)

/-- Once the outer iterator returns none, even a non-fused iterator
cannot resume on a subsequent call. -/
theorem exhausted (f : F) :
    next it into fn ⟨none, f, none⟩ = ok (none, ⟨none, f, none⟩) := by
  unfold next
  rw [loop.eq_1]
  simp

theorem finish (i i' : I) (f : F) (stop : it.next i = ok (none, i')) :
    next it into fn ⟨some i, f, none⟩ = ok (none, ⟨none, f, none⟩) := by
  unfold next
  rw [loop.eq_1]
  simp [stop]

theorem mapNext (i i' : I) (f f' : F) (a : A) (u : U) (j : J)
    (advance : it.next i = ok (some a, i')) (call : fn.call_mut f a = ok (u, f'))
    (start : into.into_iter u = ok j) :
    next it into fn ⟨some i, f, none⟩ = next it into fn ⟨some i', f', some j⟩ := by
  unfold next
  rw [loop.eq_1]
  simp [advance, call, start]

theorem yieldItem (i : Option I) (f : F) (j j' : J) (b : B)
    (step : into.iteratorInst.next j = ok (some b, j')) :
    next it into fn ⟨i, f, some j⟩ = ok (some b, ⟨i, f, some j'⟩) := by
  unfold next
  rw [loop.eq_1]
  simp [step]

theorem skipEmpty (i : Option I) (f : F) (j j' : J)
    (step : into.iteratorInst.next j = ok (none, j')) :
    next it into fn ⟨i, f, some j⟩ = next it into fn ⟨i, f, none⟩ := by
  unfold next
  rw [loop.eq_1]
  simp [step]

end core.iter.adapters.flatten.FlatMap

-- Charon keeps the method syntax for a call on a type parameter. As for
-- concrete calls, model iterators that use Rust's default implementation.
abbrev core.iter.traits.iterator.Iterator.flat_map {I U F A B J : Type _}
    (it : Iterator I A) (into : IntoIterator U B J) (fn : core.ops.function.FnMut F A U) :=
  Iterator.flat_map.default it into fn

/-- Reverse search consumes the matching item. Reuse the forward search loop
with the iterator's back step to thread the predicate state through misses. -/
@[expose, trait_default, rust_fun "core::iter::traits::double_ended::DoubleEndedIterator::rfind"]
def core.iter.traits.double_ended.DoubleEndedIterator.rfind.default {I P T : Type _}
    (it : core.iter.traits.double_ended.DoubleEndedIterator I T)
    (pred : core.ops.function.FnMut P T Bool) (i : I) (p : P) : Result (Option T × I) :=
  Iterator.find.default { it.iteratorInst with next := it.next_back } pred i p

@[expose, rust_fun
  "core::iter::adapters::rev::{core::iter::traits::iterator::Iterator<core::iter::adapters::rev::Rev<@I>, @Clause0_Clause0_Item>}::find"]
def core.iter.adapters.rev.Rev.Insts.CoreIterTraitsIteratorIterator.find {I P T : Type _}
    (it : core.iter.traits.double_ended.DoubleEndedIterator I T)
    (pred : core.ops.function.FnMut P T Bool) (i : core.iter.adapters.rev.Rev I) (p : P) :
    Result (Option T × core.iter.adapters.rev.Rev I) := do
  let (found, rest) ← core.iter.traits.double_ended.DoubleEndedIterator.rfind.default it pred i.iter p
  ok (found, ⟨rest⟩)

end Aeneas.Std
