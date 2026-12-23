module
public import Lean
public meta import Aeneas.Extract.Extract
public import Aeneas.Std.Primitives
public section

namespace Aeneas

namespace Std

open Result

@[rust_trait "core::ops::index::Index"]
structure core.ops.index.Index (Self Idx Output : Type _) where
  index : Self → Idx → Result Output

@[rust_trait "core::ops::index::IndexMut" (parentClauses := ["indexInst"])]
structure core.ops.index.IndexMut (Self Idx Output : Type _) where
  indexInst : Index Self Idx Output
  index_mut : Self → Idx → Result (Output × (Output → Self))

@[rust_trait "core::ops::deref::Deref"]
structure core.ops.deref.Deref (Self Target : Type _) where
  deref : Self → Result Target

@[rust_trait "core::ops::deref::DerefMut" (parentClauses := ["derefInst"])]
structure core.ops.deref.DerefMut (Self Target : Type _) where
  derefInst : Deref Self Target
  deref_mut : Self → Result (Target × (Target → Self))

@[rust_trait "core::ops::bit::BitAnd"]
structure core.ops.bit.BitAnd (Self : Type _) (Rhs : Type _) (Self_Output : Type _) where
  bitand : Self → Rhs → Result Self_Output

@[rust_trait "core::ops::drop::Drop"]
structure core.ops.drop.Drop (Self : Type _) where
  drop : Self → Result Self

@[expose, rust_fun "core::ops::drop::Drop::drop"]
def core.ops.drop.Drop.drop.default {Self : Type _}
    (DropInst : core.ops.drop.Drop Self) : Self → Result Self :=
  fun s => DropInst.drop s

@[rust_trait "core::ops::function::FnOnce"]
structure core.ops.function.FnOnce (Self : Type u) (Args : Type v) (Output : Type w) where
  call_once : Self → Args → Result Output

@[rust_trait "core::ops::function::FnMut" (parentClauses := ["FnOnceInst"])]
structure core.ops.function.FnMut (Self : Type u) (Args : Type v) (Output : Type w) where
  FnOnceInst : core.ops.function.FnOnce Self Args Output
  call_mut : Self → Args → Result (Output × Self)

/-! ## Closures which capture mutable borrows

The translation of such a closure returns one backward function per captured
region, after the output and the updated state. The records above do not have
them: the updated state already contains the current values behind the borrows.
We use the functions below to build the records. Tuples are nested to the right,
so that `B` stands for all the backward functions at once. The translation erases
an output of type `Unit`: some of the functions restore it. -/

@[expose]
def core.ops.function.FnOnce.dropBack {F A O B : Type _}
    (call : F → A → Result (O × B)) (f : F) (a : A) : Result O := do
  let (o, _) ← call f a
  ok o

@[expose]
def core.ops.function.FnOnce.dropBackUnit {F A B : Type _}
    (call : F → A → Result B) (f : F) (a : A) : Result Unit := do
  let _ ← call f a
  ok ()

@[expose]
def core.ops.function.FnMut.dropBack {F A O B : Type _}
    (call : F → A → Result (O × F × B)) (f : F) (a : A) : Result (O × F) := do
  let (o, f, _) ← call f a
  ok (o, f)

@[expose]
def core.ops.function.FnMut.dropBackUnit {F A B : Type _}
    (call : F → A → Result (F × B)) (f : F) (a : A) : Result (Unit × F) := do
  let (f, _) ← call f a
  ok ((), f)

@[expose]
def core.ops.function.FnMut.restoreUnit {F A : Type _}
    (call : F → A → Result F) (f : F) (a : A) : Result (Unit × F) := do
  let f ← call f a
  ok ((), f)

/-- A closure over two mutable references returns their new values with its
    output. In the trait its own state comes last; the translation can also have
    it there, after the updates. -/
@[expose]
def core.ops.function.FnMut.updatesFirst {F A O X Y : Type _}
    (call : F → A → Result (O × X × Y × F)) (f : F) (a : A) : Result ((O × X × Y) × F) := do
  let (o, x, y, f) ← call f a
  ok ((o, x, y), f)

