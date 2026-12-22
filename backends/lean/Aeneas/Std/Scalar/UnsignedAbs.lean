module
public import Aeneas.Std.Scalar.Core
public import Aeneas.Std.Scalar.Misc
public import Aeneas.Std.Scalar.Notations
public import Aeneas.Tactic.Solver.ScalarTac
public section

namespace Aeneas.Std
open Result

/-!
# `unsigned_abs`

The absolute value always fits in the unsigned type of the same width, including
for the minimum of the signed type.
-/

@[expose] def IScalar.unsigned_abs {ity : IScalarTy} (uty : UScalarTy) (x : IScalar ity) :
    UScalar uty :=
  ⟨ BitVec.ofNat _ x.val.natAbs ⟩

theorem IScalar.unsigned_abs_val_eq {ity : IScalarTy} {uty : UScalarTy}
    (h : ity.numBits = uty.numBits) (x : IScalar ity) :
    (IScalar.unsigned_abs uty x).val = x.val.natAbs := by
  have hx := x.hBounds
  have hn : 0 < uty.numBits := by cases uty <;> simp
  have hp : 2 ^ uty.numBits = 2 * 2 ^ (uty.numBits - 1) := by
    rw [← Nat.pow_succ']; congr 1; omega
  rw [h] at hx
  have hc : ((2 ^ (uty.numBits - 1) : Nat) : Int) = (2 : Int) ^ (uty.numBits - 1) := by simp
  simp only [unsigned_abs, UScalar.val, BitVec.toNat_ofNat]
  apply Nat.mod_eq_of_lt
  omega

@[expose, rust_fun "core::num::{i8}::unsigned_abs"]
def core.num.I8.unsigned_abs (x : I8) : Result U8 := ok (IScalar.unsigned_abs .U8 x)

@[step]
theorem core.num.I8.unsigned_abs.step_spec (x : I8) :
    core.num.I8.unsigned_abs x ⦃ y => y.val = x.val.natAbs ⦄ := by
  simp only [core.num.I8.unsigned_abs, WP.spec_ok]
  exact IScalar.unsigned_abs_val_eq rfl x

@[expose, rust_fun "core::num::{i16}::unsigned_abs"]
def core.num.I16.unsigned_abs (x : I16) : Result U16 := ok (IScalar.unsigned_abs .U16 x)

@[step]
theorem core.num.I16.unsigned_abs.step_spec (x : I16) :
    core.num.I16.unsigned_abs x ⦃ y => y.val = x.val.natAbs ⦄ := by
  simp only [core.num.I16.unsigned_abs, WP.spec_ok]
  exact IScalar.unsigned_abs_val_eq rfl x

@[expose, rust_fun "core::num::{i32}::unsigned_abs"]
def core.num.I32.unsigned_abs (x : I32) : Result U32 := ok (IScalar.unsigned_abs .U32 x)

@[step]
theorem core.num.I32.unsigned_abs.step_spec (x : I32) :
    core.num.I32.unsigned_abs x ⦃ y => y.val = x.val.natAbs ⦄ := by
  simp only [core.num.I32.unsigned_abs, WP.spec_ok]
  exact IScalar.unsigned_abs_val_eq rfl x

@[expose, rust_fun "core::num::{i64}::unsigned_abs"]
def core.num.I64.unsigned_abs (x : I64) : Result U64 := ok (IScalar.unsigned_abs .U64 x)

@[step]
theorem core.num.I64.unsigned_abs.step_spec (x : I64) :
    core.num.I64.unsigned_abs x ⦃ y => y.val = x.val.natAbs ⦄ := by
  simp only [core.num.I64.unsigned_abs, WP.spec_ok]
  exact IScalar.unsigned_abs_val_eq rfl x

@[expose, rust_fun "core::num::{i128}::unsigned_abs"]
def core.num.I128.unsigned_abs (x : I128) : Result U128 := ok (IScalar.unsigned_abs .U128 x)

@[step]
theorem core.num.I128.unsigned_abs.step_spec (x : I128) :
    core.num.I128.unsigned_abs x ⦃ y => y.val = x.val.natAbs ⦄ := by
  simp only [core.num.I128.unsigned_abs, WP.spec_ok]
  exact IScalar.unsigned_abs_val_eq rfl x

@[expose, rust_fun "core::num::{isize}::unsigned_abs"]
def core.num.Isize.unsigned_abs (x : Isize) : Result Usize := ok (IScalar.unsigned_abs .Usize x)

@[step]
theorem core.num.Isize.unsigned_abs.step_spec (x : Isize) :
    core.num.Isize.unsigned_abs x ⦃ y => y.val = x.val.natAbs ⦄ := by
  simp only [core.num.Isize.unsigned_abs, WP.spec_ok]
  exact IScalar.unsigned_abs_val_eq rfl x

end Aeneas.Std
