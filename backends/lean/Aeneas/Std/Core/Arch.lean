module
public import Aeneas.Std.Scalar.Core
@[expose] public section

/-! Integer register operations from Rust's `core::arch`. The caller must satisfy
the Rust target-feature requirements. Lane zero occupies the least significant
bits. Keeping the register as a single bit vector lets instructions reinterpret
the same bits at different lane widths without casts. -/

namespace Aeneas.Std.core.core_arch

set_option linter.style.nameCheck false in
/-- <https://doc.rust-lang.org/core/arch/x86/struct.__m128i.html> -/
@[rust_type "core::core_arch::x86::__m128i"]
abbrev x86.__m128i := BitVec 128

set_option linter.style.nameCheck false in
/-- <https://doc.rust-lang.org/core/arch/x86/struct.__m256i.html> -/
@[rust_type "core::core_arch::x86::__m256i"]
abbrev x86.__m256i := BitVec 256

open x86

namespace Simd

/-- Pack the low-to-high lanes of a register. -/
def pack {n : Nat} (width : Nat) (lane : Nat → BitVec width) : BitVec n :=
  (n / width).fold (fun i _ acc => acc ||| ((lane i).setWidth n <<< (i * width))) 0

/-- Reading bit j of lane i recovers the corresponding bit of the input lane. -/
theorem getLsbD_pack {n width : Nat} (lane : Nat → BitVec width) (i j : Nat)
    (hi : i < n / width) (hj : j < width) :
    (pack (n := n) width lane).getLsbD (i * width + j) = (lane i).getLsbD j := by
  have bound : i * width + j < n := by
    have h := Nat.mul_le_mul_right width hi
    rw [Nat.succ_mul] at h
    have := Nat.div_mul_le_self n width
    omega
  unfold pack
  generalize n / width = k at *
  suffices ∀ k : Nat, (k.fold (fun t _ (acc : BitVec n) =>
      acc ||| ((lane t).setWidth n <<< (t * width))) 0).getLsbD (i * width + j) =
      if i < k then (lane i).getLsbD j else false by
    rw [this, ite_eq_left hi]
  intro k
  induction k with
  | zero => simp
  | succ k ih =>
    rw [Nat.fold_succ, BitVec.getLsbD_or, ih, BitVec.getLsbD_shiftLeft]
    rcases Nat.lt_trichotomy i k with h | h | h
    · have lt : i * width + j < k * width := by
        have := Nat.mul_le_mul_right width h
        rw [Nat.succ_mul] at this
        omega
      simp [lt, h, Nat.lt_succ_of_lt h]
    · subst k
      simp [bound, show j < n by omega]
    · have ge : width ≤ i * width + j - k * width := by
        have := Nat.mul_le_mul_right width h
        rw [Nat.succ_mul] at this
        omega
      simp [show ¬ i < k by omega, show ¬ i < k + 1 by omega,
        BitVec.getLsbD_setWidth, BitVec.getLsbD_of_ge _ _ ge]

/-- Each operation, including any overflow, stays within its lane. -/
def zipLanes {n : Nat} (width : Nat) (op : BitVec width → BitVec width → BitVec width)
    (a b : BitVec n) : BitVec n :=
  pack width fun i =>
    op (a.extractLsb' (i * width) width) (b.extractLsb' (i * width) width)

def mask {width : Nat} (p : Bool) : BitVec width :=
  if p then BitVec.allOnes width else 0

/-- The top bit of byte i becomes bit i. SSE2 leaves bits 16 through 31 clear. -/
def signBits {n : Nat} (a : BitVec n) : I32 :=
  ⟨pack 1 fun i => BitVec.ofBool (a.getLsbD (8 * i + 7))⟩

theorem getLsbD_signBits {n : Nat} (a : BitVec n) (i : Nat) (hi : i < 32) :
    (signBits a).bv.getLsbD i = a.getLsbD (8 * i + 7) := by
  have h := getLsbD_pack (n := 32) (width := 1)
    (fun k => BitVec.ofBool (a.getLsbD (8 * k + 7))) i 0 (by omega) (by decide)
  simpa only [signBits, Nat.mul_one, Nat.add_zero, BitVec.getLsbD_ofBool, decide_true, Bool.true_and] using h

