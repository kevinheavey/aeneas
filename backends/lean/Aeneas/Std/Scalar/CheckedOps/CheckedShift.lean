module
public import Aeneas.Std.Scalar.CheckedOps.Add
public section

namespace Aeneas.Std

/-- A checked shift tests the *count* against the width. The high
bits shifted out of the result do not cause failure. -/
@[expose]
def UScalar.checked_shl {ty : UScalarTy} (x : UScalar ty) (n : U32) : Option (UScalar ty) :=
  if n.val < ty.numBits then some ⟨x.bv <<< n.val⟩ else none

@[expose]
def IScalar.checked_shl {ty : IScalarTy} (x : IScalar ty) (n : U32) : Option (IScalar ty) :=
  if n.val < ty.numBits then some ⟨x.bv <<< n.val⟩ else none

@[step_pure UScalar.checked_shl x n]
theorem UScalar.checked_shl_spec {ty : UScalarTy} (x : UScalar ty) (n : U32) :
    match x.checked_shl n with
    | none => ty.numBits ≤ n.val
    | some y => n.val < ty.numBits ∧ y.bv = (x.bv <<< n.val) ∧
        y.val = x.val * 2^n.val % (2^ty.numBits) := by
  unfold UScalar.checked_shl
  by_cases within : n.val < ty.numBits
  · rw [ite_eq_left within]
    refine ⟨within,rfl,?_⟩
    simp only [UScalar.val, BitVec.toNat_shiftLeft, Nat.shiftLeft_eq]
  · rw [ite_eq_right within]
    exact Nat.le_of_not_gt within

@[step_pure IScalar.checked_shl x n]
theorem IScalar.checked_shl_spec {ty : IScalarTy} (x : IScalar ty) (n : U32) :
    match x.checked_shl n with
    | none => ty.numBits ≤ n.val
    | some y => n.val < ty.numBits ∧ y.bv = (x.bv <<< n.val) := by
  unfold IScalar.checked_shl
  by_cases within : n.val < ty.numBits
  · rw [ite_eq_left within]
    exact ⟨within,rfl⟩
  · rw [ite_eq_right within]
    exact Nat.le_of_not_gt within

@[expose, step_pure_def, rust_fun "core::num::{u8}::checked_shl" -canFail]
def U8.checked_shl (x : U8) (n : U32) : Option U8 :=
  UScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{u16}::checked_shl" -canFail]
def U16.checked_shl (x : U16) (n : U32) : Option U16 :=
  UScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{u32}::checked_shl" -canFail]
def U32.checked_shl (x : U32) (n : U32) : Option U32 :=
  UScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{u64}::checked_shl" -canFail]
def U64.checked_shl (x : U64) (n : U32) : Option U64 :=
  UScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{u128}::checked_shl" -canFail]
def U128.checked_shl (x : U128) (n : U32) : Option U128 :=
  UScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{usize}::checked_shl" -canFail]
def Usize.checked_shl (x : Usize) (n : U32) : Option Usize :=
  UScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{i8}::checked_shl" -canFail]
def I8.checked_shl (x : I8) (n : U32) : Option I8 :=
  IScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{i16}::checked_shl" -canFail]
def I16.checked_shl (x : I16) (n : U32) : Option I16 :=
  IScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{i32}::checked_shl" -canFail]
def I32.checked_shl (x : I32) (n : U32) : Option I32 :=
  IScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{i64}::checked_shl" -canFail]
def I64.checked_shl (x : I64) (n : U32) : Option I64 :=
  IScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{i128}::checked_shl" -canFail]
def I128.checked_shl (x : I128) (n : U32) : Option I128 :=
  IScalar.checked_shl x n

@[expose, step_pure_def, rust_fun "core::num::{isize}::checked_shl" -canFail]
def Isize.checked_shl (x : Isize) (n : U32) : Option Isize :=
  IScalar.checked_shl x n

end Aeneas.Std
