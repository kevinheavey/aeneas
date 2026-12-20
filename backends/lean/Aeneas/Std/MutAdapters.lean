module
public import Aeneas.Std.SliceAdapters
public import Aeneas.Std.SliceIter
public section

namespace Aeneas.Std
open Result

/-- A concrete closure returning `()` may have had the unit erased.
Restore it at the polymorphic trait boundary, retaining the updated input. -/
@[expose]
def core.ops.function.FnOnce.restoreUnit {F A : Type _} (call : F → A → Result A)
    (f : F) (a : A) : Result (Unit × A) := do
  let b ← call f a
  ok ((), b)

/-- On success the backward function restores the updated payload.
The failure path alone calls the error constructor. -/
@[expose]
def core.option.Option.ok_or_else_mut {T E F : Type _}
    (make : core.ops.function.FnOnce F Unit E) (x : Option T) (f : F) :
    Result (core.result.Result T E × (core.result.Result T E → Option T)) :=
  match x with
  | some a => ok (.Ok a, fun r => match r with | .Ok b => some b | .Err _ => x)
  | none => do
    let e ← make.call_once f ()
    ok (.Err e, fun _ => none)

theorem core.option.Option.ok_or_else_mut.some {T E F : Type _}
    (make : core.ops.function.FnOnce F Unit E) (a : T) (f : F) :
    core.option.Option.ok_or_else_mut make (some a) f
      ⦃ r back => r = .Ok a ∧ ∀ b, back (.Ok b) = some b ⦄ := by
  simp [core.option.Option.ok_or_else_mut]

theorem core.option.Option.ok_or_else_mut.none {T E F : Type _}
    (make : core.ops.function.FnOnce F Unit E) (f : F) :
    core.option.Option.ok_or_else_mut (T := T) make none f =
      (do let e ← make.call_once f (); ok (.Err e, fun _ => none)) := rfl

open core.iter.adapters.enumerate core.iter.traits.iterator

/-- Like `Iterator`, with the backward map of an item borrowing the iterator's
underlying slice mutably. The ordinary trait erases that map. -/
structure core.iter.traits.iterator.MutIterator (I T : Type _) where
  next : I → Result (Option T × I × (I → Option T → I))

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::slice::iter::IterMut<'a, @T>, &'a mut @T>"]
def core.iter.traits.iterator.IteratorSliceIterMut (T : Type _) :
    MutIterator (core.slice.iter.IterMut T) T where
  next := core.slice.iter.IteratorIterMut.next

@[expose]
def core.iter.traits.iterator.Iterator.enumerate.trait_default_mut {I T : Type _}
    (_ : MutIterator I T) (inner : I) :
    Result (Enumerate I × (Enumerate I → I)) :=
  ok (⟨inner, 0#usize⟩, Enumerate.iter)

@[expose]
def core.iter.adapters.enumerate.IteratorEnumerate.next_mut {I T : Type _}
    (it : MutIterator I T) (self : Enumerate I) :
    Result (Option (Usize × T) × Enumerate I ×
      (Enumerate I → Option (Usize × T) → Enumerate I)) := do
  let (x, rest, back) ← it.next self.iter
  -- Only the borrowed value flows back. The index belongs to the
  -- enumerator, and later calls may already have advanced its count.
  let restore := fun (later : Enumerate I) (y : Option (Usize × T)) =>
    { later with iter := back later.iter (y.map Prod.snd) }
  match x with
  | none => ok (none, ⟨rest, self.count⟩, restore)
  | some a =>
    let n ← self.count + 1#usize
    ok (some (self.count, a), ⟨rest, n⟩, restore)

theorem core.iter.adapters.enumerate.IteratorEnumerate.next_mut.some {I T : Type _}
    (it : MutIterator I T) (self : Enumerate I) (x : T) (rest : I)
    (back : I → Option T → I) (h : it.next self.iter = ok (some x, rest, back))
    (room : self.count.val < Usize.max) :
    IteratorEnumerate.next_mut it self ⦃ r next restore =>
      r = some (self.count, x) ∧ next.iter = rest ∧ next.count.val = self.count.val + 1 ∧
      ∀ later i y, restore later (some (i,y)) =
        { later with iter := back later.iter (some y) } ⦄ := by
  simp only [IteratorEnumerate.next_mut, h, bind_ok, uncurry]
  apply WP.spec_bind (Usize.add_spec (x := self.count) (y := 1#usize) (by scalar_tac))
  intro n hn
  simp [hn]

theorem core.iter.adapters.enumerate.IteratorEnumerate.next_mut.none {I T : Type _}
    (it : MutIterator I T) (self : Enumerate I) (rest : I) (back : I → Option T → I)
    (h : it.next self.iter = ok (none, rest, back)) :
    IteratorEnumerate.next_mut it self ⦃ r next restore =>
      r = none ∧ next = ⟨rest,self.count⟩ ∧
      ∀ later, restore later none = { later with iter := back later.iter none } ⦄ := by
  simp [IteratorEnumerate.next_mut, h]

end Aeneas.Std
