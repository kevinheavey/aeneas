module
public import Aeneas.Std.Scalar.Core
public import Aeneas.Std.Scalar.Elab
public section

namespace Aeneas.Std

open Result Error ScalarElab

/-!
# Wrapping Neg

Rust's unary minus when the overflow checks are disabled: negating the minimum
gives the minimum.
-/

@[expose] def IScalar.wrapping_neg {ty} (x : IScalar ty) : IScalar ty := ⟨ -x.bv ⟩

iscalar @[expose, step_pure_def]
def «%S».wrapping_neg : «%S» → «%S» := @IScalar.wrapping_neg IScalarTy.«%S»

@[simp, bvify] theorem IScalar.wrapping_neg_bv_eq {ty} (x : IScalar ty) :
  (wrapping_neg x).bv = -x.bv := by
  simp only [wrapping_neg]

iscalar @[simp, bvify, grind =, agrind =] theorem «%S».wrapping_neg_bv_eq (x : «%S») :
  («%S».wrapping_neg x).bv = -x.bv := by
  simp [«%S».wrapping_neg]

@[simp] theorem IScalar.wrapping_neg_val_eq {ty} (x : IScalar ty) :
  (wrapping_neg x).val = Int.bmod (-x.val) (2^ty.numBits) := by
  simp only [wrapping_neg, val]
  simp only [BitVec.toInt_neg, bv_toInt_eq]

iscalar @[simp, grind =, agrind =] theorem «%S».wrapping_neg_val_eq (x : «%S») :
  («%S».wrapping_neg x).val = Int.bmod (-x.val) (2^ %BitWidth) :=
  IScalar.wrapping_neg_val_eq x

end Aeneas.Std
