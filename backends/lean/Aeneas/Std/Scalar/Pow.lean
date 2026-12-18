module
public import Aeneas.Std.Scalar.Core
public import Aeneas.Std.Scalar.Elab
public section

namespace Aeneas.Std

open Result ScalarElab

/-! ## `{u8,u16,...}::is_power_of_two`

Rust defines `is_power_of_two` on the unsigned integers only. -/

@[expose] def UScalar.is_power_of_two (x : UScalar ty) : Result Bool :=
  ok x.val.isPowerOfTwo

@[expose, rust_fun "core::num::{u8}::is_power_of_two"]
def core.num.U8.is_power_of_two (x : U8) : Result Bool := UScalar.is_power_of_two x

@[expose, rust_fun "core::num::{u16}::is_power_of_two"]
def core.num.U16.is_power_of_two (x : U16) : Result Bool := UScalar.is_power_of_two x

@[expose, rust_fun "core::num::{u32}::is_power_of_two"]
def core.num.U32.is_power_of_two (x : U32) : Result Bool := UScalar.is_power_of_two x

@[expose, rust_fun "core::num::{u64}::is_power_of_two"]
def core.num.U64.is_power_of_two (x : U64) : Result Bool := UScalar.is_power_of_two x

@[expose, rust_fun "core::num::{u128}::is_power_of_two"]
def core.num.U128.is_power_of_two (x : U128) : Result Bool := UScalar.is_power_of_two x

@[expose, rust_fun "core::num::{usize}::is_power_of_two"]
def core.num.Usize.is_power_of_two (x : Usize) : Result Bool := UScalar.is_power_of_two x

theorem UScalar.is_power_of_two.spec (x : UScalar ty) :
    UScalar.is_power_of_two x ⦃ (b : Bool) => b = x.val.isPowerOfTwo ⦄ := by
  simp only [UScalar.is_power_of_two, eq_iff_iff, WP.spec_ok, decide_eq_true_eq]

uscalar
@[step]
theorem core.num.«%S».is_power_of_two.spec (x : «%S») :
    core.num.«%S».is_power_of_two x ⦃ (b : Bool) => b = x.val.isPowerOfTwo ⦄ :=
  UScalar.is_power_of_two.spec x

/-! ## Rounding to a power of two

Use the checked interpretation of overflow for "next_power_of_two".
A successful result is consequently independent of Rust overflow checks.
The checked API returns none on overflow. -/

@[expose] def UScalar.ceilPow2 (n : Nat) : Nat :=
  if n ≤ 1 then 1 else 2 ^ ((n-1).log2 + 1)

@[expose] def UScalar.next_power_of_two (x : UScalar ty) : Result (UScalar ty) :=
  UScalar.tryMk ty (UScalar.ceilPow2 x.val)

@[expose] def UScalar.checked_next_power_of_two (x : UScalar ty) : Option (UScalar ty) :=
  UScalar.tryMkOpt ty (UScalar.ceilPow2 x.val)

theorem UScalar.next_power_of_two.spec (x : UScalar ty)
    (fit : UScalar.ceilPow2 x.val < 2 ^ ty.numBits) :
    UScalar.next_power_of_two x ⦃ y => y.val = UScalar.ceilPow2 x.val ⦄ := by
  have h : UScalar.check_bounds ty (UScalar.ceilPow2 x.val) :=
    (UScalar.check_bounds_eq_inBounds ty _).mpr fit
  simp [UScalar.next_power_of_two, UScalar.tryMk, UScalar.tryMkOpt, h, ofOption, WP.spec_ok]

@[expose, rust_fun "core::num::{u8}::next_power_of_two"]
def core.num.U8.next_power_of_two (x : U8) : Result U8 :=
  UScalar.next_power_of_two x

@[expose, rust_fun "core::num::{u16}::next_power_of_two"]
def core.num.U16.next_power_of_two (x : U16) : Result U16 :=
  UScalar.next_power_of_two x

@[expose, rust_fun "core::num::{u32}::next_power_of_two"]
def core.num.U32.next_power_of_two (x : U32) : Result U32 :=
  UScalar.next_power_of_two x

@[expose, rust_fun "core::num::{u64}::next_power_of_two"]
def core.num.U64.next_power_of_two (x : U64) : Result U64 :=
  UScalar.next_power_of_two x

