module
public import Aeneas.Std.Core.Ops
public import Aeneas.Std.Cow
@[expose] public section

/-!
# Model of `core::cell::LazyCell`

The cell runs its closure at the first read, and keeps the result. The translation of a closure
is a function of its captures: it gives the same value, or fails in the same way, whenever it runs. So
the model keeps the captures and runs the closure at every read. A closure that changes a captured
variable can't be put into the cell: its captures would have to be given back when the borrow ends,
and `new` has no backward function.
-/

namespace Aeneas.Std

open Result WP

@[rust_type "core::cell::lazy::LazyCell"]
structure core.cell.lazy.LazyCell (T : Type _) (F : Type _) where
  init : F

@[rust_fun "core::cell::lazy::{core::cell::lazy::LazyCell<@T, @F>}::new"]
def core.cell.lazy.LazyCell.new {T F : Type _} (_ : core.ops.function.FnOnce F Unit T) (f : F) :
    Result (core.cell.lazy.LazyCell T F) :=
  ok ⟨f⟩

@[rust_fun
  "core::cell::lazy::{core::ops::deref::Deref<core::cell::lazy::LazyCell<@T, @F>, @T>}::deref"]
def core.cell.lazy.LazyCell.Insts.CoreOpsDerefDeref.deref {T F : Type _}
    (inst : core.ops.function.FnOnce F Unit T) (cell : core.cell.lazy.LazyCell T F) : Result T :=
  inst.call_once cell.init ()

@[reducible, rust_trait_impl
  "core::ops::deref::Deref<core::cell::lazy::LazyCell<@T, @F>, @T>"]
def core.cell.lazy.LazyCell.Insts.CoreOpsDerefDeref {T F : Type _}
    (inst : core.ops.function.FnOnce F Unit T) :
    core.ops.deref.Deref (core.cell.lazy.LazyCell T F) T := {
  deref := core.cell.lazy.LazyCell.Insts.CoreOpsDerefDeref.deref inst
}

@[step]
theorem core.cell.lazy.LazyCell.new_spec {T F : Type _} (inst : core.ops.function.FnOnce F Unit T)
    (f : F) : core.cell.lazy.LazyCell.new inst f ⦃ cell => cell.init = f ⦄ := by
  simp [core.cell.lazy.LazyCell.new]

@[step]
theorem core.cell.lazy.LazyCell.deref_spec {T F : Type _}
    (inst : core.ops.function.FnOnce F Unit T) (cell : core.cell.lazy.LazyCell T F) (P : T → Prop)
    (run : inst.call_once cell.init () ⦃ x => P x ⦄) :
    core.cell.lazy.LazyCell.Insts.CoreOpsDerefDeref.deref inst cell ⦃ x => P x ⦄ := run

end Aeneas.Std
