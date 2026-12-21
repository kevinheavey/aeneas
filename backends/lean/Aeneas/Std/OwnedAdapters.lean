module
public import Aeneas.Std.StringBorrow
public import Aeneas.Std.Core.Ops
public import Aeneas.Std.SliceIter
public section

namespace Aeneas.Std
open Result

/-! The string model observes contents. It does not record capacity or
allocation identity. Dereferencing exposes exactly the borrowed UTF-8 view. -/
@[expose, rust_fun "alloc::string::{core::clone::Clone<alloc::string::String>}::clone"]
def alloc.string.String.Insts.CoreCloneClone.clone (s : String) : Result String := ok s

@[expose, rust_fun "alloc::string::{core::clone::Clone<alloc::string::String>}::clone_from"]
def alloc.string.String.Insts.CoreCloneClone.clone_from (_dst src : String) : Result String :=
  ok src

@[expose, reducible, rust_trait_impl "core::clone::Clone<alloc::string::String>"]
def alloc.string.String.Insts.CoreCloneClone : core.clone.Clone String :=
  ⟨CoreCloneClone.clone, CoreCloneClone.clone_from⟩

@[step]
theorem alloc.string.String.Insts.CoreCloneClone.clone.spec (s : String) :
    clone s ⦃ x => x = s ⦄ := by simp [clone]

@[step]
theorem alloc.string.String.Insts.CoreCloneClone.clone_from.spec (dst src : String) :
    clone_from dst src ⦃ x => x = src ⦄ := by simp [clone_from]

@[expose, rust_fun "alloc::string::{core::ops::deref::Deref<alloc::string::String, str>}::deref"]
def alloc.string.String.Insts.CoreOpsDerefDerefStr.deref (s : String) : Result Str :=
  CoreBorrowBorrowStr.borrow s

@[expose, reducible, rust_trait_impl "core::ops::deref::Deref<alloc::string::String, str>"]
def alloc.string.String.Insts.CoreOpsDerefDerefStr : core.ops.deref.Deref String Str :=
  ⟨CoreOpsDerefDerefStr.deref⟩

/-- `for x in &mut vec` borrows the whole slice. The backward function
returns all the writes in the final iterator, including on early exits. -/
@[expose, rust_fun
  "alloc::vec::{core::iter::traits::collect::IntoIterator<&'a mut alloc::vec::Vec<@T>, &'a mut @T, core::slice::iter::IterMut<'a, @T>>}::into_iter"
  (keepParams := [true, false])]
def alloc.vec.IntoIteratorMutVec.into_iter {T : Type _} (v : alloc.vec.Vec T) :
    Result (core.slice.iter.IterMut T × (core.slice.iter.IterMut T → alloc.vec.Vec T)) :=
  ok (⟨v.slice, 0⟩, fun it => ⟨it.slice⟩)

@[step]
theorem alloc.vec.IntoIteratorMutVec.into_iter.spec {T : Type _} (v : alloc.vec.Vec T) :
    into_iter v ⦃ p => p.1.slice = v.slice ∧ p.1.i = 0 ∧ ∀ it, (p.2 it).slice = it.slice ⦄ := by
  simp [into_iter]

end Aeneas.Std