@[expose, rust_fun "core::num::{u128}::next_power_of_two"]
def core.num.U128.next_power_of_two (x : U128) : Result U128 :=
  UScalar.next_power_of_two x

@[expose, rust_fun "core::num::{usize}::next_power_of_two"]
def core.num.Usize.next_power_of_two (x : Usize) : Result Usize :=
  UScalar.next_power_of_two x

@[expose, rust_fun "core::num::{u8}::checked_next_power_of_two" -canFail]
def core.num.U8.checked_next_power_of_two (x : U8) : Option U8 :=
  UScalar.checked_next_power_of_two x

@[expose, rust_fun "core::num::{u16}::checked_next_power_of_two" -canFail]
def core.num.U16.checked_next_power_of_two (x : U16) : Option U16 :=
  UScalar.checked_next_power_of_two x

@[expose, rust_fun "core::num::{u32}::checked_next_power_of_two" -canFail]
def core.num.U32.checked_next_power_of_two (x : U32) : Option U32 :=
  UScalar.checked_next_power_of_two x

@[expose, rust_fun "core::num::{u64}::checked_next_power_of_two" -canFail]
def core.num.U64.checked_next_power_of_two (x : U64) : Option U64 :=
  UScalar.checked_next_power_of_two x

@[expose, rust_fun "core::num::{u128}::checked_next_power_of_two" -canFail]
def core.num.U128.checked_next_power_of_two (x : U128) : Option U128 :=
  UScalar.checked_next_power_of_two x

@[expose, rust_fun "core::num::{usize}::checked_next_power_of_two" -canFail]
def core.num.Usize.checked_next_power_of_two (x : Usize) : Option Usize :=
  UScalar.checked_next_power_of_two x

uscalar
@[step]
theorem core.num.«%S».next_power_of_two.spec (x : «%S»)
    (fit : UScalar.ceilPow2 x.val < 2 ^ UScalarTy.«%S».numBits) :
    core.num.«%S».next_power_of_two x ⦃ y => y.val = UScalar.ceilPow2 x.val ⦄ :=
  UScalar.next_power_of_two.spec x fit

/-- All unsigned ilog2 methods panic on zero and return a u32. -/
@[expose] def UScalar.ilog2 (x : UScalar ty) : Result U32 :=
  if h : x.val = 0 then fail .panic
  else ok (U32.ofNatCore x.val.log2 (by
    have width : ty.numBits ≤ 128 := by
      cases ty <;> simp only [UScalarTy.numBits] <;>
        first | decide | have := System.Platform.numBits_eq; omega
    exact Nat.lt_of_lt_of_le ((Nat.log2_lt h).mpr x.bv.isLt)
      (width.trans (by decide))))

theorem UScalar.ilog2.spec (x : UScalar ty) (h : x.val ≠ 0) :
    UScalar.ilog2 x ⦃ r => r.val = x.val.log2 ⦄ := by
  simp [UScalar.ilog2, h, U32.ofNatCore_val_eq]

@[expose, rust_fun "core::num::{u8}::ilog2"]
def core.num.U8.ilog2 (x : U8) : Result U32 := UScalar.ilog2 x

@[expose, rust_fun "core::num::{u16}::ilog2"]
def core.num.U16.ilog2 (x : U16) : Result U32 := UScalar.ilog2 x

@[expose, rust_fun "core::num::{u32}::ilog2"]
def core.num.U32.ilog2 (x : U32) : Result U32 := UScalar.ilog2 x

@[expose, rust_fun "core::num::{u64}::ilog2"]
def core.num.U64.ilog2 (x : U64) : Result U32 := UScalar.ilog2 x

@[expose, rust_fun "core::num::{u128}::ilog2"]
def core.num.U128.ilog2 (x : U128) : Result U32 := UScalar.ilog2 x

@[expose, rust_fun "core::num::{usize}::ilog2"]
def core.num.Usize.ilog2 (x : Usize) : Result U32 := UScalar.ilog2 x


uscalar
@[step]
theorem core.num.«%S».ilog2.spec (x : «%S») (h : x.val ≠ 0) :
    core.num.«%S».ilog2 x ⦃ r => r.val = x.val.log2 ⦄ :=
  UScalar.ilog2.spec x h

end Aeneas.Std
