module
public import Aeneas.Std.IteratorAdapters
public import Aeneas.Std.Alloc.Vec.IntoIter
public section

namespace Aeneas.Std
open Result core.iter.traits.iterator core.iter.traits.collect

namespace alloc.vec

@[expose]
def Vec.extendStep {T J : Type} (it : Iterator J T) (s : Vec T × J) :
    Result (ControlFlow (Vec T × J) (Vec T)) := do
  let (item, rest) ← it.next s.2
  match item with
  | none => ok (.done s.1)
  | some x =>
    let out ← s.1.push x
    ok (.cont (out, rest))

/-- Append the elements yielded by the supplied iterator, preserving their order.
An iterator that fails or diverges propagates that outcome. -/
@[expose, rust_fun
  "alloc::vec::{core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, @T>}::extend"
  (keepParams := [true, false, true, true])]
def Vec.extend {T I J : Type} (into : IntoIterator I T J) (v : Vec T) (extra : I) :
    Result (Vec T) := do
  let it ← into.into_iter extra
  loop (Vec.extendStep into.iteratorInst) (v, it)

/-- Shared borrows of Copy elements erase to values. -/
@[expose, rust_fun
  "alloc::vec::{core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, &'a @T>}::extend"
  (keepParams := [true, false, true, true])]
def Vec.extendShared {T I J : Type} (_ : core.marker.Copy T) (into : IntoIterator I T J)
    (v : Vec T) (extra : I) : Result (Vec T) :=
  Vec.extend into v extra

private theorem pushEq {T : Type} (v : Vec T) (x : T)
    (room : (v.val ++ [x]).length ≤ Usize.max) :
    v.push x = ok (Vec.from (v.val ++ [x]) room) := by
  have fit : v.val.length < Usize.max := by simpa using room
  have spec := Vec.push_spec v x fit
  cases h : v.push x <;> rw [h] at spec <;> simp at spec
  exact congrArg Result.ok (Vec.ext _ _ (by simpa using spec))

