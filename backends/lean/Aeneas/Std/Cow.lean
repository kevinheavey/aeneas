module
public import Aeneas.Std.StringBorrow
public import Aeneas.Std.String
public import Aeneas.Std.Core.Ops
public section

/-! Borrow a value from either representation of Rust's copy-on-write
container. The owned representation uses the actual Borrow implementation.
String comparisons use UTF-8 bytes with no Unicode normalization. -/
namespace Aeneas.Std
open Result
attribute [local implicit_reducible] Str

@[rust_trait "alloc::borrow::ToOwned" (parentClauses := ["coreborrowBorrowInst"])]
structure alloc.borrow.ToOwned (Self Owned : Type _) where
  coreborrowBorrowInst : core.borrow.Borrow Owned Self
  to_owned : Self → Result Owned

@[expose, reducible, rust_trait_impl "alloc::borrow::ToOwned<str, alloc::string::String>"]
def Str.Insts.AllocBorrowToOwnedString : alloc.borrow.ToOwned Str String :=
  ⟨alloc.string.String.Insts.CoreBorrowBorrowStr, AllocBorrowToOwnedString.to_owned⟩

@[rust_type "alloc::borrow::Cow"]
inductive alloc.borrow.Cow (B OwnedTy : Type _) where
  | Borrowed : B → alloc.borrow.Cow B OwnedTy
  | Owned : OwnedTy → alloc.borrow.Cow B OwnedTy

@[expose, rust_fun
  "alloc::borrow::{core::ops::deref::Deref<alloc::borrow::Cow<'0, @B, @O>, @B>}::deref"]
def alloc.borrow.Cow.deref {B O : Type _} (inst : alloc.borrow.ToOwned B O) :
    alloc.borrow.Cow B O → Result B
  | .Borrowed b => ok b
  | .Owned o => inst.coreborrowBorrowInst.borrow o

@[expose, reducible, rust_trait_impl
  "core::ops::deref::Deref<alloc::borrow::Cow<'0, @B, @O>, @B>"]
def alloc.borrow.Cow.Deref {B O : Type _} (inst : alloc.borrow.ToOwned B O) :
    core.ops.deref.Deref (alloc.borrow.Cow B O) B :=
  ⟨alloc.borrow.Cow.deref inst⟩

@[expose, rust_fun "core::option::{core::option::Option<@T>}::as_deref"]
def core.option.Option.as_deref {T Target : Type _} (d : core.ops.deref.Deref T Target) :
    Option T → Result (Option Target)
  | none => ok none
  | some t => do
    let x ← d.deref t
    ok (some x)

@[step]
theorem core.option.Option.as_deref.none {T Target : Type _} (d : core.ops.deref.Deref T Target) :
    as_deref d .none ⦃ y => y = .none ⦄ := by simp [as_deref]

@[step]
theorem core.option.Option.as_deref.some {T Target : Type _} (d : core.ops.deref.Deref T Target)
    (t : T) (x : Target) (run : d.deref t = ok x) :
    as_deref d (.some t) ⦃ y => y = .some x ⦄ := by simp [as_deref,run]

@[expose, rust_fun
  "alloc::string::{core::cmp::PartialEq<alloc::string::String, alloc::string::String>}::eq"]
def alloc.string.String.Insts.CoreCmpPartialEqString.eq (x y : String) : Result Bool :=
  ok (decide (x = y))

@[expose, reducible, rust_trait_impl "core::cmp::PartialEq<alloc::string::String, alloc::string::String>"]
def alloc.string.String.Insts.CoreCmpPartialEqString : core.cmp.PartialEq String String where
  eq := CoreCmpPartialEqString.eq

@[expose] def alloc.string.String.bytes (s : String) : List U8 :=
  s.toByteArray.data.toList.map fun b => (⟨b.toBitVec⟩ : U8)

theorem alloc.string.String.bytes_of_borrow {s : String} {b : Str}
    (h : alloc.string.String.Insts.CoreBorrowBorrowStr.borrow s = ok b) :
    alloc.string.String.bytes s = b.val := by
  unfold alloc.string.String.Insts.CoreBorrowBorrowStr.borrow at h
  dsimp only at h
  split at h
  · simp only [ok.injEq] at h
    subst b
    simp [bytes]
  · simp at h

@[expose, rust_fun "alloc::string::{core::cmp::PartialEq<alloc::string::String, str>}::eq"]
def alloc.string.String.Insts.CoreCmpPartialEqStr.eq (s : String) (b : Str) : Result Bool :=
  ok (decide (alloc.string.String.bytes s = b.val))

@[expose, rust_fun "alloc::string::{core::cmp::PartialEq<alloc::string::String, str>}::ne"]
def alloc.string.String.Insts.CoreCmpPartialEqStr.ne (s : String) (b : Str) : Result Bool := do
  let t ← alloc.string.String.Insts.CoreCmpPartialEqStr.eq s b
  ok (!t)

@[expose, reducible, rust_trait_impl "core::cmp::PartialEq<alloc::string::String, str>"]
def alloc.string.String.Insts.CoreCmpPartialEqStr : core.cmp.PartialEq String Str where
  eq := CoreCmpPartialEqStr.eq
  ne := CoreCmpPartialEqStr.ne

theorem alloc.borrow.Cow.same (s : Str) (valid : s.utf8.IsValidUTF8) :
    ∃ t, Str.Insts.AllocBorrowToOwnedString.to_owned s = ok t ∧
      core.option.Option.as_deref (Deref Str.Insts.AllocBorrowToOwnedString)
        (some (.Owned t)) = ok (some s) ∧
      core.option.Option.as_deref (Deref Str.Insts.AllocBorrowToOwnedString)
        (some (.Borrowed s)) = ok (some s) ∧
      alloc.string.String.Insts.CoreCmpPartialEqStr.eq t s = ok true ∧
      alloc.string.String.Insts.CoreCmpPartialEqStr.ne t s = ok false := by
  obtain ⟨t,own,borrow⟩ := Str.owned_borrow s valid
  refine ⟨t,own,?_⟩
  simp [core.option.Option.as_deref,deref,
    borrow,
    alloc.string.String.Insts.CoreCmpPartialEqStr.eq,
    alloc.string.String.Insts.CoreCmpPartialEqStr.ne,alloc.string.String.bytes_of_borrow borrow]

end Aeneas.Std
