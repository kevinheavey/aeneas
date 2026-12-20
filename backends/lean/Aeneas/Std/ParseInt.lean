module
public import Aeneas.Data.Discriminant
public import Aeneas.Std.Core.Adapters
public import Aeneas.Std.String
public section

namespace Aeneas.Std.core.num

@[discriminant isize, rust_type "core::num::error::IntErrorKind"]
inductive error.IntErrorKind where
  | Empty | InvalidDigit | PosOverflow | NegOverflow | Zero | NotAPowerOfTwo

@[rust_type "core::num::error::ParseIntError"]
structure error.ParseIntError where
  kind : error.IntErrorKind

@[expose, rust_fun "core::num::error::{core::num::error::ParseIntError}::kind"]
def error.ParseIntError.getKind (e : error.ParseIntError) : Result error.IntErrorKind :=
  .ok e.kind

namespace radix

/-- ASCII digits and letters, with 36 as a sentinel outside every Rust radix. -/
@[expose]
def digit (b : Nat) : Nat :=
  if 48 ≤ b ∧ b ≤ 57 then b - 48
  else if 65 ≤ b ∧ b ≤ 90 then b - 55
  else if 97 ≤ b ∧ b ≤ 122 then b - 87
  else 36

/-- Rust reports the first failing digit. On a given step an invalid
digit takes precedence over overflow of the multiplication. -/
@[expose]
def accumulate (r : Nat) (a : Std.U64) : List Nat → result.Result Std.U64 error.ParseIntError
  | [] => .Ok a
  | b :: bs =>
    if digit b < r then
      let n := a.val * r + digit b
      if h : n < 2^64 then accumulate r (UScalar.ofNatCore n h) bs
      else .Err ⟨.PosOverflow⟩
    else .Err ⟨.InvalidDigit⟩

@[expose]
def unsigned (r : Nat) : List Nat → result.Result Std.U64 error.ParseIntError
  | [] => .Err ⟨.Empty⟩
  | [43] => .Err ⟨.InvalidDigit⟩
  | 43 :: bs => accumulate r 0#u64 bs
  | bs => accumulate r 0#u64 bs

/-- Evaluate the digit sequence in arbitrary precision. -/
@[expose]
def value (r a : Nat) : List Nat → Option Nat
  | [] => some a
  | b :: bs => if digit b < r then value r (a * r + digit b) bs else none

theorem increasing {r a n : Nat} (hr : 1 ≤ r) {bs : List Nat} (h : value r a bs = some n) :
    a ≤ n := by
  induction bs generalizing a with
  | nil => simp [value] at h; exact Nat.le_of_eq h
  | cons b bs ih =>
    rw [value] at h
    split at h
    · exact (Nat.le_mul_of_pos_right a hr).trans ((Nat.le_add_right _ _).trans (ih h))
    · contradiction

/-- The checked loop succeeds exactly when all digits are valid and
the value in arbitrary precision is the returned unsigned integer. -/
theorem accumulate_iff (r : Nat) (hr : 1 ≤ r) (a n : Std.U64) (bs : List Nat) :
    accumulate r a bs = .Ok n ↔ value r a.val bs = some n.val := by
  induction bs generalizing a with
  | nil =>
    simp only [accumulate, value, result.Result.Ok.injEq, Option.some.injEq]
    exact ⟨congrArg UScalar.val, UScalar.eq_of_val_eq⟩
  | cons b bs ih =>
    rw [accumulate, value]
    by_cases valid : digit b < r
    · simp only [valid, ↓reduceIte]
      split
      · rw [ih, UScalar.ofNatCore_val_eq]
      · rename_i overflow
        constructor
        · intro h; contradiction
        · intro h
          have ge := increasing hr h
          have fit : n.val < 2^64 := n.bv.isLt
          exact False.elim (overflow (lt_of_le_of_lt ge fit))
    · simp [valid]

end radix

/-- Unsigned Rust integer syntax allows one leading '+' and no whitespace.
A bad base panics before even an empty string is inspected. -/
@[expose, rust_fun "core::num::{u64}::from_str_radix"]
def U64.from_str_radix (s : Str) (r : Std.U32) :
    Result (result.Result Std.U64 error.ParseIntError) :=
  if 2 ≤ r.val ∧ r.val ≤ 36 then .ok (radix.unsigned r.val ((Slice.val s).map UScalar.val))
  else .fail .panic

@[step]
theorem U64.from_str_radix.spec (s : Str) (r : Std.U32) (h : 2 ≤ r.val ∧ r.val ≤ 36) :
    U64.from_str_radix s r ⦃ v => v = radix.unsigned r.val ((Slice.val s).map UScalar.val) ⦄ := by
  simp [U64.from_str_radix, h]

end Aeneas.Std.core.num
