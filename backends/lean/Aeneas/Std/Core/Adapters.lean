module
public import Aeneas.Std.Core.Cmp
public import Aeneas.Std.Core.Convert
public import Aeneas.Std.Core.Ops
public import Aeneas.Std.Core.Result
public import Aeneas.Std.Scalar.CoreConvertNum
public import Aeneas.Std.Scalar.Bitwise
public section

namespace Aeneas.Std
open Result

@[expose, rust_fun "core::num::{u8}::to_ascii_lowercase"]
def core.num.U8.to_ascii_lowercase (c : U8) : Result U8 :=
  ok ⟨if c.bv > 64#8 && c.bv < 91#8 then c.bv ||| 32#8 else c.bv⟩

set_option maxRecDepth 2048 in
@[step]
theorem core.num.U8.to_ascii_lowercase.spec (c : U8) :
    core.num.U8.to_ascii_lowercase c ⦃ x =>
      x.bv = if 65#8 ≤ c.bv ∧ c.bv ≤ 90#8 then c.bv + 32#8 else c.bv ⦄ := by
  simp only [core.num.U8.to_ascii_lowercase, WP.spec_ok]
  generalize c.bv = x
  have check : ∀ v : Fin 256, let b := BitVec.ofFin v
      (if b > 64#8 && b < 91#8 then b ||| 32#8 else b) =
      (if 65#8 ≤ b ∧ b ≤ 90#8 then b + 32#8 else b) := by decide +kernel
  exact check x.toFin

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

@[expose, rust_fun
  "core::convert::num::{core::convert::TryFrom<u32, u64, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.TryFromU32U64.try_from (i : U64) :
    Result (core.result.Result U32 core.num.error.TryFromIntError) :=
  core.num.tryFromUScalar .U32 i

@[expose, rust_fun
  "core::convert::num::{core::convert::TryFrom<u16, u32, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.TryFromU16U32.try_from (i : U32) :
    Result (core.result.Result U16 core.num.error.TryFromIntError) :=
  core.num.tryFromUScalar .U16 i

@[expose, reducible, rust_trait_impl
  "core::convert::TryFrom<u16, u32, core::num::error::TryFromIntError>"]
def core.convert.num.TryFromU16U32 :
    core.convert.TryFrom U16 U32 core.num.error.TryFromIntError where
  try_from := core.convert.num.TryFromU16U32.try_from

@[step]
theorem core.convert.num.TryFromU16U32.try_from.step_spec (i : U32) :
    core.convert.num.TryFromU16U32.try_from i
    ⦃ (r : core.result.Result U16 core.num.error.TryFromIntError) =>
      (i.val ≤ U16.max → ∃ x : U16, r = .Ok x ∧ x.val = i.val) ∧
      (U16.max < i.val → r = .Err ()) ⦄ := by
  unfold core.convert.num.TryFromU16U32.try_from core.num.tryFromUScalar
  split <;> rename_i hb <;> simp only [WP.spec_ok]
  · refine ⟨fun _ => ⟨_, rfl, ?_⟩, fun _ => by scalar_tac⟩
    have h := UScalar.cast_inBounds_spec (src_ty := .U32) (tgt_ty := .U16) i (by scalar_tac)
    simp only [lift, WP.spec_ok] at h
    exact h
  · exact ⟨fun _ => by scalar_tac, fun _ => trivial⟩

@[step]
theorem core.convert.num.TryFromU32U64.try_from.step_spec (i : U64) :
    core.convert.num.TryFromU32U64.try_from i
    ⦃ (r : core.result.Result U32 core.num.error.TryFromIntError) =>
      (i.val ≤ U32.max → ∃ x : U32, r = .Ok x ∧ x.val = i.val) ∧
      (U32.max < i.val → r = .Err ()) ⦄ := by
  unfold core.convert.num.TryFromU32U64.try_from core.num.tryFromUScalar
  split <;> rename_i hb <;> simp only [WP.spec_ok]
  · refine ⟨fun _ => ⟨_, rfl, ?_⟩, fun _ => by scalar_tac⟩
    have h := UScalar.cast_inBounds_spec (src_ty := .U64) (tgt_ty := .U32) i (by scalar_tac)
    simp only [lift, WP.spec_ok] at h
    exact h
  · refine ⟨fun _ => by scalar_tac, fun _ => trivial⟩

@[expose, rust_fun "core::convert::num::{core::convert::From<i64, u32>}::from"
  (canFail := false)]
def core.convert.num.FromI64U32.from (n : U32) : I64 :=
  I64.ofIntCore n.val (by
    change -2^63 ≤ (n.val : Int) ∧ (n.val : Int) < 2^63
    have h : n.val < 2^32 := n.bv.isLt
    omega)

@[simp, step_simps]
theorem core.convert.num.FromI64U32.from_val_eq (n : U32) :
    (core.convert.num.FromI64U32.from n).val = (n.val : Int) :=
  I64.ofInt_val_eq _

@[expose, reducible, rust_trait_impl "core::convert::From<i64, u32>"]
def core.convert.num.FromI64U32 : core.convert.From I64 U32 where
  «from» n := ok (core.convert.num.FromI64U32.from n)

@[expose, rust_fun "core::convert::num::{core::convert::From<i64, u16>}::from"]
def core.convert.num.FromI64U16.from (n : U16) : Result I64 := ok (UScalar.hcast .I64 n)

@[expose, rust_fun "core::convert::num::{core::convert::From<i128, u16>}::from"]
def core.convert.num.FromI128U16.from (n : U16) : Result I128 := ok (UScalar.hcast .I128 n)

/-- `None` precedes every `Some`. Two payloads use their own comparison,
which may fail or return an incomparable pair. -/
@[expose, rust_fun
  "core::option::{core::cmp::PartialOrd<core::option::Option<@T>, core::option::Option<@T>>}::partial_cmp"]
def core.option.PartialOrdOption.partial_cmp {T : Type _} (inst : core.cmp.PartialOrd T T)
    (x y : Option T) : Result (Option Ordering) :=
  match x, y with
  | none, none => ok (some .eq)
  | none, some _ => ok (some .lt)
  | some _, none => ok (some .gt)
  | some a, some b => inst.partial_cmp a b

@[expose, reducible, rust_trait_impl
  "core::cmp::PartialOrd<core::option::Option<@T>, core::option::Option<@T>>"]
def core.cmp.PartialOrdOption {T : Type _} (inst : core.cmp.PartialOrd T T) :
    core.cmp.PartialOrd (Option T) (Option T) where
  partialEqInst := core.cmp.PartialEqOption inst.partialEqInst
  partial_cmp := core.option.PartialOrdOption.partial_cmp inst

@[expose, rust_fun "core::option::{core::option::Option<@T>}::replace"]
def core.option.Option.replace {T : Type _} (old : Option T) (value : T) :
    Result (Option T × Option T) := ok (old, some value)

@[step]
theorem core.option.Option.replace_spec {T : Type _} (old : Option T) (value : T) :
    core.option.Option.replace old value ⦃ previous current =>
      previous = old ∧ current = some value ⦄ := by
  simp [core.option.Option.replace]

/-- Every u32 fits on the 32-bit and 64-bit targets modeled by Aeneas. -/
@[expose, rust_fun
  "core::convert::num::ptr_try_from_impls::{core::convert::TryFrom<usize, u32, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.ptr_try_from_impls.TryFromUsizeU32.try_from (i : U32) :
    Result (core.result.Result Usize core.num.error.TryFromIntError) :=
  ok (.Ok (Usize.ofNatCore i.val (by scalar_tac)))

@[step]
theorem core.convert.num.ptr_try_from_impls.TryFromUsizeU32.try_from.step_spec (i : U32) :
    core.convert.num.ptr_try_from_impls.TryFromUsizeU32.try_from i
      ⦃ r => ∃ x : Usize, r = .Ok x ∧ x.val = i.val ⦄ := by
  simp [core.convert.num.ptr_try_from_impls.TryFromUsizeU32.try_from]

/-- Rust forwards a borrowed left operand by copying the byte. -/
@[expose, rust_fun "core::ops::bit::{core::ops::bit::BitAnd<&'0 u8, u8, u8>}::bitand"]
def core.ops.bit.BitAndSharedU8.bitand (x y : U8) : Result U8 :=
  ok (x &&& y)

@[expose, reducible, rust_trait_impl "core::ops::bit::BitAnd<&'0 u8, u8, u8>"]
def core.ops.bit.BitAndSharedU8 : core.ops.bit.BitAnd U8 U8 U8 where
  bitand := core.ops.bit.BitAndSharedU8.bitand

@[step]
theorem core.ops.bit.BitAndSharedU8.spec (x y : U8) :
    core.ops.bit.BitAndSharedU8.bitand x y ⦃ z => z.val = x.val &&& y.val ⦄ := by
  simp [core.ops.bit.BitAndSharedU8.bitand]

@[expose, rust_fun "core::ops::bit::{core::ops::bit::BitAnd<&'0 u32, u32, u32>}::bitand"]
def core.ops.bit.BitAndSharedU32.bitand (x y : U32) : Result U32 :=
  ok (x &&& y)

@[expose, reducible, rust_trait_impl "core::ops::bit::BitAnd<&'0 u32, u32, u32>"]
def core.ops.bit.BitAndSharedU32 : core.ops.bit.BitAnd U32 U32 U32 where
  bitand := core.ops.bit.BitAndSharedU32.bitand

@[step]
theorem core.ops.bit.BitAndSharedU32.spec (x y : U32) :
    core.ops.bit.BitAndSharedU32.bitand x y ⦃ z => z.val = x.val &&& y.val ⦄ := by
  simp [core.ops.bit.BitAndSharedU32.bitand]

end Aeneas.Std
