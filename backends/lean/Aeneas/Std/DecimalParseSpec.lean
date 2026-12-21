module
public import Aeneas.Std.DecimalParse
public section

namespace Aeneas.Std.core.num.decimal

open core.num.error

/-- Checking the bound at every digit accepts exactly the strings
whose complete mathematical value lies within the bound. -/
theorem scan_ok {limit acc : Nat} (err : IntErrorKind) (start : acc ≤ limit)
    (bs : List Nat) (n : Nat) :
    scan limit err acc bs = .Ok n ↔ radix.value 10 acc bs = some n ∧ n ≤ limit := by
  induction bs generalizing acc with
  | nil =>
    simp only [scan, core.result.Result.Ok.injEq, radix.value, Option.some.injEq]
    omega
  | cons b bs ih =>
    rw [scan, radix.value]
    by_cases digit : radix.digit b < 10
    · simp only [digit, ↓reduceIte]
      split
      · constructor
        · intro h; contradiction
        · rintro ⟨h, le⟩
          have := radix.increasing (by decide) h
          omega
      · exact ih (by omega)
    · simp [digit]

theorem unsigned_ok (ty : UScalarTy) (s : Str) (v : UScalar ty) :
    unsigned ty s = .Ok v ↔
      ∃ bs, split false (s.val.map UScalar.val) = .Ok (false, bs) ∧
        radix.value 10 0 bs = some v.val := by
  have sign {neg ds} {bytes : List Nat} (h : split false bytes = .Ok (neg, ds)) :
      neg = false := by
    cases bytes with
    | nil => simp [split] at h
    | cons b xs =>
      rw [split] at h
      split at h
      · split at h
        · contradiction
        · have eq : b = 43 := by grind
          simp [eq] at h
          exact h.1
      · simp at h
        exact h.1
  rw [unsigned]
  cases lead : split false (s.val.map UScalar.val) with
  | Err e => simp
  | Ok pair =>
    obtain ⟨neg, ds⟩ := pair
    obtain rfl := sign lead
    have bound : v.val < 2^ty.numBits := v.hBounds
    simp only [core.result.Result.Ok.injEq, Prod.mk.injEq, true_and]
    constructor
    · intro h
      cases run : scan (2^ty.numBits - 1) .PosOverflow 0 ds with
      | Err e => simp [run] at h
      | Ok n =>
        have ⟨eq, small⟩ := (scan_ok _ (by omega) _ _).mp run
        simp [run] at h
        subst v
        refine ⟨ds, rfl, ?_⟩
        change radix.value 10 0 ds = some (BitVec.ofNat ty.numBits n).toNat
        rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt (show n < 2^ty.numBits by omega)]
        exact eq
    · intro h
      obtain ⟨_, rfl, h⟩ := h
      have run := (scan_ok (limit := 2^ty.numBits - 1) .PosOverflow (Nat.zero_le _) ds v.val).mpr
        ⟨h, by omega⟩
      rw [run]
      apply congrArg core.result.Result.Ok
      apply UScalar.eq_of_val_eq
      change (BitVec.ofNat ty.numBits v.val).toNat = v.val
      rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt bound]

