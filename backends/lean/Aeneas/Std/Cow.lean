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

/-- As for `as_mut`, only the payload can change. -/
@[expose, rust_fun "core::option::{core::option::Option<@T>}::as_deref_mut"]
def core.option.Option.as_deref_mut {T Target : Type _} (d : core.ops.deref.DerefMut T Target) :
    Option T → Result (Option Target × (Option Target → Option T))
  | none => ok (none, fun _ => none)
  | some t => do
    let (x, back) ← d.deref_mut t
    ok (some x, fun y => match y with
      | some v => some (back v)
      | none => some t)

@[step]
theorem core.option.Option.as_deref_mut.none {T Target : Type _}
    (d : core.ops.deref.DerefMut T Target) :
    as_deref_mut d .none ⦃ y back => y = .none ∧ ∀ v, back v = .none ⦄ := by simp [as_deref_mut]

@[step]
theorem core.option.Option.as_deref_mut.some {T Target : Type _}
    (d : core.ops.deref.DerefMut T Target) (t : T) (x : Target) (f : Target → T)
    (run : d.deref_mut t = ok (x, f)) :
    as_deref_mut d (.some t) ⦃ y back => y = .some x ∧ ∀ v, back (.some v) = .some (f v) ⦄ := by
  simp [as_deref_mut,run]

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

@[expose, rust_fun
  "alloc::string::{core::convert::From<alloc::borrow::Cow<'a, str, alloc::string::String>, &'a str>}::from"]
def alloc.borrow.CowStr.from (s : Str) : Result (alloc.borrow.Cow Str String) :=
  ok (.Borrowed s)

@[expose, reducible, rust_trait_impl
  "core::convert::From<alloc::borrow::Cow<'a, str, alloc::string::String>, &'a str>"]
def alloc.borrow.CowStr.FromStr : core.convert.From (alloc.borrow.Cow Str String) Str where
  «from» := alloc.borrow.CowStr.from

@[expose, rust_fun "alloc::borrow::{alloc::borrow::Cow<'0, @B, @O>}::into_owned"]
def alloc.borrow.Cow.into_owned {B O : Type _} (inst : alloc.borrow.ToOwned B O) :
    alloc.borrow.Cow B O → Result O
  | .Borrowed b => inst.to_owned b
  | .Owned o => ok o

/-- The length in bytes. As for Borrow<str>, reject the strings which
do not fit in memory. -/
@[expose, rust_fun "alloc::string::{alloc::string::String}::len"]
def alloc.string.String.len (s : String) : Result Usize := do
  let bytes ← alloc.string.String.Insts.CoreBorrowBorrowStr.borrow s
  ok bytes.len

/-- The replacement of the ill-formed sequences is unspecified. -/
opaque alloc.string.String.replace_ill_formed : Slice U8 → String

/-- Well-formed bytes are borrowed. Otherwise Rust allocates a string where
U+FFFD replaces the ill-formed sequences. -/
@[expose, rust_fun "alloc::string::{alloc::string::String}::from_utf8_lossy"]
def alloc.string.String.from_utf8_lossy (s : Slice U8) :
    Result (alloc.borrow.Cow Str String) :=
  if (Str.utf8 s).IsValidUTF8 then ok (.Borrowed s)
  else ok (.Owned (alloc.string.String.replace_ill_formed s))

/-! As for the other implementations of the formatting traits, we do not
model what they write to the formatter. -/

@[expose, rust_fun "core::fmt::{core::fmt::Display<str>}::fmt"]
def Str.Insts.CoreFmtDisplay.fmt (_ : Str) (f : core.fmt.Formatter) :
    Result (core.result.Result Unit core.fmt.Error × core.fmt.Formatter) :=
  ok (.Ok (), f)

@[expose, reducible, rust_trait_impl "core::fmt::Display<str>"]
def Str.Insts.CoreFmtDisplay : core.fmt.Display Str := ⟨CoreFmtDisplay.fmt⟩

@[expose, rust_fun "alloc::string::{core::fmt::Display<alloc::string::String>}::fmt"]
def alloc.string.String.Insts.CoreFmtDisplay.fmt (_ : String) (f : core.fmt.Formatter) :
    Result (core.result.Result Unit core.fmt.Error × core.fmt.Formatter) :=
  ok (.Ok (), f)

@[expose, reducible, rust_trait_impl "core::fmt::Display<alloc::string::String>"]
def alloc.string.String.Insts.CoreFmtDisplay : core.fmt.Display String :=
  ⟨CoreFmtDisplay.fmt⟩

@[expose, rust_fun "core::fmt::{core::fmt::Display<&'0 @T>}::fmt"]
def core.fmt.DisplayShared.fmt {T : Type _} (inst : core.fmt.Display T) (x : T)
    (f : core.fmt.Formatter) :
    Result (core.result.Result Unit core.fmt.Error × core.fmt.Formatter) :=
  inst.fmt x f

@[expose, reducible, rust_trait_impl "core::fmt::Display<&'0 @T>"]
def core.fmt.DisplayShared {T : Type _} (inst : core.fmt.Display T) : core.fmt.Display T :=
  ⟨core.fmt.DisplayShared.fmt inst⟩

@[expose, rust_fun
  "alloc::borrow::{core::fmt::Display<alloc::borrow::Cow<'0, @B, @O>>}::fmt"]
def alloc.borrow.Cow.Insts.CoreFmtDisplay.fmt {B O : Type _} (borrowed : core.fmt.Display B)
    (_ : alloc.borrow.ToOwned B O) (owned : core.fmt.Display O)
    (x : alloc.borrow.Cow B O) (f : core.fmt.Formatter) :
    Result (core.result.Result Unit core.fmt.Error × core.fmt.Formatter) :=
  match x with
  | .Borrowed b => borrowed.fmt b f
  | .Owned o => owned.fmt o f

@[expose, reducible, rust_trait_impl "core::fmt::Display<alloc::borrow::Cow<'0, @B, @O>>"]
def alloc.borrow.Cow.Insts.CoreFmtDisplay {B O : Type _} (borrowed : core.fmt.Display B)
    (inst : alloc.borrow.ToOwned B O) (owned : core.fmt.Display O) :
    core.fmt.Display (alloc.borrow.Cow B O) :=
  ⟨CoreFmtDisplay.fmt borrowed inst owned⟩

end Aeneas.Std