/-- PSHUFB selects within each 128-bit half. Bit 7 requests zero. -/
def shuffleBytes {n : Nat} (a b : BitVec n) : BitVec n :=
  pack 8 fun i =>
    let control := b.extractLsb' (8 * i) 8
    if control.msb then 0
    else a.extractLsb' (128 * (i / 16) + 8 * (control.toNat % 16)) 8

/-- PSHUFD uses the same four 2-bit selectors in each 128-bit half. -/
def shuffleWords {n : Nat} (imm : I32) (a : BitVec n) : BitVec n :=
  pack 32 fun i =>
    let index := imm.bv.extractLsb' (2 * (i % 4)) 2
    a.extractLsb' (128 * (i / 4) + 32 * index.toNat) 32

/-- Interleave the low or high quadwords of each 128-bit block. -/
def unpack64 {n : Nat} (high : Bool) (a b : BitVec n) : BitVec n :=
  pack 128 fun i =>
    let start := 128 * i + (if high then 64 else 0)
    b.extractLsb' start 64 ++ a.extractLsb' start 64

/-- PALIGNR concatenates each pair of blocks with b in the low half. -/
def alignRight {n : Nat} (imm : I32) (a b : BitVec n) : BitVec n :=
  pack 128 fun i =>
    let both := a.extractLsb' (128 * i) 128 ++ b.extractLsb' (128 * i) 128
    both.extractLsb' (8 * imm.bv.toNat) 128

/-- The immediate repeats for every eight 16-bit lanes. -/
def blend16 {n : Nat} (imm : I32) (a b : BitVec n) : BitVec n :=
  pack 16 fun i =>
    let src := if imm.bv.getLsbD (i % 8) then b else a
    src.extractLsb' (16 * i) 16

end Simd