/-- Signed parsing uses the negative bound on the magnitude exactly
for a leading minus. Negative zero is accepted. -/
theorem signed_ok (ty : IScalarTy) (s : Str) (v : IScalar ty) :
    signed ty s = .Ok v ↔
      ∃ neg bs n, split true (s.val.map UScalar.val) = .Ok (neg, bs) ∧
        radix.value 10 0 bs = some n ∧ v.val = (if neg then -(n : Int) else n) := by
  have pos : 0 < 2 ^ (ty.numBits - 1) := Nat.pow_pos (by decide)
  have cast : ((2 ^ (ty.numBits - 1) : Nat) : Int) = 2 ^ (ty.numBits - 1) := by
    simp
  rw [signed]
  cases lead : split true (s.val.map UScalar.val) with
  | Err e => simp
  | Ok pair =>
    obtain ⟨neg, ds⟩ := pair
    let limit := if neg then 2 ^ (ty.numBits - 1) else 2 ^ (ty.numBits - 1) - 1
    let err : IntErrorKind := if neg then .NegOverflow else .PosOverflow
    simp only [core.result.Result.Ok.injEq, Prod.mk.injEq]
    constructor
    · intro h
      cases run : scan limit err 0 ds with
      | Err e => rw [run] at h; contradiction
      | Ok n =>
        have ⟨eq, small⟩ := (scan_ok _ (by omega) _ _).mp run
        rw [run] at h
        injection h with h
        subst v
        refine ⟨neg, ds, n, ⟨rfl, rfl⟩, eq, ?_⟩
        apply BitVec.toInt_ofInt_eq_self (Nat.pos_of_ne_zero ty.numBits_nonzero)
        all_goals cases neg <;> simp only [limit, Bool.false_eq_true, ↓reduceIte] at * <;> omega
    · rintro ⟨_, _, n, ⟨rfl, rfl⟩, eq, hv⟩
      have bound := v.hBounds
      have small : n ≤ limit := by
        cases neg <;> simp only [limit, Bool.false_eq_true, ↓reduceIte] at * <;> omega
      have run := (scan_ok err (Nat.zero_le limit) ds n).mpr ⟨eq, small⟩
      rw [run]
      apply congrArg core.result.Result.Ok
      apply IScalar.eq_of_val_eq
      change (BitVec.ofInt ty.numBits _).toInt = v.val
      rw [← hv]
      exact BitVec.toInt_ofInt_eq_self (Nat.pos_of_ne_zero ty.numBits_nonzero) bound.1 bound.2

/-- Decimal FromStr and from_str_radix with base ten agree on all
digits and errors, even when invalid input follows an overflow. -/
theorem scan_u64 (bs : List Nat) (a : Std.U64) :
    (match scan (2^64 - 1) .PosOverflow a.val bs with
     | .Err e => core.result.Result.Err e
     | .Ok n => .Ok (⟨BitVec.ofNat _ n⟩ : Std.U64)) = radix.accumulate 10 a bs := by
  induction bs generalizing a with
  | nil =>
    rw [scan, radix.accumulate]
    apply congrArg core.result.Result.Ok
    apply UScalar.eq_of_val_eq
    change (BitVec.ofNat 64 a.val).toNat = a.val
    rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt (show a.val < 2^64 from a.hBounds)]
  | cons b bs ih =>
    rw [scan, radix.accumulate]
    by_cases digit : radix.digit b < 10
    · simp only [digit, ↓reduceIte]
      by_cases fit : a.val * 10 + radix.digit b < 2 ^ 64
      · rw [dite_eq_left fit, ite_eq_right (by omega)]
        have eq := ih (UScalar.ofNatCore (a.val * 10 + radix.digit b) fit)
        rw [UScalar.ofNatCore_val_eq] at eq
        exact eq
      · rw [dite_eq_right fit, ite_eq_left (by omega)]
    · simp [digit]

theorem unsigned_u64 (s : Str) :
    unsigned .U64 s = radix.unsigned 10 (s.val.map UScalar.val) := by
  rw [unsigned]
  change (match split false (s.val.map UScalar.val) with
          | .Err e => core.result.Result.Err e
          | .Ok (_, bs) =>
            match scan (2^64 - 1) .PosOverflow 0 bs with
            | .Err e => core.result.Result.Err e
            | .Ok n => .Ok (⟨BitVec.ofNat _ n⟩ : Std.U64)) = _
  generalize s.val.map UScalar.val = bytes
  cases bytes with
  | nil => rfl
  | cons b bs =>
    by_cases plus : b = 43
    · subst b
      cases bs with
      | nil => rfl
      | cons d ds =>
        simp only [split, true_or, ↓reduceIte, List.isEmpty_cons, Bool.false_eq_true,
          radix.unsigned]
        exact scan_u64 (d :: ds) 0#u64
    · rw [split, ite_eq_right (by simp [plus])]
      rw [radix.unsigned]
      exact scan_u64 (b :: bs) 0#u64
      all_goals simp [plus]

end Aeneas.Std.core.num.decimal
