module
public import Aeneas.Std.SliceDef
public import Aeneas.Std.Core.Arch
@[expose] public section

/-! Trusted model of the concrete integer operations in fearless_simd 1.3.
The backend token witnesses a CPU feature precondition supplied by the caller.
The lane semantics are independent of that token. -/
namespace Aeneas.Std.FearlessSimd
open Result

@[rust_type "fearless_simd::generated::avx2::Avx2"]
abbrev Avx2 := Unit

@[rust_type "fearless_simd::generated::sse2::Sse2"]
abbrev Sse2 := Unit

@[rust_fun "fearless_simd::aeneas::avx2" -canFail]
def avx2 : Avx2 := ()

@[rust_fun "fearless_simd::aeneas::sse2" -canFail]
def sse2 : Sse2 := ()

@[rust_type "fearless_simd::generated::simd_types::u8x16"]
abbrev Bytes16 := Fin 16 → BitVec 8

@[rust_type "fearless_simd::generated::simd_types::u8x32"]
abbrev Bytes32 := Fin 32 → BitVec 8

@[rust_type "fearless_simd::generated::simd_types::u16x8"]
abbrev Halves := Fin 8 → BitVec 16

@[rust_type "fearless_simd::generated::simd_types::u32x4"]
abbrev Words4 := Fin 4 → BitVec 32

@[rust_type "fearless_simd::generated::simd_types::u64x2"]
abbrev DoubleWords := Fin 2 → BitVec 64

@[rust_type "fearless_simd::generated::simd_types::u32x8"]
abbrev Words8 := Fin 8 → BitVec 32

@[rust_type "fearless_simd::generated::simd_types::mask8x16"]
abbrev Mask16 := Fin 16 → Bool

@[rust_type "fearless_simd::generated::simd_types::mask8x32"]
abbrev Mask32 := Fin 32 → Bool

@[rust_fun "fearless_simd::aeneas::bytes16"]
def bytes16 {S : Type} (_ : S) (s : Slice U8) : Result Bytes16 :=
  if h : s.val.length = 16 then ok (fun i => s.val[i.val]'(by rw [h]; exact i.isLt) |>.bv)
  else fail .panic

@[rust_fun "fearless_simd::aeneas::bytes32"]
def bytes32 {S : Type} (_ : S) (s : Slice U8) : Result Bytes32 :=
  if h : s.val.length = 32 then ok (fun i => s.val[i.val]'(by rw [h]; exact i.isLt) |>.bv)
  else fail .panic

@[rust_fun "fearless_simd::aeneas::words"]
def words {S : Type} (_ : S) (s : Slice U32) : Result Words8 :=
  if h : s.val.length = 8 then ok (fun i => s.val[i.val]'(by rw [h]; exact i.isLt) |>.bv)
  else fail .panic

/-- Lane zero becomes bit zero. Bits above the last lane are clear. -/
def bitmask {n : Nat} (v : Fin n → Bool) : U64 :=
  ⟨core.core_arch.Simd.pack 1 fun i => if h : i < n then BitVec.ofBool (v ⟨i,h⟩) else 0⟩

@[step_pure_def, rust_fun "fearless_simd::aeneas::eq16" -canFail]
def eq16 (v : Bytes16) (x : U8) : Mask16 := fun i => v i == x.bv

@[step_pure_def, rust_fun "fearless_simd::aeneas::eq32" -canFail]
def eq32 (v : Bytes32) (x : U8) : Mask32 := fun i => v i == x.bv

@[step_pure_def, rust_fun "fearless_simd::aeneas::bits16" -canFail]
def bits16 (v : Mask16) : U64 := bitmask v

@[step_pure_def, rust_fun "fearless_simd::aeneas::bits32" -canFail]
def bits32 (v : Mask32) : U64 := bitmask v

@[step_pure_def, rust_fun "fearless_simd::aeneas::gt" -canFail]
def gt (v : Bytes16) (x : U8) : Mask16 := fun i => decide (v i > x.bv)

@[step_pure_def, rust_fun "fearless_simd::aeneas::lt" -canFail]
def lt (v : Bytes16) (x : U8) : Mask16 := fun i => decide (v i < x.bv)

@[step_pure_def, rust_fun "fearless_simd::aeneas::both" -canFail]
def both (a b : Mask16) : Mask16 := fun i => a i && b i

@[step_pure_def, rust_fun "fearless_simd::aeneas::orByte" -canFail]
def orByte (v : Bytes16) (x : U8) : Bytes16 := fun i => v i ||| x.bv

@[step_pure_def, rust_fun "fearless_simd::aeneas::select" -canFail]
def select (m : Mask16) (a b : Bytes16) : Bytes16 := fun i => if m i then a i else b i

@[step_pure_def, rust_fun "fearless_simd::aeneas::widen" -canFail]
def widen (v : Bytes16) : Halves × Halves :=
  (fun i => (v ⟨i.val, by omega⟩).setWidth 16,
   fun i => (v ⟨i.val + 8, by omega⟩).setWidth 16)

@[step_pure_def, rust_fun "fearless_simd::aeneas::extend" -canFail]
def extend (v : Halves) : Words4 × Words4 :=
  (fun i => (v ⟨i.val, by omega⟩).setWidth 32,
   fun i => (v ⟨i.val + 4, by omega⟩).setWidth 32)

@[step_pure_def, rust_fun "fearless_simd::aeneas::join" -canFail]
def join (a b : Words4) : Words8 :=
  fun i => if h : i.val < 4 then a ⟨i.val, h⟩ else b ⟨i.val - 4, by omega⟩

@[step_pure_def, rust_fun "fearless_simd::aeneas::mul" -canFail]
def mul (a b : Words8) : Words8 := fun i => a i * b i

@[step_pure_def, rust_fun "fearless_simd::aeneas::add" -canFail]
def add (a b : Words8) : Words8 := fun i => a i + b i

@[step_pure_def, rust_fun "fearless_simd::aeneas::sum" -canFail]
def sum (v : Words8) : U32 :=
  ⟨((v 0 + v 4) + (v 2 + v 6)) + ((v 1 + v 5) + (v 3 + v 7))⟩

@[step_pure_def, rust_fun "fearless_simd::aeneas::eitherMask" -canFail]
def eitherMask (a b : Mask16) : Mask16 := fun i => a i || b i

@[step_pure_def, rust_fun "fearless_simd::aeneas::equalBytes" -canFail]
def equalBytes (a b : Bytes16) : Mask16 := fun i => a i == b i

@[step_pure_def, rust_fun "fearless_simd::aeneas::splat32" -canFail]
def splat32 {S : Type} (_ : S) (x : U32) : Words4 := fun _ => x.bv

@[step_pure_def, rust_fun "fearless_simd::aeneas::splat64" -canFail]
def splat64 {S : Type} (_ : S) (x : U64) : DoubleWords := fun _ => x.bv

-- Both supported x86 backends use little-endian native byte order.
@[step_pure_def, rust_fun "fearless_simd::aeneas::wordBytes" -canFail]
def wordBytes (v : Words4) : Bytes16 :=
  fun i => (v ⟨i.val / 4, by omega⟩).extractLsb' (8 * (i.val % 4)) 8

@[step_pure_def, rust_fun "fearless_simd::aeneas::doubleWordBytes" -canFail]
def doubleWordBytes (v : DoubleWords) : Bytes16 :=
  fun i => (v ⟨i.val / 8, by omega⟩).extractLsb' (8 * (i.val % 8)) 8

end Aeneas.Std.FearlessSimd
