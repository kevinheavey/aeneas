module
public import Aeneas.Std.String
public import Aeneas.Std.Core.Iter
public import Aeneas.Std.SliceIter
public section

namespace Aeneas.Std

@[rust_type "core::str::iter::Chars" (body := .opaque)]
structure core.str.iter.Chars where
  iter : core.slice.iter.Iter U8

-- TODO:
@[rust_fun "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Chars<'a>, char>}::next"]
opaque core.str.iter.IteratorChars.next (_iter : core.str.iter.Chars) : Result ((Option Char) × core.str.iter.Chars)

-- TODO:
@[rust_fun "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Chars<'a>, char>}::collect"]
opaque core.str.iter.IteratorChars.collect
  {B : Type _} (itertraitscollectFromIteratorBCharInst :
  core.iter.traits.collect.FromIterator B Char) :
  core.str.iter.Chars → Result B

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::str::iter::Chars<'a>, char>"]
def core.iter.traits.iterator.IteratorChars :
  core.iter.traits.iterator.Iterator core.str.iter.Chars Char := {
  next := core.str.iter.IteratorChars.next
}

@[expose, rust_fun "core::str::{str}::chars"]
def core.str.Str.chars (s : Str) : Result core.str.iter.Chars :=
  .ok { iter := { slice := s, i := 0 } }

@[expose, rust_fun "core::str::{str}::as_bytes"]
def core.str.Str.as_bytes (s : Str) : Result (Slice U8) := .ok s

@[expose, rust_fun "core::str::{str}::is_empty"]
def core.str.Str.is_empty (s : Str) : Result Bool :=
  .ok (Slice.val s).isEmpty

/-- Rust byte positions are valid at either endpoint or before a byte
    outside the UTF-8 continuation range. A position past the end fails. -/
@[expose]
def Str.boundary (s : Str) (i : Nat) : Bool :=
  i == 0 || i == (Slice.val s).length ||
    (Slice.val s)[i]?.any (fun b => decide (b.val < 128 ∨ 192 ≤ b.val))

@[expose, rust_fun "core::str::{str}::split_at"]
def core.str.Str.split_at (s : Str) (i : Usize) : Result (Str × Str) :=
  if Str.boundary s i.val then
    .ok (Slice.from ((Slice.val s).take i.val)
      (by rw [List.length_take]; exact (Nat.min_le_right _ _).trans (Slice.length_ineq s)),
      Slice.drop s i)
  else .fail .panic

theorem core.str.Str.split_at.spec (s : Str) (i : Usize) (h : Str.boundary s i.val) :
    core.str.Str.split_at s i ⦃ out =>
      Slice.val out.1 = (Slice.val s).take i.val ∧
      Slice.val out.2 = (Slice.val s).drop i.val ⦄ := by
  simp [core.str.Str.split_at, h, Slice.drop]

/-- As `split_at`, but with `None` instead of a panic. -/
@[expose, rust_fun "core::str::{str}::split_at_checked"]
def core.str.Str.split_at_checked (s : Str) (i : Usize) : Result (Option (Str × Str)) :=
  if Str.boundary s i.val then
    .ok (some (Slice.from ((Slice.val s).take i.val)
      (by rw [List.length_take]; exact (Nat.min_le_right _ _).trans (Slice.length_ineq s)),
      Slice.drop s i))
  else .ok none

@[expose, rust_fun "core::num::{u8}::is_ascii"]
def core.num.U8.is_ascii (b : U8) : Result Bool :=
  .ok (decide (b.val < 128))

@[expose, rust_fun "core::num::{u8}::is_ascii_digit"]
def core.num.U8.is_ascii_digit (b : U8) : Result Bool :=
  .ok (decide (48 ≤ b.val ∧ b.val ≤ 57))

@[expose, rust_fun "core::num::{u8}::is_ascii_hexdigit"]
def core.num.U8.is_ascii_hexdigit (b : U8) : Result Bool :=
  .ok (decide (48 ≤ b.val ∧ b.val ≤ 57 ∨ 65 ≤ b.val ∧ b.val ≤ 70 ∨ 97 ≤ b.val ∧ b.val ≤ 102))

