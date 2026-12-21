module
public import Aeneas.Std.Core.Borrow
public import Aeneas.Std.IteratorAdapters
public section

namespace Aeneas.Std
open Result

/-- `Borrow<str>` exposes the UTF-8 bytes of an owned string. In
particular the bound depends on the target pointer width, rather than
the size of the source file or the number of Unicode scalar values. -/
@[expose, rust_fun "alloc::str::{core::borrow::Borrow<alloc::string::String, str>}::borrow"]
def alloc.string.String.Insts.CoreBorrowBorrowStr.borrow (s : String) : Result Str :=
  let bytes := s.toByteArray.data.toList.map (fun b => (⟨b.toBitVec⟩ : U8))
  if h : bytes.length ≤ Usize.max then ok (Slice.from bytes h) else fail .panic

@[expose, reducible, rust_trait_impl "core::borrow::Borrow<alloc::string::String, str>"]
def alloc.string.String.Insts.CoreBorrowBorrowStr : core.borrow.Borrow String Str :=
  ⟨CoreBorrowBorrowStr.borrow⟩

/-- Rust `str` is UTF-8. Reject any ill-formed byte sequences admitted
by the slice representation, just as in `String::from(&str)`. -/
@[expose, rust_fun "alloc::str::{alloc::borrow::ToOwned<str, alloc::string::String>}::to_owned"]
def Str.Insts.AllocBorrowToOwnedString.to_owned (s : Str) : Result String :=
  alloc.string.String.Insts.CoreConvertFromShared0Str.from s

@[expose] def Str.utf8 (s : Str) : ByteArray :=
  ⟨(s.val.map fun b => b.val.toUInt8).toArray⟩

private theorem unpack (b : U8) : (⟨b.val.toUInt8.toBitVec⟩ : U8) = b := by
  apply UScalar.eq_of_val_eq
  have h : b.val < 256 := b.bv.isLt
  change (UInt8.ofNat b.val).toNat = b.val
  simp [Nat.mod_eq_of_lt h]

@[step]
theorem Str.Insts.AllocBorrowToOwnedString.to_owned.spec (s : Str) (valid : s.utf8.IsValidUTF8) :
    Str.Insts.AllocBorrowToOwnedString.to_owned s ⦃ t => t.toByteArray = s.utf8 ⦄ := by
  simp only [Str.Insts.AllocBorrowToOwnedString.to_owned,
    alloc.string.String.Insts.CoreConvertFromShared0Str.from, String.fromUTF8?]
  unfold Str.utf8 at valid
  rw [dite_eq_left valid]
  exact (WP.spec_ok _).mpr rfl

theorem Str.owned_borrow (s : Str) (valid : s.utf8.IsValidUTF8) :
    ∃ t, Str.Insts.AllocBorrowToOwnedString.to_owned s = ok t ∧
      alloc.string.String.Insts.CoreBorrowBorrowStr.borrow t = ok s := by
  refine ⟨String.ofByteArray s.utf8 valid,?_,?_⟩
  · unfold Str.utf8 at valid
    simp only [Str.Insts.AllocBorrowToOwnedString.to_owned,
      alloc.string.String.Insts.CoreConvertFromShared0Str.from,String.fromUTF8?]
    rw [dite_eq_left valid]
    rfl
  · simp [alloc.string.String.Insts.CoreBorrowBorrowStr.borrow,Str.utf8,Function.comp_def,unpack]
    rw [dite_eq_left (Slice.property s)]
    apply congrArg ok
    apply Slice.ext
    rw [Slice.from_val]

end Aeneas.Std