/-- The same when the translation returns the state before the updates. -/
@[expose]
def core.ops.function.FnMut.stateFirst {F A O X Y : Type _}
    (call : F → A → Result (O × F × X × Y)) (f : F) (a : A) : Result ((O × X × Y) × F) := do
  let (o, f, x, y) ← call f a
  ok ((o, x, y), f)

@[rust_trait "core::ops::function::Fn" (parentClauses := ["FnMutInst"])]
structure core.ops.function.Fn (Self : Type u) (Args : Type v) (Output : Type w) where
  FnMutInst : core.ops.function.FnMut Self Args Output
  call : Self → Args → Result Output

/-! The implementations of the closure traits by the `dyn` types -/

@[simp]
def core.ops.function.FnOnce.dyn (Args : Type v) (Output : Type w) :
  core.ops.function.FnOnce (Dyn (fun (Self : Type u) => core.ops.function.FnOnce Self Args Output))
    Args Output := {
  call_once f x := f.inst.call_once f.value x
}

/-- The implementation of `FnOnce` by a `dyn FnMut` -/
@[simp]
def core.ops.function.FnMut.dynOnce (Args : Type v) (Output : Type w) :
  core.ops.function.FnOnce (Dyn (fun (Self : Type u) => core.ops.function.FnMut Self Args Output))
    Args Output := {
  call_once f x := f.inst.FnOnceInst.call_once f.value x
}

@[simp]
def core.ops.function.FnMut.dyn (Args : Type v) (Output : Type w) :
  core.ops.function.FnMut (Dyn (fun (Self : Type u) => core.ops.function.FnMut Self Args Output))
    Args Output := {
  FnOnceInst := core.ops.function.FnMut.dynOnce Args Output
  call_mut f x := bind (f.inst.call_mut f.value x) fun (y, v) => ok (y, { f with value := v })
}

@[simp]
def core.ops.function.Fn.dyn (Args : Type v) (Output : Type w) :
  core.ops.function.Fn (Dyn (fun (Self : Type u) => core.ops.function.Fn Self Args Output))
    Args Output := {
  FnMutInst := {
    FnOnceInst := {
      call_once f x := f.inst.FnMutInst.FnOnceInst.call_once f.value x
    }
    call_mut f x :=
      bind (f.inst.FnMutInst.call_mut f.value x) fun (y, v) => ok (y, { f with value := v })
  }
  call f x := f.inst.call f.value x
}

def BuiltinFnOnce (Inputs : Type u) (Outputs : Type v) : core.ops.function.FnOnce (Inputs → Result Outputs) Inputs Outputs := {
  call_once f x := f x
}

def BuiltinFnMut (Inputs : Type u) (Outputs : Type v) : core.ops.function.FnMut (Inputs → Result Outputs) Inputs Outputs := {
  FnOnceInst := BuiltinFnOnce Inputs Outputs
  call_mut f x := do
    bind (f x) λ v =>
    ok (v, f)
}

def BuiltinFn (Inputs : Type u) (Outputs : Type v) : core.ops.function.Fn (Inputs → Result Outputs) Inputs Outputs := {
  FnMutInst := BuiltinFnMut Inputs Outputs
  call f x := f x
}

@[rust_trait "core::ops::try_trait::FromResidual"]
structure core.ops.try_trait.FromResidual (Self : Type u) (R : Type v) where
  from_residual : R → Result Self

@[rust_type "core::ops::control_flow::ControlFlow"]
inductive core.ops.control_flow.ControlFlow (B : Type _) (C : Type _) where
| Continue : C → core.ops.control_flow.ControlFlow B C
| Break : B → core.ops.control_flow.ControlFlow B C

@[rust_trait "core::ops::try_trait::Try" (parentClauses := ["FromResidualInst"])]
structure core.ops.try_trait.Try (Self Output Residual : Type _) where
  FromResidualInst : core.ops.try_trait.FromResidual Self Residual
  from_output : Output → Result Self
  branch : Self → Result (core.ops.control_flow.ControlFlow Residual Output)

@[rust_trait "core::ops::try_trait::Residual" (parentClauses := ["TryInst"])]
structure core.ops.try_trait.Residual (Self O TryType: Type _) where
  TryInst : core.ops.try_trait.Try TryType O Self

namespace Std

namespace Aeneas
