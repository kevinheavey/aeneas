
open Aeneas.Std.core.core_arch.Simd Aeneas.Std.FearlessSimd
open kernels.fscan kernels.fhash

theorem bitmask_lane {n : Nat} (v : Fin n → Bool) (i : Nat) (hi : i < n) (h : i < 64) :
    (bitmask v).bv.getLsbD i = v ⟨i, hi⟩ := by
  unfold bitmask
  change (pack (n := 64) 1 (fun j => if h : j < n then BitVec.ofBool (v ⟨j,h⟩) else 0)).getLsbD i = _
  conv => lhs; arg 2; rw [← Nat.mul_one i, ← Nat.add_zero (i * 1)]
  rw [getLsbD_pack _ i 0 h (by decide)]
  simp [hi]

theorem mask16_spec (a : Array Std.U8 16#usize) (i : Nat) (hi : i < 16) :
    ∃ r, mask16 () a = ok r ∧ r.bv.getLsbD i = ((a.val[i]?.getD 0#u8).bv == 0#8) := by
  simp [mask16, bits16, bytes16, Array.to_slice, lift]
  rw [bitmask_lane _ i hi (by omega)]
  simp [eq16, hi, show i < 32 by omega]

theorem mask32_spec (a : Array Std.U8 32#usize) (i : Nat) (hi : i < 32) :
    ∃ r, mask32 () a = ok r ∧ r.bv.getLsbD i = ((a.val[i]?.getD 0#u8).bv == 0#8) := by
  simp [mask32, bits32, bytes32, Array.to_slice, lift]
  rw [bitmask_lane _ i hi (by omega)]
  simp [eq32, hi]

theorem wrong_size (s : Slice Std.U8) (h : s.val.length ≠ 16) :
    bytes16 () s = fail .panic := by simp [bytes16, h]

/-- Unsigned ASCII lowercasing and the 16 weighted terms modulo 2^32.
    This is the block contribution, before subtracting the bias. -/
def lower (b : BitVec 8) : BitVec 8 :=
  if b > 64#8 && b < 91#8 then b ||| 32#8 else b
def contribution (bytes : Array Std.U8 16#usize) (lo hi : Array Std.U32 8#usize) : BitVec 32 :=
  let byte := fun i : Nat => (lower (bytes.val[i]?.getD 0#u8).bv).setWidth 32
  let term := fun i : Nat =>
    byte i * (lo.val[i]?.getD 0#u32).bv + byte (i+8) * (hi.val[i]?.getD 0#u32).bv
  ((term 0 + term 4) + (term 2 + term 6)) + ((term 1 + term 5) + (term 3 + term 7))

theorem block_spec (b : Array Std.U8 16#usize) (lo hi : Array Std.U32 8#usize) :
    block () b lo hi = ok ⟨contribution b lo hi⟩ := by
  simp [block, bytes16, words, gt, lt, both, orByte, select, widen, extend, FearlessSimd.join,
    mul, add, sum, contribution, lower, Array.to_slice, lift]

#print axioms mask16_spec
#print axioms mask32_spec
#print axioms block_spec

-- Exercise both target-feature entry points, including the scalar tail.
def scanTest (n : Nat) (h : n ≤ Usize.max) : Bool :=
  (List.range (n + 1)).all fun offset =>
    let xs := (List.range n).map fun i => if i == offset then 0#u8 else 1#u8
    let data := Slice.from xs (by simpa [xs] using h)
    let correct := fun (r : Result Std.Usize) =>
      match r.match with
      | .ok x => x.val == offset
      | _ => false
    correct (kernels.nul_len_avx2 data) && correct (kernels.nul_len_sse2 data)

#guard scanTest 0 (by scalar_tac)
#guard scanTest 15 (by scalar_tac)
#guard scanTest 16 (by scalar_tac)
#guard scanTest 31 (by scalar_tac)
#guard scanTest 32 (by scalar_tac)
#guard scanTest 33 (by scalar_tac)
#guard scanTest 49 (by scalar_tac)
#guard scanTest 67 (by scalar_tac)

-- Same mask as the native mixed-width, mixed-overload regression.
#guard
  let data := Slice.from [1#u8, 2#u8, 3#u8, 4#u8, 0#u8, 7#u8, 9#u8, 9#u8,
    1#u8, 2#u8, 3#u8, 4#u8, 5#u8, 6#u8, 7#u8, 8#u8] (by scalar_tac)
  match (kernels.offsets.«matches» () data 0x04030201#u32 0x0807060504030201#u64).match with
  | .ok x => x.val == 0xff1f
  | _ => false