private theorem drainVec {T : Type} (xs : List T) (size : xs.length ≤ Usize.max)
    (v : Vec T) (room : (v.val ++ xs).length ≤ Usize.max) :
    loop (Vec.extendStep (IteratorVecIntoIter T)) (v, Vec.from xs size) =
      ok (Vec.from (v.val ++ xs) room) := by
  induction xs generalizing v with
  | nil =>
    have stop : into_iter.IteratorIntoIter.next (T := T) (Vec.from [] size) = ok (none, Vec.from [] size) := by
      unfold into_iter.IteratorIntoIter.next
      split <;> rename_i he <;> rw [Vec.from_val] at he <;> simp_all [into_iter.IntoIter]
    rw [loop.eq_def]
    simp [Vec.extendStep, stop, into_iter.IntoIter]
  | cons x xs ih =>
    have space : (v.val ++ [x]).length ≤ Usize.max := by simp at room ⊢; omega
    have fits : xs.length ≤ Usize.max := by simp at size; omega
    let v' := Vec.from (v.val ++ [x]) space
    have more : (v'.val ++ xs).length ≤ Usize.max := by simpa [v'] using room
    have next : into_iter.IteratorIntoIter.next (T := T) (Vec.from (x :: xs) size) =
        ok (some x, Vec.from xs fits) := by
      unfold into_iter.IteratorIntoIter.next
      split <;> rename_i he <;> rw [Vec.from_val] at he <;> simp_all [into_iter.IntoIter]
    have step : Vec.extendStep (IteratorVecIntoIter T) (v, Vec.from (x :: xs) size) =
        ok (.cont (v', Vec.from xs fits)) := by
      simp [Vec.extendStep, next, into_iter.IntoIter, pushEq v x space, v']
    rw [loop.eq_def, step]
    simpa [v'] using ih fits v' more

theorem Vec.extend_vec {T : Type} (v w : Vec T)
    (size : (v.val ++ w.val).length ≤ Usize.max) :
    Vec.extend (IntoIteratorVec T) v w = ok (Vec.from (v.val ++ w.val) size) := by
  simpa [Vec.extend, IntoIteratorVec.into_iter, into_iter.IntoIter] using drainVec w.val w.property v size

private theorem drainArray {T : Type} (n : Usize) (xs : List T) (v : Vec T)
    (room : (v.val ++ xs).length ≤ Usize.max) :
    loop (Vec.extendStep (IteratorIntoIterArray T n)) (v, ⟨xs⟩) =
      ok (Vec.from (v.val ++ xs) room) := by
  induction xs generalizing v with
  | nil =>
    rw [loop.eq_def]
    simp [Vec.extendStep, core.array.iter.IntoIter.next]
  | cons x xs ih =>
    have space : (v.val ++ [x]).length ≤ Usize.max := by simp at room ⊢; omega
    let v' := Vec.from (v.val ++ [x]) space
    have more : (v'.val ++ xs).length ≤ Usize.max := by simpa [v'] using room
    have push : v.push x = ok v' := pushEq v x space
    have step : Vec.extendStep (IteratorIntoIterArray T n) (v,⟨x::xs⟩) =
        ok (.cont (v',⟨xs⟩)) := by
      simp [Vec.extendStep, core.array.iter.IntoIter.next, push]
    rw [loop.eq_def, step]
    simpa [v'] using ih v' more

theorem Vec.extend_array {T : Type} {n : Usize} (v : Vec T) (a : Array T n)
    (room : (v.val ++ a.val).length ≤ Usize.max) :
    Vec.extend (IntoIteratorArray T n) v a = ok (Vec.from (v.val ++ a.val) room) := by
  simpa [Vec.extend,core.array.iter.IntoIter.into_iter] using drainArray n a.val v room

/-- For a successful identity clone each source item is appended once. -/
@[step]
theorem Vec.extend_from_slice_spec {T : Type _} (clone : core.clone.Clone T)
    (v : Vec T) (s : Slice T) (copy : ∀ x ∈ s.val, clone.clone x = ok x)
    (room : v.val.length + s.val.length ≤ Usize.max) :
    Vec.extend_from_slice clone v s ⦃ w => w.val = v.val ++ s.val ⦄ := by
  unfold Vec.extend_from_slice
  rw [dite_eq_left room]
  apply WP.spec_bind (List.clone_spec copy)
  rintro a ⟨eq,_⟩
  simp [eq]

theorem Vec.extend_one {T : Type} (v : Vec T) (x : T) :
    Vec.extend (IntoIterator.Blanket (IteratorOnce T)) v ⟨some x⟩ = v.push x := by
  simp only [Vec.extend, IntoIterator.Blanket.into_iter, bind_ok]
  rw [loop.eq_def]
  simp [Vec.extendStep, core.iter.sources.once.Once.next]
  unfold Vec.push
  dsimp only
  split <;> simp
  rw [loop.eq_def]
  simp [Vec.extendStep, core.iter.sources.once.Once.next]

end alloc.vec

open alloc.vec

@[expose, reducible, rust_trait_impl
  "core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, @T>" (keepParams := [true, false])]
def core.iter.traits.collect.ExtendVec (T : Type) : Extend (Vec T) T where
  extend := Vec.extend

@[expose, reducible, rust_trait_impl
  "core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, &'a @T>" (keepParams := [true, false])]
def core.iter.traits.collect.ExtendSharedVec {T : Type} (copy : core.marker.Copy T) : Extend (Vec T) T where
  extend := Vec.extendShared copy

namespace core.iter.traits.iterator

/-- Rust's default partition calls the mutable predicate once per item, then
extends just one side. Use the default extend_one operation via iter::once. -/
@[expose]
def Iterator.partitionStep {I B F T : Type} (it : Iterator I T)
    (ex : Extend B T) (fn : core.ops.function.FnMut F T Bool) (s : I × F × B × B) :
    Result (ControlFlow (I × F × B × B) (B × B)) := do
  let (item, i) ← it.next s.1
  match item with
  | none => ok (.done s.2.2)
  | some x =>
    let (take, f) ← fn.call_mut s.2.1 x
    if take then
      let yes ← ex.extend (IntoIterator.Blanket (IteratorOnce T)) s.2.2.1 ⟨some x⟩
      ok (.cont (i, f, yes, s.2.2.2))
    else
      let no ← ex.extend (IntoIterator.Blanket (IteratorOnce T)) s.2.2.2 ⟨some x⟩
      ok (.cont (i, f, s.2.2.1, no))

@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::partition"]
def Iterator.partition.default {I B F T : Type} (it : Iterator I T)
    (d : core.default.Default B) (ex : Extend B T) (fn : core.ops.function.FnMut F T Bool)
    (i : I) (f : F) : Result (B × B) := do
  let yes ← d.default
  let no ← d.default
  loop (Iterator.partitionStep it ex fn) (i, f, yes, no)

/-- Trait calls through a generic iterator dictionary use dot notation. -/
abbrev Iterator.partition {I B F T : Type} (it : Iterator I T)
    (d : core.default.Default B) (ex : Extend B T) (fn : core.ops.function.FnMut F T Bool) :=
  Iterator.partition.default it d ex fn

private theorem partitionSliceLoop {T F : Type} (fn : core.ops.function.FnMut F T Bool)
    (f : F) (key : T → Bool) (stable : ∀ x, fn.call_mut f x = ok (key x, f))
    (s : Slice T) (i : Nat) (xs : List T) (rest : s.val.drop i = xs)
    (yes no : Vec T) (room : yes.val.length + no.val.length + xs.length ≤ Usize.max) :
    loop (Iterator.partitionStep (IteratorSliceIter T) (ExtendVec T) fn) (⟨s, i⟩, f, yes, no)
      ⦃ a b => a.val = yes.val ++ xs.filter key ∧ b.val = no.val ++ xs.filter (fun x => !key x) ⦄ := by
  let body := Iterator.partitionStep (IteratorSliceIter T) (ExtendVec T) fn
  induction xs generalizing i yes no with
  | nil =>
    have last : s.val.length ≤ i := by simpa using rest
    rw [loop.eq_def]
    simp [Iterator.partitionStep, core.slice.iter.IteratorSliceIter.next, Nat.not_lt.mpr last]
  | cons x xs ih =>
    have lt : i < s.val.length := by
      have h := congrArg List.length rest
      simp at h
      omega
    have atIndex : s.val[i] = x := by
      have h : s.val[i]? = some x := by rw [← List.head?_drop, rest]; rfl
      simpa [lt] using h
    have next : core.slice.iter.IteratorSliceIter.next ⟨s, i⟩ =
        ok (some x, ⟨s, i + 1⟩) := by
      simp [core.slice.iter.IteratorSliceIter.next, lt]
      exact atIndex
    have tail : s.val.drop (i + 1) = xs := by rw [← List.drop_drop, rest]; rfl
    simp only [List.length_cons] at room
    cases h : key x with
    | true =>
      have more : (yes.val ++ [x]).length ≤ Usize.max := by simp; omega
      let yes' := Vec.from (yes.val ++ [x]) more
      have step : body (⟨s, i⟩, f, yes, no) = ok (.cont (⟨s, i + 1⟩, f, yes', no)) := by
        simp [body, Iterator.partitionStep, next, stable, h, Vec.extend_one, pushEq yes x more, yes']
      unfold body at step
      rw [loop.eq_def, step, bind_ok]
      simpa [yes', h] using ih (i + 1) tail yes' no (by simp [yes']; omega)
    | false =>
      have more : (no.val ++ [x]).length ≤ Usize.max := by simp; omega
      let no' := Vec.from (no.val ++ [x]) more
      have step : body (⟨s, i⟩, f, yes, no) = ok (.cont (⟨s, i + 1⟩, f, yes, no')) := by
        simp [body, Iterator.partitionStep, next, stable, h, Vec.extend_one, pushEq no x more, no']
      unfold body at step
      rw [loop.eq_def, step, bind_ok]
      simpa [no', h] using ih (i + 1) tail yes no' (by simp [no']; omega)

/-- A slice iterator with a stable predicate preserves encounter order on
both sides, including when it starts partway through the slice. -/
theorem Iterator.partition_slice {T F : Type} (fn : core.ops.function.FnMut F T Bool)
    (f : F) (key : T → Bool) (stable : ∀ x, fn.call_mut f x = ok (key x, f))
    (s : Slice T) (i : Nat) :
    Iterator.partition.default (IteratorSliceIter T) ⟨ok (Vec.new T)⟩ (ExtendVec T) fn ⟨s, i⟩ f
      ⦃ a b => a.val = (s.val.drop i).filter key ∧
               b.val = (s.val.drop i).filter (fun x => !key x) ⦄ := by
  have bound : (Vec.new T).val.length + (Vec.new T).val.length + (s.val.drop i).length ≤ Usize.max := by
    simp [Vec.new]
    exact s.property.trans (Nat.le_add_right _ _)
  simpa [Iterator.partition.default, Vec.new] using
    partitionSliceLoop fn f key stable s i _ rfl (Vec.new T) (Vec.new T) bound

end core.iter.traits.iterator
end Aeneas.Std
