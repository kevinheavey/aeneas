module
public import Aeneas.Std.Scalar.CheckedOps.Add
public section

namespace Aeneas.Std

/-- Mixed signedness is important for instruction displacements. Add in
the mathematical integers before checking the bounds of the result. -/
@[expose]
def UScalar.checked_add_signed {u : UScalarTy} {i : IScalarTy}
    (base : UScalar u) (delta : IScalar i) : Option (UScalar u) :=
  let sum : Int := base.val + delta.val
  if h : 0 ≤ sum ∧ sum.toNat < 2^u.numBits then some (.ofNatCore sum.toNat h.2)
  else none

@[step_pure UScalar.checked_add_signed base delta]
theorem UScalar.checked_add_signed_spec {u : UScalarTy} {i : IScalarTy}
    (base : UScalar u) (delta : IScalar i) :
    let sum : Int := base.val + delta.val
    match UScalar.checked_add_signed base delta with
    | some z => 0 ≤ sum ∧ sum ≤ UScalar.max u ∧ (z.val : Int) = sum
    | none => sum < 0 ∨ UScalar.max u < sum := by
  have pos : 0 < 2^u.numBits := by simp
  simp only [UScalar.checked_add_signed, UScalar.max_def]
  by_cases bounds : 0 ≤ (base.val : Int) + delta.val ∧
      ((base.val : Int) + delta.val).toNat < 2^u.numBits
  · rw [dite_eq_left bounds]
    simp only [UScalar.ofNatCore_val_eq]
    omega
  · rw [dite_eq_right bounds]
    omega

@[expose, rust_fun "core::num::{u8}::checked_add_signed" -canFail]
def U8.checked_add_signed (base : U8) (delta : I8) : Option U8 :=
  UScalar.checked_add_signed base delta

@[expose, rust_fun "core::num::{u16}::checked_add_signed" -canFail]
def U16.checked_add_signed (base : U16) (delta : I16) : Option U16 :=
  UScalar.checked_add_signed base delta

@[expose, rust_fun "core::num::{u32}::checked_add_signed" -canFail]
def U32.checked_add_signed (base : U32) (delta : I32) : Option U32 :=
  UScalar.checked_add_signed base delta

@[expose, rust_fun "core::num::{u64}::checked_add_signed" -canFail]
def U64.checked_add_signed (base : U64) (delta : I64) : Option U64 :=
  UScalar.checked_add_signed base delta

@[expose, rust_fun "core::num::{u128}::checked_add_signed" -canFail]
def U128.checked_add_signed (base : U128) (delta : I128) : Option U128 :=
  UScalar.checked_add_signed base delta

@[expose, rust_fun "core::num::{usize}::checked_add_signed" -canFail]
def Usize.checked_add_signed (base : Usize) (delta : Isize) : Option Usize :=
  UScalar.checked_add_signed base delta

end Aeneas.Std