open Simd

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_setzero_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_setzero_si128" -canFail]
def x86.sse2._mm_setzero_si128 : __m128i := 0

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_set1_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_set1_epi8" -canFail]
def x86.sse2._mm_set1_epi8 (x : I8) : __m128i := BitVec.replicate 16 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_set1_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_set1_epi16" -canFail]
def x86.sse2._mm_set1_epi16 (x : I16) : __m128i := BitVec.replicate 8 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_set1_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_set1_epi32" -canFail]
def x86.sse2._mm_set1_epi32 (x : I32) : __m128i := BitVec.replicate 4 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_set1_epi64x.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_set1_epi64x" -canFail]
def x86.sse2._mm_set1_epi64x (x : I64) : __m128i := BitVec.replicate 2 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_set_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_set_epi32" -canFail]
def x86.sse2._mm_set_epi32 (e3 e2 e1 e0 : I32) : __m128i := e3.bv ++ e2.bv ++ e1.bv ++ e0.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_setr_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_setr_epi32" -canFail]
def x86.sse2._mm_setr_epi32 (e0 e1 e2 e3 : I32) : __m128i := e3.bv ++ e2.bv ++ e1.bv ++ e0.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_set_epi64x.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_set_epi64x" -canFail]
def x86.sse2._mm_set_epi64x (e1 e0 : I64) : __m128i := e1.bv ++ e0.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_and_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_and_si128" -canFail]
def x86.sse2._mm_and_si128 (a b : __m128i) : __m128i := a &&& b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_or_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_or_si128" -canFail]
def x86.sse2._mm_or_si128 (a b : __m128i) : __m128i := a ||| b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_xor_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_xor_si128" -canFail]
def x86.sse2._mm_xor_si128 (a b : __m128i) : __m128i := a ^^^ b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_andnot_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_andnot_si128" -canFail]
def x86.sse2._mm_andnot_si128 (a b : __m128i) : __m128i := ~~~a &&& b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_add_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_add_epi8" -canFail]
def x86.sse2._mm_add_epi8 (a b : __m128i) : __m128i := zipLanes 8 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_add_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_add_epi16" -canFail]
def x86.sse2._mm_add_epi16 (a b : __m128i) : __m128i := zipLanes 16 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_add_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_add_epi32" -canFail]
def x86.sse2._mm_add_epi32 (a b : __m128i) : __m128i := zipLanes 32 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_add_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_add_epi64" -canFail]
def x86.sse2._mm_add_epi64 (a b : __m128i) : __m128i := zipLanes 64 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_sub_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_sub_epi8" -canFail]
def x86.sse2._mm_sub_epi8 (a b : __m128i) : __m128i := zipLanes 8 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_sub_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_sub_epi16" -canFail]
def x86.sse2._mm_sub_epi16 (a b : __m128i) : __m128i := zipLanes 16 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_sub_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_sub_epi32" -canFail]
def x86.sse2._mm_sub_epi32 (a b : __m128i) : __m128i := zipLanes 32 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_sub_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_sub_epi64" -canFail]
def x86.sse2._mm_sub_epi64 (a b : __m128i) : __m128i := zipLanes 64 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_mullo_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_mullo_epi16" -canFail]
def x86.sse2._mm_mullo_epi16 (a b : __m128i) : __m128i := zipLanes 16 (· * ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_mullo_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse41::_mm_mullo_epi32" -canFail]
def x86.sse41._mm_mullo_epi32 (a b : __m128i) : __m128i := zipLanes 32 (· * ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpeq_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cmpeq_epi8" -canFail]
def x86.sse2._mm_cmpeq_epi8 (a b : __m128i) : __m128i := zipLanes 8 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpeq_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cmpeq_epi16" -canFail]
def x86.sse2._mm_cmpeq_epi16 (a b : __m128i) : __m128i :=
  zipLanes 16 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpeq_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cmpeq_epi32" -canFail]
def x86.sse2._mm_cmpeq_epi32 (a b : __m128i) : __m128i :=
  zipLanes 32 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpeq_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse41::_mm_cmpeq_epi64" -canFail]
def x86.sse41._mm_cmpeq_epi64 (a b : __m128i) : __m128i :=
  zipLanes 64 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpgt_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cmpgt_epi8" -canFail]
def x86.sse2._mm_cmpgt_epi8 (a b : __m128i) : __m128i := zipLanes 8 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpgt_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cmpgt_epi16" -canFail]
def x86.sse2._mm_cmpgt_epi16 (a b : __m128i) : __m128i :=
  zipLanes 16 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpgt_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cmpgt_epi32" -canFail]
def x86.sse2._mm_cmpgt_epi32 (a b : __m128i) : __m128i :=
  zipLanes 32 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cmpgt_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse42::_mm_cmpgt_epi64" -canFail]
def x86.sse42._mm_cmpgt_epi64 (a b : __m128i) : __m128i :=
  zipLanes 64 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_movemask_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_movemask_epi8" -canFail]
def x86.sse2._mm_movemask_epi8 (a : __m128i) : I32 := signBits a

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_shuffle_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::ssse3::_mm_shuffle_epi8" -canFail]
def x86.ssse3._mm_shuffle_epi8 (a b : __m128i) : __m128i := shuffleBytes a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_shuffle_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_shuffle_epi32" -canFail]
def x86.sse2._mm_shuffle_epi32 (imm : I32) (a : __m128i) : __m128i := shuffleWords imm a

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cvtsi32_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cvtsi32_si128" -canFail]
def x86.sse2._mm_cvtsi32_si128 (x : I32) : __m128i := x.bv.setWidth 128

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_cvtsi128_si32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_cvtsi128_si32" -canFail]
def x86.sse2._mm_cvtsi128_si32 (a : __m128i) : I32 := ⟨a.setWidth 32⟩

/-- <https://doc.rust-lang.org/core/arch/x86_64/fn._mm_cvtsi64_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86_64::sse2::_mm_cvtsi64_si128" -canFail]
def x86_64.sse2._mm_cvtsi64_si128 (x : I64) : __m128i := x.bv.setWidth 128

/-- <https://doc.rust-lang.org/core/arch/x86_64/fn._mm_cvtsi128_si64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86_64::sse2::_mm_cvtsi128_si64" -canFail]
def x86_64.sse2._mm_cvtsi128_si64 (a : __m128i) : I64 := ⟨a.setWidth 64⟩

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_slli_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_slli_epi16" -canFail]
def x86.sse2._mm_slli_epi16 (imm : I32) (a : __m128i) : __m128i :=
  pack 16 fun i => a.extractLsb' (16 * i) 16 <<< imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_slli_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_slli_epi32" -canFail]
def x86.sse2._mm_slli_epi32 (imm : I32) (a : __m128i) : __m128i :=
  pack 32 fun i => a.extractLsb' (32 * i) 32 <<< imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_slli_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_slli_epi64" -canFail]
def x86.sse2._mm_slli_epi64 (imm : I32) (a : __m128i) : __m128i :=
  pack 64 fun i => a.extractLsb' (64 * i) 64 <<< imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_slli_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_slli_si128" -canFail]
def x86.sse2._mm_slli_si128 (imm : I32) (a : __m128i) : __m128i :=
  pack 128 fun i => a.extractLsb' (128 * i) 128 <<< (8 * imm.bv.toNat)

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_srli_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_srli_epi16" -canFail]
def x86.sse2._mm_srli_epi16 (imm : I32) (a : __m128i) : __m128i :=
  pack 16 fun i => a.extractLsb' (16 * i) 16 >>> imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_srli_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_srli_epi32" -canFail]
def x86.sse2._mm_srli_epi32 (imm : I32) (a : __m128i) : __m128i :=
  pack 32 fun i => a.extractLsb' (32 * i) 32 >>> imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_srli_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_srli_epi64" -canFail]
def x86.sse2._mm_srli_epi64 (imm : I32) (a : __m128i) : __m128i :=
  pack 64 fun i => a.extractLsb' (64 * i) 64 >>> imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_srli_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_srli_si128" -canFail]
def x86.sse2._mm_srli_si128 (imm : I32) (a : __m128i) : __m128i :=
  pack 128 fun i => a.extractLsb' (128 * i) 128 >>> (8 * imm.bv.toNat)

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_unpacklo_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_unpacklo_epi64" -canFail]
def x86.sse2._mm_unpacklo_epi64 (a b : __m128i) : __m128i := unpack64 false a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_unpackhi_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse2::_mm_unpackhi_epi64" -canFail]
def x86.sse2._mm_unpackhi_epi64 (a b : __m128i) : __m128i := unpack64 true a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_alignr_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::ssse3::_mm_alignr_epi8" -canFail]
def x86.ssse3._mm_alignr_epi8 (imm : I32) (a b : __m128i) : __m128i := alignRight imm a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm_blend_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::sse41::_mm_blend_epi16" -canFail]
def x86.sse41._mm_blend_epi16 (imm : I32) (a b : __m128i) : __m128i := blend16 imm a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_setzero_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_setzero_si256" -canFail]
def x86.avx._mm256_setzero_si256 : __m256i := 0

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_set1_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_set1_epi8" -canFail]
def x86.avx._mm256_set1_epi8 (x : I8) : __m256i := BitVec.replicate 32 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_set1_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_set1_epi16" -canFail]
def x86.avx._mm256_set1_epi16 (x : I16) : __m256i := BitVec.replicate 16 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_set1_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_set1_epi32" -canFail]
def x86.avx._mm256_set1_epi32 (x : I32) : __m256i := BitVec.replicate 8 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_set1_epi64x.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_set1_epi64x" -canFail]
def x86.avx._mm256_set1_epi64x (x : I64) : __m256i := BitVec.replicate 4 x.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_set_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_set_epi32" -canFail]
def x86.avx._mm256_set_epi32 (e7 e6 e5 e4 e3 e2 e1 e0 : I32) : __m256i :=
  e7.bv ++ e6.bv ++ e5.bv ++ e4.bv ++ e3.bv ++ e2.bv ++ e1.bv ++ e0.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_setr_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_setr_epi32" -canFail]
def x86.avx._mm256_setr_epi32 (e0 e1 e2 e3 e4 e5 e6 e7 : I32) : __m256i :=
  e7.bv ++ e6.bv ++ e5.bv ++ e4.bv ++ e3.bv ++ e2.bv ++ e1.bv ++ e0.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_set_epi64x.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_set_epi64x" -canFail]
def x86.avx._mm256_set_epi64x (e3 e2 e1 e0 : I64) : __m256i := e3.bv ++ e2.bv ++ e1.bv ++ e0.bv

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_and_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_and_si256" -canFail]
def x86.avx2._mm256_and_si256 (a b : __m256i) : __m256i := a &&& b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_or_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_or_si256" -canFail]
def x86.avx2._mm256_or_si256 (a b : __m256i) : __m256i := a ||| b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_xor_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_xor_si256" -canFail]
def x86.avx2._mm256_xor_si256 (a b : __m256i) : __m256i := a ^^^ b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_andnot_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_andnot_si256" -canFail]
def x86.avx2._mm256_andnot_si256 (a b : __m256i) : __m256i := ~~~a &&& b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_add_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_add_epi8" -canFail]
def x86.avx2._mm256_add_epi8 (a b : __m256i) : __m256i := zipLanes 8 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_add_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_add_epi16" -canFail]
def x86.avx2._mm256_add_epi16 (a b : __m256i) : __m256i := zipLanes 16 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_add_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_add_epi32" -canFail]
def x86.avx2._mm256_add_epi32 (a b : __m256i) : __m256i := zipLanes 32 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_add_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_add_epi64" -canFail]
def x86.avx2._mm256_add_epi64 (a b : __m256i) : __m256i := zipLanes 64 (· + ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_sub_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_sub_epi8" -canFail]
def x86.avx2._mm256_sub_epi8 (a b : __m256i) : __m256i := zipLanes 8 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_sub_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_sub_epi16" -canFail]
def x86.avx2._mm256_sub_epi16 (a b : __m256i) : __m256i := zipLanes 16 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_sub_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_sub_epi32" -canFail]
def x86.avx2._mm256_sub_epi32 (a b : __m256i) : __m256i := zipLanes 32 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_sub_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_sub_epi64" -canFail]
def x86.avx2._mm256_sub_epi64 (a b : __m256i) : __m256i := zipLanes 64 (· - ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_mullo_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_mullo_epi16" -canFail]
def x86.avx2._mm256_mullo_epi16 (a b : __m256i) : __m256i := zipLanes 16 (· * ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_mullo_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_mullo_epi32" -canFail]
def x86.avx2._mm256_mullo_epi32 (a b : __m256i) : __m256i := zipLanes 32 (· * ·) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpeq_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi8" -canFail]
def x86.avx2._mm256_cmpeq_epi8 (a b : __m256i) : __m256i :=
  zipLanes 8 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpeq_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi16" -canFail]
def x86.avx2._mm256_cmpeq_epi16 (a b : __m256i) : __m256i :=
  zipLanes 16 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpeq_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi32" -canFail]
def x86.avx2._mm256_cmpeq_epi32 (a b : __m256i) : __m256i :=
  zipLanes 32 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpeq_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi64" -canFail]
def x86.avx2._mm256_cmpeq_epi64 (a b : __m256i) : __m256i :=
  zipLanes 64 (fun x y => mask (x == y)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpgt_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi8" -canFail]
def x86.avx2._mm256_cmpgt_epi8 (a b : __m256i) : __m256i :=
  zipLanes 8 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpgt_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi16" -canFail]
def x86.avx2._mm256_cmpgt_epi16 (a b : __m256i) : __m256i :=
  zipLanes 16 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpgt_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi32" -canFail]
def x86.avx2._mm256_cmpgt_epi32 (a b : __m256i) : __m256i :=
  zipLanes 32 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cmpgt_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi64" -canFail]
def x86.avx2._mm256_cmpgt_epi64 (a b : __m256i) : __m256i :=
  zipLanes 64 (fun x y => mask (y.slt x)) a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_movemask_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_movemask_epi8" -canFail]
def x86.avx2._mm256_movemask_epi8 (a : __m256i) : I32 := signBits a

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_shuffle_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_shuffle_epi8" -canFail]
def x86.avx2._mm256_shuffle_epi8 (a b : __m256i) : __m256i := shuffleBytes a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_shuffle_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_shuffle_epi32" -canFail]
def x86.avx2._mm256_shuffle_epi32 (imm : I32) (a : __m256i) : __m256i := shuffleWords imm a

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_castsi256_si128.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx::_mm256_castsi256_si128" -canFail]
def x86.avx._mm256_castsi256_si128 (a : __m256i) : __m128i := a.setWidth 128

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_extracti128_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_extracti128_si256" -canFail]
def x86.avx2._mm256_extracti128_si256 (imm : I32) (a : __m256i) : __m128i :=
  a.extractLsb' (128 * imm.bv.toNat) 128

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_cvtepu8_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_cvtepu8_epi32" -canFail]
def x86.avx2._mm256_cvtepu8_epi32 (a : __m128i) : __m256i :=
  pack 32 fun i => (a.extractLsb' (8 * i) 8).setWidth 32

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_slli_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_slli_epi16" -canFail]
def x86.avx2._mm256_slli_epi16 (imm : I32) (a : __m256i) : __m256i :=
  pack 16 fun i => a.extractLsb' (16 * i) 16 <<< imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_slli_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_slli_epi32" -canFail]
def x86.avx2._mm256_slli_epi32 (imm : I32) (a : __m256i) : __m256i :=
  pack 32 fun i => a.extractLsb' (32 * i) 32 <<< imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_slli_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_slli_epi64" -canFail]
def x86.avx2._mm256_slli_epi64 (imm : I32) (a : __m256i) : __m256i :=
  pack 64 fun i => a.extractLsb' (64 * i) 64 <<< imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_slli_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_slli_si256" -canFail]
def x86.avx2._mm256_slli_si256 (imm : I32) (a : __m256i) : __m256i :=
  pack 128 fun i => a.extractLsb' (128 * i) 128 <<< (8 * imm.bv.toNat)

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_srli_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_srli_epi16" -canFail]
def x86.avx2._mm256_srli_epi16 (imm : I32) (a : __m256i) : __m256i :=
  pack 16 fun i => a.extractLsb' (16 * i) 16 >>> imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_srli_epi32.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_srli_epi32" -canFail]
def x86.avx2._mm256_srli_epi32 (imm : I32) (a : __m256i) : __m256i :=
  pack 32 fun i => a.extractLsb' (32 * i) 32 >>> imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_srli_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_srli_epi64" -canFail]
def x86.avx2._mm256_srli_epi64 (imm : I32) (a : __m256i) : __m256i :=
  pack 64 fun i => a.extractLsb' (64 * i) 64 >>> imm.bv.toNat

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_srli_si256.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_srli_si256" -canFail]
def x86.avx2._mm256_srli_si256 (imm : I32) (a : __m256i) : __m256i :=
  pack 128 fun i => a.extractLsb' (128 * i) 128 >>> (8 * imm.bv.toNat)

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_unpacklo_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_unpacklo_epi64" -canFail]
def x86.avx2._mm256_unpacklo_epi64 (a b : __m256i) : __m256i := unpack64 false a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_unpackhi_epi64.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_unpackhi_epi64" -canFail]
def x86.avx2._mm256_unpackhi_epi64 (a b : __m256i) : __m256i := unpack64 true a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_alignr_epi8.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_alignr_epi8" -canFail]
def x86.avx2._mm256_alignr_epi8 (imm : I32) (a b : __m256i) : __m256i := alignRight imm a b

/-- <https://doc.rust-lang.org/core/arch/x86/fn._mm256_blend_epi16.html> -/
@[step_pure_def, rust_fun "core::core_arch::x86::avx2::_mm256_blend_epi16" -canFail]
def x86.avx2._mm256_blend_epi16 (imm : I32) (a b : __m256i) : __m256i := blend16 imm a b

end Aeneas.Std.core.core_arch
