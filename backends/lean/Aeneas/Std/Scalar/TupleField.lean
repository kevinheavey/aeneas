module
public import Aeneas.Std.Scalar.Core
public section

/-! For a table of unsigned integer tuples the extractor may emit one
natural number per row. Tuple fields occupy consecutive sets of bits in
declaration order, with the first field at offset zero. -/
namespace Aeneas.Std

@[expose] def UScalar.field (ty : UScalarTy) (shift row : Nat) : UScalar ty :=
  ⟨BitVec.ofNat ty.numBits (row >>> shift)⟩

/-- The lower fields fit in `shift` bits. Any higher fields can follow. -/
theorem UScalar.field_eq {ty : UScalarTy} (x : UScalar ty)
    (shift low high : Nat) (fits : low < 2^shift) :
    UScalar.field ty shift (low + (x.val + high * 2^ty.numBits) * 2^shift) = x := by
  apply UScalar.eq_of_val_eq
  change (BitVec.ofNat ty.numBits (_ >>> shift)).toNat = x.val
  rw [BitVec.toNat_ofNat, Nat.shiftRight_eq_div_pow, Nat.add_mul_div_right _ _ (by positivity),
    Nat.div_eq_of_lt fits, Nat.zero_add, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt x.hBounds]

end Aeneas.Std
