module
public import Aeneas.Std.Scalar.Core
public import Aeneas.Std.Scalar.Elab
public import Aeneas.Extract
public section

namespace Aeneas.Std

open Result Error ScalarElab

/-!
# Operators of `core::num::Wrapping`

`Wrapping` is a tuple struct with one field, so the extraction erases it: the
operators work directly on the integers. They wrap in every build.
-/

/-- `Add` for `Wrapping`. -/
@[expose] def core.num.wrapping.add {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  ok ⟨x.bv + y.bv⟩

@[step]
theorem core.num.wrapping.add_spec {ty} (x y : UScalar ty) :
    core.num.wrapping.add x y ⦃ z => z.bv = x.bv + y.bv ⦄ := by
  simp [core.num.wrapping.add]

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>>}::add"]
def core.num.wrapping.WrappingU8.add (x y : U8) : Result U8 :=
  core.num.wrapping.add x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>>}::add"]
def core.num.wrapping.WrappingU16.add (x y : U16) : Result U16 :=
  core.num.wrapping.add x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>>}::add"]
def core.num.wrapping.WrappingU32.add (x y : U32) : Result U32 :=
  core.num.wrapping.add x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>>}::add"]
def core.num.wrapping.WrappingU64.add (x y : U64) : Result U64 :=
  core.num.wrapping.add x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>>}::add"]
def core.num.wrapping.WrappingU128.add (x y : U128) : Result U128 :=
  core.num.wrapping.add x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>>}::add"]
def core.num.wrapping.WrappingUsize.add (x y : Usize) : Result Usize :=
  core.num.wrapping.add x y

/-- `Sub` for `Wrapping`. -/
@[expose] def core.num.wrapping.sub {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  ok ⟨x.bv - y.bv⟩

@[step]
theorem core.num.wrapping.sub_spec {ty} (x y : UScalar ty) :
    core.num.wrapping.sub x y ⦃ z => z.bv = x.bv - y.bv ⦄ := by
  simp [core.num.wrapping.sub]

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>>}::sub"]
def core.num.wrapping.WrappingU8.sub (x y : U8) : Result U8 :=
  core.num.wrapping.sub x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>>}::sub"]
def core.num.wrapping.WrappingU16.sub (x y : U16) : Result U16 :=
  core.num.wrapping.sub x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>>}::sub"]
def core.num.wrapping.WrappingU32.sub (x y : U32) : Result U32 :=
  core.num.wrapping.sub x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>>}::sub"]
def core.num.wrapping.WrappingU64.sub (x y : U64) : Result U64 :=
  core.num.wrapping.sub x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>>}::sub"]
def core.num.wrapping.WrappingU128.sub (x y : U128) : Result U128 :=
  core.num.wrapping.sub x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>>}::sub"]
def core.num.wrapping.WrappingUsize.sub (x y : Usize) : Result Usize :=
  core.num.wrapping.sub x y

/-- `Mul` for `Wrapping`. -/
@[expose] def core.num.wrapping.mul {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  ok ⟨x.bv * y.bv⟩

@[step]
theorem core.num.wrapping.mul_spec {ty} (x y : UScalar ty) :
    core.num.wrapping.mul x y ⦃ z => z.bv = x.bv * y.bv ⦄ := by
  simp [core.num.wrapping.mul]

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>>}::mul"]
def core.num.wrapping.WrappingU8.mul (x y : U8) : Result U8 :=
  core.num.wrapping.mul x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>>}::mul"]
def core.num.wrapping.WrappingU16.mul (x y : U16) : Result U16 :=
  core.num.wrapping.mul x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>>}::mul"]
def core.num.wrapping.WrappingU32.mul (x y : U32) : Result U32 :=
  core.num.wrapping.mul x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>>}::mul"]
def core.num.wrapping.WrappingU64.mul (x y : U64) : Result U64 :=
  core.num.wrapping.mul x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>>}::mul"]
def core.num.wrapping.WrappingU128.mul (x y : U128) : Result U128 :=
  core.num.wrapping.mul x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>>}::mul"]
def core.num.wrapping.WrappingUsize.mul (x y : Usize) : Result Usize :=
  core.num.wrapping.mul x y

