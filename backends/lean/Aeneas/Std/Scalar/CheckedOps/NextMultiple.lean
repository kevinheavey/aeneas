module
public import Aeneas.Std.Scalar.CheckedOps.Add
public section

namespace Aeneas.Std

/-- Evaluate the ceiling quotient in natural numbers, so even a
near-limit argument can be a valid multiple. -/
@[expose]
def UScalar.roundUp (x d : Nat) := d * ((x + d - 1) / d)

theorem UScalar.roundUp_le_iff (x d k : Nat) (pos : 0 < d) :
    roundUp x d ≤ d * k ↔ x ≤ d * k := by
  rw [roundUp, Nat.mul_le_mul_left_iff pos, ← Nat.lt_succ_iff, Nat.div_lt_iff_lt_mul pos,
    Nat.succ_mul, Nat.mul_comm k d]
  omega

theorem UScalar.roundUp_spec (x d : Nat) (pos : 0 < d) :
    x ≤ roundUp x d ∧ d ∣ roundUp x d ∧
    ∀ n, d ∣ n → x ≤ n → roundUp x d ≤ n := by
  refine ⟨(roundUp_le_iff x d _ pos).mp (le_refl _), Nat.dvd_mul_right _ _, ?_⟩
  rintro n ⟨k,rfl⟩ le
  exact (roundUp_le_iff x d k pos).mpr le

@[expose]
def UScalar.checked_next_multiple_of {ty : UScalarTy} (x d : UScalar ty) :
    Option (UScalar ty) :=
  if d.val = 0 then none
  else if h : roundUp x.val d.val < 2^ty.numBits then
    some (.ofNatCore _ h)
  else none

@[step_pure UScalar.checked_next_multiple_of x d]
theorem UScalar.checked_next_multiple_of_spec {ty : UScalarTy} (x d : UScalar ty) :
    match x.checked_next_multiple_of d with
    | some n => 0 < d.val ∧ n.val = roundUp x.val d.val
    | none => d.val = 0 ∨ UScalar.max ty < roundUp x.val d.val := by
  have pos : 0 < 2^ty.numBits := by simp
  unfold UScalar.checked_next_multiple_of
  by_cases zero : d.val = 0
  · rw [ite_eq_left zero]
    exact .inl zero
  rw [ite_eq_right zero]
  by_cases fits : roundUp x.val d.val < 2^ty.numBits
  · rw [dite_eq_left fits]
    exact ⟨by omega, UScalar.ofNatCore_val_eq fits⟩
  · rw [dite_eq_right fits]
    right
    rw [UScalar.max_def]
    omega

@[expose, step_pure_def, rust_fun "core::num::{u8}::checked_next_multiple_of" -canFail]
def U8.checked_next_multiple_of (x : U8) (d : U8) : Option U8 :=
  UScalar.checked_next_multiple_of x d

@[expose, step_pure_def, rust_fun "core::num::{u16}::checked_next_multiple_of" -canFail]
def U16.checked_next_multiple_of (x : U16) (d : U16) : Option U16 :=
  UScalar.checked_next_multiple_of x d

@[expose, step_pure_def, rust_fun "core::num::{u32}::checked_next_multiple_of" -canFail]
def U32.checked_next_multiple_of (x : U32) (d : U32) : Option U32 :=
  UScalar.checked_next_multiple_of x d

@[expose, step_pure_def, rust_fun "core::num::{u64}::checked_next_multiple_of" -canFail]
def U64.checked_next_multiple_of (x : U64) (d : U64) : Option U64 :=
  UScalar.checked_next_multiple_of x d

@[expose, step_pure_def, rust_fun "core::num::{u128}::checked_next_multiple_of" -canFail]
def U128.checked_next_multiple_of (x : U128) (d : U128) : Option U128 :=
  UScalar.checked_next_multiple_of x d

@[expose, step_pure_def, rust_fun "core::num::{usize}::checked_next_multiple_of" -canFail]
def Usize.checked_next_multiple_of (x : Usize) (d : Usize) : Option Usize :=
  UScalar.checked_next_multiple_of x d

/-! Unlike the checked form, a zero divisor and an overflow panic. rustc
wraps the overflow instead where overflow checks are off, so the model fails
where the two builds of Rust differ. -/

@[expose]
def UScalar.next_multiple_of {ty : UScalarTy} (x d : UScalar ty) : Result (UScalar ty) :=
  match x.checked_next_multiple_of d with
  | some n => .ok n
  | none => .fail .panic

@[expose, rust_fun "core::num::{u8}::next_multiple_of"]
def core.num.U8.next_multiple_of (x d : U8) : Result U8 := UScalar.next_multiple_of x d

@[expose, rust_fun "core::num::{u16}::next_multiple_of"]
def core.num.U16.next_multiple_of (x d : U16) : Result U16 := UScalar.next_multiple_of x d

@[expose, rust_fun "core::num::{u32}::next_multiple_of"]
def core.num.U32.next_multiple_of (x d : U32) : Result U32 := UScalar.next_multiple_of x d

@[expose, rust_fun "core::num::{u64}::next_multiple_of"]
def core.num.U64.next_multiple_of (x d : U64) : Result U64 := UScalar.next_multiple_of x d

@[expose, rust_fun "core::num::{u128}::next_multiple_of"]
def core.num.U128.next_multiple_of (x d : U128) : Result U128 := UScalar.next_multiple_of x d

@[expose, rust_fun "core::num::{usize}::next_multiple_of"]
def core.num.Usize.next_multiple_of (x d : Usize) : Result Usize := UScalar.next_multiple_of x d

end Aeneas.Std
