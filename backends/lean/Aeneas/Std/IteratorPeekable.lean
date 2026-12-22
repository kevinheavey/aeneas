module
public import Aeneas.Std.IteratorAdapters
public import Aeneas.Std.IteratorTrace
public section

namespace Aeneas.Std
open Result

/-- `peeked` distinguishes an item which was not looked at yet (`none`) from an
exhausted iterator (`some none`): peeking at the end must not advance the inner
iterator again, as it may not be fused. -/
@[rust_type "core::iter::adapters::peekable::Peekable" (body := .opaque)]
structure core.iter.adapters.peekable.Peekable (I : Type u) (Item : Type v) where
  iter : I
  peeked : Option (Option Item)

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::peekable"]
def core.iter.traits.iterator.Iterator.peekable.default {I Item : Type _}
    (_it : core.iter.traits.iterator.Iterator I Item) (i : I) :
    Result (core.iter.adapters.peekable.Peekable I Item) :=
  ok ⟨i, none⟩

/-- Return the item obtained by the last call to `peek`, if there is one. -/
@[expose, rust_fun
  "core::iter::adapters::peekable::{core::iter::traits::iterator::Iterator<core::iter::adapters::peekable::Peekable<@I, @Clause0_Item>, @Clause0_Item>}::next"]
def core.iter.adapters.peekable.Peekable.next {I Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (s : core.iter.adapters.peekable.Peekable I Item) :
    Result (Option Item × core.iter.adapters.peekable.Peekable I Item) :=
  match s.peeked with
  | some x => ok (x, ⟨s.iter, none⟩)
  | none => do
    let (x, i) ← it.next s.iter
    ok (x, ⟨i, none⟩)

@[expose, rust_fun
  "core::iter::adapters::peekable::{core::iter::adapters::peekable::Peekable<@I, @Clause0_Item>}::peek"]
def core.iter.adapters.peekable.Peekable.peek {I Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (s : core.iter.adapters.peekable.Peekable I Item) :
    Result (Option Item × core.iter.adapters.peekable.Peekable I Item) :=
  match s.peeked with
  | some x => ok (x, s)
  | none => do
    let (x, i) ← it.next s.iter
    ok (x, ⟨i, some x⟩)

/-- An item which fails the test is peeked, and so is the end. -/
@[expose, rust_fun
  "core::iter::adapters::peekable::{core::iter::adapters::peekable::Peekable<@I, @Clause0_Item>}::next_if"]
def core.iter.adapters.peekable.Peekable.next_if {I P Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (pred : core.ops.function.FnOnce P Item Bool)
    (s : core.iter.adapters.peekable.Peekable I Item) (p : P) :
    Result (Option Item × core.iter.adapters.peekable.Peekable I Item) := do
  let (x, t) ← core.iter.adapters.peekable.Peekable.next it s
  match x with
  | none => ok (none, { t with peeked := some none })
  | some item =>
    let take ← pred.call_once p item
    if take then ok (some item, t)
    else ok (none, { t with peeked := some (some item) })

@[expose, rust_fun
  "core::iter::adapters::peekable::{core::iter::traits::iterator::Iterator<core::iter::adapters::peekable::Peekable<@I, @Clause0_Item>, @Clause0_Item>}::size_hint"]
def core.iter.adapters.peekable.Peekable.size_hint {I Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (s : core.iter.adapters.peekable.Peekable I Item) :
    Result (Usize × Option Usize) :=
  match s.peeked with
  | some none => ok (0#usize, some 0#usize)
  | some (some _) => do
    let (lo, hi) ← it.size_hint s.iter
    ok (UScalar.saturating_add lo 1#usize,
      hi.bind fun hi => core.num.checked_add_UScalar hi 1#usize)
  | none => it.size_hint s.iter

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::iter::adapters::peekable::Peekable<@I, @Clause0_Item>, @Clause0_Item>"]
def core.iter.traits.iterator.IteratorPeekable {I Item : Type _}
    (it : core.iter.traits.iterator.Iterator I Item) :
    core.iter.traits.iterator.Iterator (core.iter.adapters.peekable.Peekable I Item) Item where
  next := core.iter.adapters.peekable.Peekable.next it
  size_hint := core.iter.adapters.peekable.Peekable.size_hint it

namespace core.iter.traits.iterator.Iterator.Yields
open core.iter.adapters.peekable

variable {I T : Type} {it : Iterator I T} {i : I} {xs : List T}

theorem peekable (h : it.Yields i xs) : (IteratorPeekable it).Yields ⟨i, none⟩ xs := by
  induction h with
  | @nil _ t stop => exact .nil (t := ⟨t, none⟩) (by simp [Peekable.next, stop])
  | @cons _ t _ _ step _ ih => exact .cons (t := ⟨t, none⟩) (by simp [Peekable.next, step]) ih

private theorem inner {o : Option T} {t : Peekable I T}
    (h : Peekable.next it ⟨i, none⟩ = ok (o, t)) : ∃ j, it.next i = ok (o, j) ∧ t = ⟨j, none⟩ := by
  cases step : it.next i with
  | ret r =>
    simp [Peekable.next, step, uncurry] at h
    exact ⟨r.2, by rw [← h.1], h.2.symm⟩
  | _ => simp [Peekable.next, step] at h

/-- Peeking returns the first item and leaves the sequence unchanged. -/
theorem peek {s : Peekable I T} (h : (IteratorPeekable it).Yields s xs) :
    ∃ t, Peekable.peek it s = ok (xs.head?, t) ∧ (IteratorPeekable it).Yields t xs := by
  obtain ⟨i, _ | x⟩ := s
  · cases h with
    | nil stop =>
      obtain ⟨j, step, -⟩ := inner stop
      exact ⟨⟨j, some none⟩, by simp [Peekable.peek, step], .nil (t := ⟨j, none⟩) rfl⟩
    | @cons _ t x _ step rest =>
      obtain ⟨j, first, rfl⟩ := inner step
      exact ⟨⟨j, some (some x)⟩, by simp [Peekable.peek, first], .cons rfl rest⟩
  · refine ⟨⟨i, some x⟩, ?_, h⟩
    cases h with
    | nil stop => simp [Peekable.next] at stop; simp [Peekable.peek, stop.1]
    | cons step _ => simp [Peekable.next] at step; simp [Peekable.peek, step.1]

end core.iter.traits.iterator.Iterator.Yields
end Aeneas.Std
