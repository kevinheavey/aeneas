module
public import Aeneas.Std.Scalar.SaturatingOps
public section

namespace Aeneas.Std

/-- Clamp the mathematical product before conversion. Testing the wrapped
product would miss, for example, an exact multiple of the modulus. -/
@[expose]
def UScalar.saturating_mul {ty : UScalarTy} (x y : UScalar ty) : UScalar ty :=
  UScalar.ofNatCore (Min.min (UScalar.max ty) (x.val * y.val)) (by
    rw [UScalar.max]
    have : 0 < 2 ^ ty.numBits := Nat.pow_pos (by decide)
    omega)

@[simp, step_pure UScalar.saturating_mul x y]
theorem UScalar.saturating_mul_val_eq {ty : UScalarTy} (x y : UScalar ty) :
    (x.saturating_mul y).val = Min.min (UScalar.max ty) (x.val * y.val) := by
  apply UScalar.ofNatCore_val_eq

/-- Clip to the asymmetric signed range, including `MIN * -1 = MAX`. -/
@[expose]
def IScalar.saturating_mul {ty : IScalarTy} (x y : IScalar ty) : IScalar ty :=
  IScalar.ofIntCore (Max.max (IScalar.min ty) (Min.min (IScalar.max ty) (x.val * y.val))) (by
    have := IScalar.min_le_max ty
    rw [IScalar.min, IScalar.max] at *
    omega)

@[simp, step_pure IScalar.saturating_mul x y]
theorem IScalar.saturating_mul_val_eq {ty : IScalarTy} (x y : IScalar ty) :
    (x.saturating_mul y).val = Max.max (IScalar.min ty) (Min.min (IScalar.max ty) (x.val * y.val)) := by
  apply IScalar.ofInt_val_eq

@[expose, step_pure_def, rust_fun "core::num::{u8}::saturating_mul" -canFail]
def U8.saturating_mul (x y : U8) : U8 := UScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{u16}::saturating_mul" -canFail]
def U16.saturating_mul (x y : U16) : U16 := UScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{u32}::saturating_mul" -canFail]
def U32.saturating_mul (x y : U32) : U32 := UScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{u64}::saturating_mul" -canFail]
def U64.saturating_mul (x y : U64) : U64 := UScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{u128}::saturating_mul" -canFail]
def U128.saturating_mul (x y : U128) : U128 := UScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{usize}::saturating_mul" -canFail]
def Usize.saturating_mul (x y : Usize) : Usize := UScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{i8}::saturating_mul" -canFail]
def I8.saturating_mul (x y : I8) : I8 := IScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{i16}::saturating_mul" -canFail]
def I16.saturating_mul (x y : I16) : I16 := IScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{i32}::saturating_mul" -canFail]
def I32.saturating_mul (x y : I32) : I32 := IScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{i64}::saturating_mul" -canFail]
def I64.saturating_mul (x y : I64) : I64 := IScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{i128}::saturating_mul" -canFail]
def I128.saturating_mul (x y : I128) : I128 := IScalar.saturating_mul x y

@[expose, step_pure_def, rust_fun "core::num::{isize}::saturating_mul" -canFail]
def Isize.saturating_mul (x y : Isize) : Isize := IScalar.saturating_mul x y

end Aeneas.Std
