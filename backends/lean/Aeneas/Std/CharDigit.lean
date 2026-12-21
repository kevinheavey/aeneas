module
public import Aeneas.Std.ParseInt
public section

namespace Aeneas.Std

open Result

/-- From<u8> preserves the numeric value even for bytes above ASCII. -/
@[expose, rust_fun "core::char::convert::{core::convert::From<char, u8>}::from"]
def core.char.convert.FromCharU8.from (b : U8) : Result Char := ok (Char.ofNat b.val)

@[simp]
theorem core.char.convert.FromCharU8.value (b : U8) :
    (Char.ofNat b.val).toNat = b.val := by
  have bound : b.val < 256 := b.bv.isLt
  have valid : Nat.isValidChar b.val := Or.inl (by omega)
  rw [Char.ofNat, dite_eq_left valid]
  rfl

@[step]
theorem core.char.convert.FromCharU8.from.spec (b : U8) :
    core.char.convert.FromCharU8.from b ⦃ c => c.toNat = b.val ⦄ := by
  simp [core.char.convert.FromCharU8.from]

/-- Rust accepts ASCII digits and letters only, in bases 2 through 36.
Other Unicode letters and decimal digits are not accepted. -/
@[expose, rust_fun "core::char::methods::{char}::to_digit"]
def core.char.methods.Char.to_digit (c : Char) (r : U32) : Result (Option U32) :=
  if 2 ≤ r.val ∧ r.val ≤ 36 then
    if h : core.num.radix.digit c.toNat < r.val then
      ok (some (UScalar.ofNatCore _ (lt_trans h r.hBounds)))
    else ok none
  else fail .panic

@[step]
theorem core.char.methods.Char.to_digit.spec (c : Char) (r : U32)
    (lo : 2 ≤ r.val) (hi : r.val ≤ 36) :
    core.char.methods.Char.to_digit c r ⦃ d =>
      d.map UScalar.val = if core.num.radix.digit c.toNat < r.val then
        some (core.num.radix.digit c.toNat) else none ⦄ := by
  unfold core.char.methods.Char.to_digit
  rw [ite_eq_left ⟨lo,hi⟩]
  split <;> simp_all

theorem core.char.methods.Char.to_digit.invalid (c : Char) (r : U32)
    (h : r.val < 2 ∨ 36 < r.val) :
    core.char.methods.Char.to_digit c r = fail .panic := by
  rw [core.char.methods.Char.to_digit, ite_eq_right (by omega)]

end Aeneas.Std
