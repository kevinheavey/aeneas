module
public import Simd.Simd
public section

open Aeneas Aeneas.Std Aeneas.Std.core.core_arch Aeneas.Std.core.core_arch.Simd

namespace simd

/-- Bit i of a byte equality mask reports precisely a match at byte i. -/
theorem byte_mask_bit {count : Nat} (bytes : BitVec (8 * count)) (needle : BitVec 8)
    (i : Nat) (hi : i < count) (hi32 : i < 32) :
    (signBits (zipLanes 8 (fun x y => mask (x == y)) bytes
      (BitVec.replicate count needle))).bv.getLsbD i =
      (bytes.extractLsb' (i * 8) 8 == needle) := by
  have rep : (BitVec.replicate count needle).extractLsb' (i * 8) 8 = needle := by
    apply BitVec.eq_of_getLsbD_eq
    intro j hj
    rw [BitVec.getLsbD_extractLsb', BitVec.getLsbD_replicate]
    simp [hj, show i * 8 + j < 8 * count by omega, show (i * 8 + j) % 8 = j by omega]
  rw [getLsbD_signBits _ i hi32, Nat.mul_comm 8 i]
  unfold zipLanes
  rw [getLsbD_pack _ i 7 (by omega) (by decide), rep]
  dsimp only
  cases (bytes.extractLsb' (i * 8) 8 == needle) <;> rfl

theorem byte_mask_spec (bytes : x86.__m128i) (needle : I8) (i : Nat) (hi : i < 16) :
    byte_mask bytes needle ⦃ r => r.bv.getLsbD i = (bytes.extractLsb' (i * 8) 8 == needle.bv) ⦄ := by
  unfold byte_mask
  step*
  subst_vars
  exact byte_mask_bit (count := 16) bytes needle.bv i hi (by omega)

theorem byte_mask_wide_spec (bytes : x86.__m256i) (needle : I8) (i : Nat) (hi : i < 32) :
    byte_mask_wide bytes needle ⦃ r => r.bv.getLsbD i = (bytes.extractLsb' (i * 8) 8 == needle.bv) ⦄ := by
  unfold byte_mask_wide
  step*
  subst_vars
  exact byte_mask_bit (count := 32) bytes needle.bv i hi hi

end simd
