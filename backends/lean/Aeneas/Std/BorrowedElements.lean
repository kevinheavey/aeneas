module
public import Aeneas.Std.Alloc.Vec
public import Aeneas.Std.Alloc.Vec.IntoIter
public import Aeneas.Std.BorrowFilter
public section

/-! # Library functions on values that hold mutable borrows

A value of type `Vec<&'b mut [u8]>` is translated to the vector of what the borrows point to. When
`'b` ends, the final contents go back to where each element was borrowed from. A function that moves
such elements therefore returns a second function, which takes what the caller finally has and says
what each input is given back. The pass `BorrowedElements` of the translation selects these models
if the type of the elements holds mutable borrows. The first components are those of the ordinary
models. -/

namespace Aeneas.Std
open Result

/-- A vector of at most as many elements as another one. -/
@[expose]
def alloc.vec.Vec.shorter {α : Type u} (v : alloc.vec.Vec α) (l : List α) (h : l.length ≤ v.val.length) :
    alloc.vec.Vec α := .from l (h.trans v.property)

/-- The caller finally has the vector `w`: its last element goes back to the pushed one, and the
others to the elements that were there before. The vector `w` is never empty, because no model
removes elements from a vector of borrows without putting them back here. -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::push_borrowed" (keepParams := [true, false])]
def alloc.vec.Vec.push_borrowed {α : Type u} (v : alloc.vec.Vec α) (x : α) :
    Result (alloc.vec.Vec α × (alloc.vec.Vec α → alloc.vec.Vec α × α)) := do
  let pushed ← v.push x
  ok (pushed, fun w => (w.shorter w.val.dropLast (by simp), w.val.getLast?.getD x))

/-- The caller finally has the remaining vector `w`, and `x` in place of the popped element: this
element goes back to the end. An empty vector had nothing to pop. -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::pop_borrowed" (keepParams := [true, false])]
def alloc.vec.Vec.pop_borrowed {α : Type u} (v : alloc.vec.Vec α) :
    Result (Option α × alloc.vec.Vec α × (alloc.vec.Vec α → Option α → alloc.vec.Vec α)) := do
  let (popped, rest) ← v.pop
  ok (popped, rest, fun w x =>
    match popped with
    | none => w
    | some old =>
      let all := w.val ++ [x.getD old]
      if h : all.length ≤ Usize.max then .from all h else w)

/-- What the iterator finally holds goes back to the vector. -/
@[expose, rust_fun
  "alloc::vec::{core::iter::traits::collect::IntoIterator<alloc::vec::Vec<@T>, @T, alloc::vec::into_iter::IntoIter<@T, @A>>}::into_iter_borrowed"
  (keepParams := [true, false])]
def alloc.vec.IntoIteratorVec.into_iter_borrowed {α : Type u} (v : alloc.vec.Vec α) :
    Result (alloc.vec.into_iter.IntoIter α × (alloc.vec.into_iter.IntoIter α → alloc.vec.Vec α)) :=
  ok (v, fun w => w)

/-- The caller finally has the remaining iterator `w`, and `x` in place of the returned element: this
element goes back to the front. A finished iterator returned nothing. -/
@[expose, rust_fun
  "alloc::vec::into_iter::{core::iter::traits::iterator::Iterator<alloc::vec::into_iter::IntoIter<@T, @A>, @T>}::next_borrowed"
  (keepParams := [true, false])]
def alloc.vec.into_iter.IteratorIntoIter.next_borrowed {α : Type u} (it : alloc.vec.into_iter.IntoIter α) :
    Result (Option α × alloc.vec.into_iter.IntoIter α ×
      (alloc.vec.into_iter.IntoIter α → Option α → alloc.vec.into_iter.IntoIter α)) := do
  let (first, rest) ← alloc.vec.into_iter.IteratorIntoIter.next it
  ok (first, rest, fun w x =>
    match first with
    | none => w
    | some old =>
      let all := x.getD old :: alloc.vec.Vec.val w
      if h : all.length ≤ Usize.max then alloc.vec.Vec.from all h else w)

/-- The caller finally has `kept` in the place that `take` emptied, and `taken`. The default value
borrows from nothing that the caller lent, so only `taken` goes back. -/
@[expose, rust_fun "core::mem::take_borrowed"]
def core.mem.take_borrowed {α : Type u} (inst : core.default.Default α) (x : α) :
    Result (α × α × (α → α → α)) := do
  let empty ← inst.default
  ok (x, empty, fun _kept taken => taken)

/-- `as_deref_mut` on an option that holds a mutable borrow: the caller gets a reborrow of it. The first
function puts the final value behind the reborrow into the option. The second one is for the borrow
in the option itself, which stays where it is. -/
@[expose, rust_fun "core::option::{core::option::Option<@T>}::as_deref_mut_borrowed"]
def core.option.Option.as_deref_mut_borrowed {α : Type u} (o : Option α) :
    Result (Option α × (Option α → Option α) × (Option α → Option α)) :=
  ok (o, fun w => o.map fun old => w.getD old, fun w => w)

@[expose, rust_fun "core::slice::{core::default::Default<&'0 mut [@T]>}::default"]
def MutSlice.Insts.CoreDefaultDefault.default (T : Type _) : Result (Slice T) :=
  ok (.from [] (by simp))

@[expose, reducible, rust_trait_impl "core::default::Default<&'0 mut [@T]>"]
def MutSlice.Insts.CoreDefaultDefault (T : Type _) : core.default.Default (Slice T) := {
  default := MutSlice.Insts.CoreDefaultDefault.default T }

namespace alloc.vec

@[step]
theorem Vec.push_borrowed_spec {α : Type u} (v : Vec α) (x : α) (h : v.val.length < Usize.max) :
    v.push_borrowed x ⦃ r => r.1.val = v.val ++ [x] ∧
      ∀ w y, (h : (w ++ [y]).length ≤ Usize.max) → (r.2 (.from (w ++ [y]) h)).1.val = w ∧
        (r.2 (.from (w ++ [y]) h)).2 = y ⦄ := by
  have bound : v.val.length + 1 ≤ Usize.max := h
  simp [push_borrowed, push, bound, shorter]

@[step]
theorem Vec.pop_borrowed_spec {α : Type u} (v : Vec α) :
    v.pop_borrowed ⦃ r => r.1 = v.val.getLast? ∧ r.2.1.val = v.val.dropLast ∧
      r.2.2 r.2.1 r.1 = v ⦄ := by
  unfold pop_borrowed pop
  rcases List.eq_nil_or_concat v.val with h | ⟨l, x, h⟩
  · simp [h, Vec.eq_iff]
  · have bound := v.property
    simp_all [Vec.eq_iff]

@[step]
theorem into_iter.IteratorIntoIter.next_borrowed_spec {α : Type u} (it : into_iter.IntoIter α) :
    into_iter.IteratorIntoIter.next_borrowed it ⦃ r => r.1 = (Vec.val it).head? ∧
      Vec.val r.2.1 = (Vec.val it).tail ∧ r.2.2 r.2.1 r.1 = it ⦄ := by
  have bound := Vec.property it
  unfold into_iter.IteratorIntoIter.next_borrowed into_iter.IteratorIntoIter.next
  split
  · simp_all
  · rename_i hd tl h
    have bound' : tl.length + 1 ≤ Usize.max := by simpa [h] using bound
    simp [h, uncurry, bound']
    exact (Vec.eq_iff _ _).mpr ((Vec.from_val _ _).trans h.symm)

end alloc.vec

end Aeneas.Std
