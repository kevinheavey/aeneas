module
public import Aeneas.Std.Scalar.WrappingOps.Add
public section

namespace Aeneas.Std

/-- Add a signed displacement to an unsigned base modulo the width
of the base. Rust's wrappers use equal-width operands. -/
@[expose]
def UScalar.wrapping_add_signed {u : UScalarTy} {i : IScalarTy}
    (base : UScalar u) (delta : IScalar i) : UScalar u :=
  ⟨BitVec.ofInt _ (base.val + delta.val)⟩

@[simp, bvify]
theorem UScalar.wrapping_add_signed_bv_eq {u : UScalarTy} {i : IScalarTy}
    (base : UScalar u) (delta : IScalar i) :
    (UScalar.wrapping_add_signed base delta).bv =
      base.bv + delta.bv.signExtend u.numBits := by
  simp only [UScalar.wrapping_add_signed, UScalar.val, IScalar.val,
    BitVec.ofInt_add, BitVec.ofInt_natCast, BitVec.ofNat_toNat, BitVec.setWidth_eq]
  rfl

@[simp, step_pure UScalar.wrapping_add_signed base delta]
theorem UScalar.wrapping_add_signed_val_eq {u : UScalarTy} {i : IScalarTy}
    (base : UScalar u) (delta : IScalar i) :
    (UScalar.wrapping_add_signed base delta).val =
      (((base.val : Int) + delta.val) % ↑(UScalar.size u)).toNat := by
  simp only [UScalar.wrapping_add_signed, UScalar.val, BitVec.toNat_ofInt, UScalar.size_def]

@[expose, step_pure_def, rust_fun "core::num::{u8}::wrapping_add_signed" -canFail]
def U8.wrapping_add_signed (base : U8) (delta : I8) : U8 :=
  UScalar.wrapping_add_signed base delta

@[expose, step_pure_def, rust_fun "core::num::{u16}::wrapping_add_signed" -canFail]
def U16.wrapping_add_signed (base : U16) (delta : I16) : U16 :=
  UScalar.wrapping_add_signed base delta

@[expose, step_pure_def, rust_fun "core::num::{u32}::wrapping_add_signed" -canFail]
def U32.wrapping_add_signed (base : U32) (delta : I32) : U32 :=
  UScalar.wrapping_add_signed base delta

@[expose, step_pure_def, rust_fun "core::num::{u64}::wrapping_add_signed" -canFail]
def U64.wrapping_add_signed (base : U64) (delta : I64) : U64 :=
  UScalar.wrapping_add_signed base delta

@[expose, step_pure_def, rust_fun "core::num::{u128}::wrapping_add_signed" -canFail]
def U128.wrapping_add_signed (base : U128) (delta : I128) : U128 :=
  UScalar.wrapping_add_signed base delta

@[expose, step_pure_def, rust_fun "core::num::{usize}::wrapping_add_signed" -canFail]
def Usize.wrapping_add_signed (base : Usize) (delta : Isize) : Usize :=
  UScalar.wrapping_add_signed base delta

end Aeneas.Std