/-- `BitAnd` for `Wrapping`. -/
@[expose] def core.num.wrapping.bitand {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  ok ⟨x.bv &&& y.bv⟩

@[step]
theorem core.num.wrapping.bitand_spec {ty} (x y : UScalar ty) :
    core.num.wrapping.bitand x y ⦃ z => z.bv = x.bv &&& y.bv ⦄ := by
  simp [core.num.wrapping.bitand]

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>>}::bitand"]
def core.num.wrapping.WrappingU8.bitand (x y : U8) : Result U8 :=
  core.num.wrapping.bitand x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>>}::bitand"]
def core.num.wrapping.WrappingU16.bitand (x y : U16) : Result U16 :=
  core.num.wrapping.bitand x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>>}::bitand"]
def core.num.wrapping.WrappingU32.bitand (x y : U32) : Result U32 :=
  core.num.wrapping.bitand x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>>}::bitand"]
def core.num.wrapping.WrappingU64.bitand (x y : U64) : Result U64 :=
  core.num.wrapping.bitand x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>>}::bitand"]
def core.num.wrapping.WrappingU128.bitand (x y : U128) : Result U128 :=
  core.num.wrapping.bitand x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>>}::bitand"]
def core.num.wrapping.WrappingUsize.bitand (x y : Usize) : Result Usize :=
  core.num.wrapping.bitand x y

/-- `BitOr` for `Wrapping`. -/
@[expose] def core.num.wrapping.bitor {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  ok ⟨x.bv ||| y.bv⟩

@[step]
theorem core.num.wrapping.bitor_spec {ty} (x y : UScalar ty) :
    core.num.wrapping.bitor x y ⦃ z => z.bv = x.bv ||| y.bv ⦄ := by
  simp [core.num.wrapping.bitor]

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>>}::bitor"]
def core.num.wrapping.WrappingU8.bitor (x y : U8) : Result U8 :=
  core.num.wrapping.bitor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>>}::bitor"]
def core.num.wrapping.WrappingU16.bitor (x y : U16) : Result U16 :=
  core.num.wrapping.bitor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>>}::bitor"]
def core.num.wrapping.WrappingU32.bitor (x y : U32) : Result U32 :=
  core.num.wrapping.bitor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>>}::bitor"]
def core.num.wrapping.WrappingU64.bitor (x y : U64) : Result U64 :=
  core.num.wrapping.bitor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>>}::bitor"]
def core.num.wrapping.WrappingU128.bitor (x y : U128) : Result U128 :=
  core.num.wrapping.bitor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>>}::bitor"]
def core.num.wrapping.WrappingUsize.bitor (x y : Usize) : Result Usize :=
  core.num.wrapping.bitor x y

/-- `BitXor` for `Wrapping`. -/
@[expose] def core.num.wrapping.bitxor {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  ok ⟨x.bv ^^^ y.bv⟩

@[step]
theorem core.num.wrapping.bitxor_spec {ty} (x y : UScalar ty) :
    core.num.wrapping.bitxor x y ⦃ z => z.bv = x.bv ^^^ y.bv ⦄ := by
  simp [core.num.wrapping.bitxor]

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>, core::num::wrapping::Wrapping<u8>>}::bitxor"]
def core.num.wrapping.WrappingU8.bitxor (x y : U8) : Result U8 :=
  core.num.wrapping.bitxor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>, core::num::wrapping::Wrapping<u16>>}::bitxor"]
def core.num.wrapping.WrappingU16.bitxor (x y : U16) : Result U16 :=
  core.num.wrapping.bitxor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>, core::num::wrapping::Wrapping<u32>>}::bitxor"]
def core.num.wrapping.WrappingU32.bitxor (x y : U32) : Result U32 :=
  core.num.wrapping.bitxor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>, core::num::wrapping::Wrapping<u64>>}::bitxor"]
def core.num.wrapping.WrappingU64.bitxor (x y : U64) : Result U64 :=
  core.num.wrapping.bitxor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>, core::num::wrapping::Wrapping<u128>>}::bitxor"]
def core.num.wrapping.WrappingU128.bitxor (x y : U128) : Result U128 :=
  core.num.wrapping.bitxor x y

@[expose, reducible, rust_fun "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>, core::num::wrapping::Wrapping<usize>>}::bitxor"]
def core.num.wrapping.WrappingUsize.bitxor (x y : Usize) : Result Usize :=
  core.num.wrapping.bitxor x y

end Aeneas.Std
