module
public import WrappingDivRem.WrappingDivRem
public section

open Aeneas Aeneas.Std Result
namespace wrapping_div_rem

-- Overflow is defined. The divisor zero still panics.
example : div_rem_i8 (-128)#i8 (-1)#i8 = ok ((-128)#i8, 0#i8) := by
  simp [div_rem_i8, core.num.I8.wrapping_div, core.num.I8.wrapping_rem, IScalar.wrapping_div, IScalar.wrapping_rem]
  exact ⟨rfl, rfl⟩
example : div_rem_i64 (-9223372036854775808)#i64 (-1)#i64 =
    ok ((-9223372036854775808)#i64, 0#i64) := by
  simp [div_rem_i64, core.num.I64.wrapping_div, core.num.I64.wrapping_rem, IScalar.wrapping_div, IScalar.wrapping_rem]
  exact ⟨rfl, rfl⟩
example : div_rem_i64 (-7)#i64 3#i64 = ok ((-2)#i64, (-1)#i64) := by
  simp [div_rem_i64, core.num.I64.wrapping_div, core.num.I64.wrapping_rem, IScalar.wrapping_div, IScalar.wrapping_rem]
  exact ⟨rfl, rfl⟩
example : div_rem_i64 7#i64 (-3)#i64 = ok ((-2)#i64, 1#i64) := by
  simp [div_rem_i64, core.num.I64.wrapping_div, core.num.I64.wrapping_rem, IScalar.wrapping_div, IScalar.wrapping_rem]
  exact ⟨rfl, rfl⟩
example : div_rem_u64 7#u64 3#u64 = ok (2#u64, 1#u64) := by
  simp [div_rem_u64, core.num.U64.wrapping_div, core.num.U64.wrapping_rem, UScalar.wrapping_div, UScalar.wrapping_rem]
  exact ⟨rfl, rfl⟩
example : div_rem_i64 1#i64 0#i64 = fail Error.divisionByZero := by
  simp [div_rem_i64, core.num.I64.wrapping_div, core.num.I64.wrapping_rem, IScalar.wrapping_div, IScalar.wrapping_rem]
example : div_rem_u64 1#u64 0#u64 = fail Error.divisionByZero := by
  simp [div_rem_u64, core.num.U64.wrapping_div, core.num.U64.wrapping_rem, UScalar.wrapping_div, UScalar.wrapping_rem]
example : remainder 1#i64 0#i64 = fail Error.divisionByZero := by rfl
example : unsigned_remainder 1#u64 0#u64 = fail Error.divisionByZero := by rfl

theorem signed (x y : Std.I64) (h : y.bv ≠ 0) :
    div_rem_i64 x y ⦃ r => r.1.bv = x.bv.sdiv y.bv ∧ r.2.bv = x.bv.srem y.bv ⦄ := by
  unfold div_rem_i64
  step
  step
  simp_all

end wrapping_div_rem
