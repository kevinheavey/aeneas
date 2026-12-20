module
public import Aeneas.Std.Scalar
public import Aeneas.Std.Slice
public import Aeneas.Std.StringDef
public import Aeneas.Std.Core.Cmp
public section

namespace Aeneas.Std

instance : DecidableEq Str := inferInstanceAs (DecidableEq (Slice U8))

/-- `bs.toList` has the same length as `bs`. -/
theorem ByteArray.length_toList (bs : ByteArray) :
    bs.toList.length = bs.size := by
  have loop_length :
      ∀ (i : Nat) (r : List UInt8), i ≤ bs.size →
        (ByteArray.toList.loop bs i r).length = (bs.size - i) + r.length := by
    intro i r hi
    fun_induction ByteArray.toList.loop bs i r with
    | case1 i r h ih =>
      have hi' : i + 1 ≤ bs.size := by scalar_tac
      rw [ih hi']
      simp; scalar_tac
    | case2 i r h =>
      simp; scalar_tac
  unfold ByteArray.toList
  rw [loop_length 0 [] (Nat.zero_le _)]
  simp

/-- Convert a Lean `String` literal to a Rust `str`. -/
@[expose]
def toStr (s : String) (h : s.toByteArray.size ≤ U32.max := by rw [U32.max_eq]; decide +kernel) : Str :=
  .from (s.toByteArray.toList.map
    (fun x => ⟨ x.toNat, by cases x; simp only [UInt8.toNat_ofBitVec, UScalarTy.U8_numBits_eq, Nat.reducePow]; omega  ⟩))
    (by
      simp only [UScalarTy.U8_numBits_eq, Nat.reducePow, Fin.mk_uInt8ToNat, BitVec.ofFin_uInt8ToFin,
        List.length_map]
      rw [ByteArray.length_toList]
      exact h.trans (by scalar_tac))

example : Str := toStr "hello"
example : Str := toStr "héllo ∀"
example : Str := toStr ""

/-- Rust compares strings by the contents of the underlying byte slices. -/
@[expose, simp, rust_fun "core::str::traits::{core::cmp::PartialEq<str, str>}::eq"]
def core.str.traits.PartialEqStr.eq (a b : Str) : Result Bool := .ok (decide (a = b))

@[expose, reducible, rust_trait_impl "core::cmp::PartialEq<str, str>"]
def core.cmp.PartialEqStr : core.cmp.PartialEq Str Str where
  eq := core.str.traits.PartialEqStr.eq

/-- Aeneas erases the box. Copying a string into an owned allocation
preserves all bytes, including embedded NULs. -/
@[expose, rust_fun "alloc::boxed::convert::{core::convert::From<Box<str>, &'0 str>}::from"]
def alloc.boxed.FromStr.from (s : Str) : Result Str := .ok s

@[step]
theorem alloc.boxed.FromStr.from_spec (s : Str) :
    alloc.boxed.FromStr.from s ⦃ t => t = s ⦄ := by
  simp [alloc.boxed.FromStr.from]

end Aeneas.Std
