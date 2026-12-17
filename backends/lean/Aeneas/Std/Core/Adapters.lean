module
public import Aeneas.Std.Core.Cmp
public import Aeneas.Std.Core.Ops
public import Aeneas.Std.Core.Result
public import Aeneas.Std.Scalar.CoreConvertNum
public section

namespace Aeneas.Std
open Result

-- Shared references erase to their referent. Neither operation calls Clone.
@[expose, simp, rust_fun "core::option::{core::option::Option<@T>}::as_ref"]
def core.option.Option.as_ref {T : Type _} (x : Option T) : Result (Option T) :=
  ok x

@[expose, simp, rust_fun "core::option::{core::option::Option<&'a @T>}::copied"]
def core.option.Option.copied {T : Type _} (_ : core.marker.Copy T)
    (x : Option T) : Result (Option T) := ok x

-- Delegate to the Rust implementation, including any failure it returns.
@[expose, simp, rust_fun
  "core::option::{core::cmp::PartialEq<core::option::Option<@T>, core::option::Option<@T>>}::eq"]
def core.option.PartialEqOption.eq {T : Type _} (inst : core.cmp.PartialEq T T)
    (x y : Option T) : Result Bool :=
  match x, y with
  | some a, some b => inst.eq a b
  | none, none => ok true
  | _, _ => ok false

@[expose, reducible, rust_trait_impl
  "core::cmp::PartialEq<core::option::Option<@T>, core::option::Option<@T>>"]
def core.cmp.PartialEqOption {T : Type _} (inst : core.cmp.PartialEq T T) :
    core.cmp.PartialEq (Option T) (Option T) where
  eq := core.option.PartialEqOption.eq inst

@[expose, simp, rust_fun
  "core::option::{core::ops::try_trait::Try<core::option::Option<@T>>}::branch"]
def core.option.Try.branch {T : Type _} (x : Option T) :
    Result (core.ops.control_flow.ControlFlow (Option Never) T) :=
  match x with
  | some v => ok (.Continue v)
  | none => ok (.Break none)

@[expose, simp, rust_fun
  "core::option::{core::ops::try_trait::FromResidual<core::option::Option<@T>, core::option::Option<!>>}::from_residual"]
def core.option.FromResidual.from_residual (T : Type _) (r : Option Never) :
    Result (Option T) :=
  match r with
  | none => ok none
  | some v => nomatch v

@[expose, simp, rust_fun "core::result::{core::result::Result<@T, @E>}::ok"]
def core.result.Result.ok {T E : Type _} (r : core.result.Result T E) :
    Std.Result (Option T) :=
  match r with
  | .Ok x => .ok (some x)
  | .Err _ => .ok none

@[expose, rust_fun
  "core::convert::num::ptr_try_from_impls::{core::convert::TryFrom<usize, u64, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.ptr_try_from_impls.TryFromUsizeU64.try_from (i : U64) :
    Result (core.result.Result Usize core.num.error.TryFromIntError) :=
  core.num.tryFromUScalar .Usize i

@[step]
theorem core.convert.num.ptr_try_from_impls.TryFromUsizeU64.try_from.step_spec (i : U64) :
    core.convert.num.ptr_try_from_impls.TryFromUsizeU64.try_from i
    ⦃ (r : core.result.Result Usize core.num.error.TryFromIntError) =>
      (i.val ≤ Usize.max → ∃ x : Usize, r = .Ok x ∧ x.val = i.val) ∧
      (Usize.max < i.val → r = .Err ()) ⦄ := by
  unfold core.convert.num.ptr_try_from_impls.TryFromUsizeU64.try_from core.num.tryFromUScalar
  split <;> rename_i hb <;> simp only [WP.spec_ok]
  · refine ⟨fun _ => ⟨_, rfl, ?_⟩, fun _ => by scalar_tac⟩
    have h := UScalar.cast_inBounds_spec (src_ty := .U64) (tgt_ty := .Usize) i (by scalar_tac)
    simp only [lift, WP.spec_ok] at h
    exact h
  · exact ⟨fun _ => by scalar_tac, fun _ => trivial⟩

-- Calling through &F uses Fn::call, preserving the caller's closure.
@[expose, simp, rust_fun
  "core::ops::function::impls::{core::ops::function::FnOnce<&'a @F, @A, @O>}::call_once"]
def core.ops.function.FnOnceShared.call_once {A F O : Type _}
    (inst : core.ops.function.Fn F A O) (f : F) (x : A) : Result O :=
  inst.call f x

@[expose, reducible, rust_trait_impl "core::ops::function::FnOnce<&'a @F, @A, @O>"]
def core.ops.function.FnOnceShared {A F O : Type _} (inst : core.ops.function.Fn F A O) :
    core.ops.function.FnOnce F A O where
  call_once := core.ops.function.FnOnceShared.call_once inst

@[expose, simp, rust_fun
  "core::ops::function::impls::{core::ops::function::FnMut<&'a @F, @A, @O>}::call_mut"]
def core.ops.function.FnMutShared.call_mut {A F O : Type _}
    (inst : core.ops.function.Fn F A O) (f : F) (x : A) : Result (O × F) := do
  let y ← inst.call f x
  ok (y, f)

@[expose, reducible, rust_trait_impl "core::ops::function::FnMut<&'a @F, @A, @O>"]
def core.ops.function.FnMutShared {A F O : Type _} (inst : core.ops.function.Fn F A O) :
    core.ops.function.FnMut F A O where
  FnOnceInst := core.ops.function.FnOnceShared inst
  call_mut := core.ops.function.FnMutShared.call_mut inst

@[expose, simp, rust_fun
  "core::ops::function::impls::{core::ops::function::Fn<&'a @F, @A, @O>}::call"]
def core.ops.function.FnShared.call {A F O : Type _}
    (inst : core.ops.function.Fn F A O) (f : F) (x : A) : Result O :=
  inst.call f x

@[expose, reducible, rust_trait_impl "core::ops::function::Fn<&'a @F, @A, @O>"]
def core.ops.function.FnShared {A F O : Type _} (inst : core.ops.function.Fn F A O) :
    core.ops.function.Fn F A O where
  FnMutInst := core.ops.function.FnMutShared inst
  call := core.ops.function.FnShared.call inst

end Aeneas.Std