@[rust_type "core::str::iter::Bytes" (body := .opaque)]
structure core.str.iter.Bytes where
  remaining : List U8

@[expose, rust_fun "core::str::{str}::bytes"]
def core.str.Str.bytes (s : Str) : Result core.str.iter.Bytes := .ok ⟨Slice.val s⟩

namespace core.str.iter

/-- Each call consumes one UTF-8 byte, even inside a multibyte scalar.
An exhausted iterator remains exhausted. -/
@[expose, rust_fun
  "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, u8>}::next"]
def IteratorBytes.next (it : Bytes) : Result (Option U8 × Bytes) :=
  .ok (it.remaining.head?, ⟨it.remaining.tail⟩)

@[step]
theorem IteratorBytes.next_spec (it : Bytes) :
    IteratorBytes.next it ⦃ out =>
      out.1 = it.remaining.head? ∧ out.2.remaining = it.remaining.tail ⦄ := by
  simp [IteratorBytes.next]

/-- More bytes than a machine word can count cannot come from a string. -/
@[expose, rust_fun
  "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, u8>}::size_hint"]
def IteratorBytes.size_hint (it : Bytes) : Result (Usize × Option Usize) :=
  if h : it.remaining.length ≤ Usize.max then
    let n := Usize.ofNatCore it.remaining.length (by scalar_tac)
    .ok (n, some n)
  else .fail .maximumSizeExceeded

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, u8>"]
def IteratorBytes : core.iter.traits.iterator.Iterator Bytes U8 := {
  next := IteratorBytes.next
  size_hint := IteratorBytes.size_hint
}

/-- Consume through the first failing byte, threading the predicate's state. -/
@[expose]
def Bytes.check {F : Type _} (pred : core.ops.function.FnMut F U8 Bool) :
    List U8 → F → Result (Bool × Bytes)
  | [], _ => .ok (true, ⟨[]⟩)
  | x :: xs, f => do
    let (keep, next) ← pred.call_mut f x
    if keep then check pred xs next else .ok (false, ⟨xs⟩)

@[expose, rust_fun
  "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, u8>}::all"]
def IteratorBytes.all {F : Type _} (pred : core.ops.function.FnMut F U8 Bool)
    (it : Bytes) (f : F) : Result (Bool × Bytes) :=
  Bytes.check pred it.remaining f

def Bytes.afterAll (p : U8 → Bool) : List U8 → List U8
  | [] => []
  | x :: xs => if p x then afterAll p xs else xs

theorem IteratorBytes.all_eq {F : Type _} (pred : core.ops.function.FnMut F U8 Bool)
    (it : Bytes) (f : F) (p : U8 → Bool) (stable : ∀ x, pred.call_mut f x = .ok (p x, f)) :
    IteratorBytes.all pred it f =
      .ok (it.remaining.all p, ⟨Bytes.afterAll p it.remaining⟩) := by
  unfold IteratorBytes.all
  induction it.remaining with
  | nil => rfl
  | cons x xs ih =>
    cases h : p x <;> simp [Bytes.check, stable, h, ih, Bytes.afterAll]

end core.str.iter

/-- Rust counts UTF-8 bytes, including embedded zero bytes. -/
@[expose, rust_fun "core::str::{str}::len"]
def core.str.Str.len (s : Str) : Result Usize := .ok (Slice.len s)

@[step]
theorem core.str.Str.len_spec (s : Str) :
    core.str.Str.len s ⦃ n => n.val = (Slice.val s).length ⦄ := by
  simp [core.str.Str.len, Slice.len]

example : core.str.Str.split_at (toStr "é42") 1#usize = .fail .panic := by
  have bad : ¬ Str.boundary (toStr "é42") 1 := by decide +kernel
  simp [core.str.Str.split_at, bad]
example : core.str.Str.split_at (toStr "é42") 5#usize = .fail .panic := by
  have bad : ¬ Str.boundary (toStr "é42") 5 := by decide +kernel
  simp [core.str.Str.split_at, bad]

end Aeneas.Std
