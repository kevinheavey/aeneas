module
public import Aeneas.Std.String
public import Aeneas.Std.Array
public section

namespace Aeneas.Std

/-- The literal alternatives of a Rust pattern. A borrowed string has one
    alternative, even when empty. An array denotes a set of characters,
    not the concatenation of its elements. -/
@[rust_trait "core::str::pattern::Pattern"]
structure core.str.pattern.Pattern (P : Type _) where
  literals : P → List (List U8)

namespace core.str.pattern

@[expose]
def character (c : Char) : List U8 :=
  Slice.val (toStr (String.singleton c) (by
    rw [String.size_toByteArray, String.utf8ByteSize_singleton, U32.max_eq]
    exact (Char.utf8Size_le_four c).trans (by decide)))

@[expose, reducible, rust_trait_impl "core::str::pattern::Pattern<char>"]
def PatternChar : Pattern Char := ⟨fun c => [character c]⟩

@[expose, reducible, rust_trait_impl "core::str::pattern::Pattern<&'b str>"]
def PatternStr : Pattern Str := ⟨fun s => [Slice.val s]⟩

@[expose, reducible, rust_trait_impl "core::str::pattern::Pattern<[char; @N]>"]
def PatternArrayChar (N : Usize) : Pattern (Array Char N) :=
  ⟨fun a => a.val.map character⟩

@[expose, reducible, rust_trait_impl "core::str::pattern::Pattern<&'b [char; @N]>"]
def PatternRefArrayChar (N : Usize) : Pattern (Array Char N) := PatternArrayChar N

@[expose, reducible, rust_trait_impl "core::str::pattern::Pattern<&'b [char]>"]
def PatternSliceChar : Pattern (Slice Char) := ⟨fun a => a.val.map character⟩

/-- The byte length of a matching alternative at the start. -/
@[expose]
def width (patterns : List (List U8)) (bs : List U8) : Option Nat :=
  (patterns.find? (fun p => p.isPrefixOf bs)).map List.length

/-- Look for a leftmost match, including a possible zero-width match at
    the start of the empty string. On UTF-8 strings a nonempty literal
    cannot begin inside a multibyte character. -/
@[expose]
def locate (ps : List (List U8)) : List U8 → Option (Nat × Nat)
  | [] => (width ps []).map (0, ·)
  | b :: bs =>
    match width ps (b :: bs) with
    | some n => some (0, n)
    | none => (locate ps bs).map (fun (i, n) => (i + 1, n))

/-- Drop whole matches until the first mismatch. An empty literal leaves
    the input unchanged, as in Rust's trim_start_matches(""). -/
@[expose]
def skip (ps : List (List U8)) : List U8 → Nat
  | [] => 0
  | b :: bs =>
    match width ps (b :: bs) with
    | some (n + 1) => n + 1 + skip ps (bs.drop n)
    | _ => 0
termination_by bs => bs.length
decreasing_by simp

end core.str.pattern

@[expose]
def Str.takeBytes (s : Str) (i : Nat) : Str :=
  Slice.from ((Slice.val s).take i)
    (by rw [List.length_take]; exact (Nat.min_le_right _ _).trans (Slice.length_ineq s))

@[expose]
def Str.dropBytes (s : Str) (i : Nat) : Str :=
  Slice.from ((Slice.val s).drop i)
    (by rw [List.length_drop]; exact (Nat.sub_le _ _).trans (Slice.length_ineq s))

namespace core.str
open pattern

@[expose, rust_fun "core::str::{str}::starts_with"]
def Str.starts_with {P : Type _} (inst : Pattern P) (s : Std.Str) (p : P) : Result Bool :=
  .ok (width (inst.literals p) (Slice.val s)).isSome

/-- A suffix is a complete UTF-8 literal ending at the last byte.
    Character sets contribute one alternative per character. -/
@[expose, rust_fun "core::str::{str}::ends_with"]
def Str.ends_with {P : Type _} (inst : Pattern P) (s : Std.Str) (p : P) : Result Bool :=
  .ok ((inst.literals p).any fun lit => lit.isSuffixOf (Slice.val s))

@[expose, rust_fun "core::str::{str}::strip_prefix"]
def Str.strip_prefix {P : Type _} (inst : Pattern P) (s : Std.Str) (p : P) : Result (Option Std.Str) :=
  .ok ((width (inst.literals p) (Slice.val s)).map (Std.Str.dropBytes s))

@[expose, rust_fun "core::str::{str}::contains"]
def Str.contains {P : Type _} (inst : Pattern P) (s : Std.Str) (p : P) : Result Bool :=
  .ok (locate (inst.literals p) (Slice.val s)).isSome

@[expose, rust_fun "core::str::{str}::split_once"]
def Str.split_once {P : Type _} (inst : Pattern P) (s : Std.Str) (p : P) :
    Result (Option (Std.Str × Std.Str)) :=
  .ok ((locate (inst.literals p) (Slice.val s)).map fun (i, n) =>
    (Std.Str.takeBytes s i, Std.Str.dropBytes s (i+n)))

@[expose, rust_fun "core::str::{str}::trim_start_matches"]
def Str.trim_start_matches {P : Type _} (inst : Pattern P) (s : Std.Str) (p : P) : Result Std.Str :=
  .ok (Std.Str.dropBytes s (skip (inst.literals p) (Slice.val s)))

@[expose]
def lowerAscii (b : U8) : Nat :=
  if 65 ≤ b.val ∧ b.val ≤ 90 then b.val + 32 else b.val

@[expose, rust_fun "core::str::{str}::eq_ignore_ascii_case"]
def Str.eq_ignore_ascii_case (s t : Std.Str) : Result Bool :=
  .ok (decide ((Slice.val s).map lowerAscii = (Slice.val t).map lowerAscii))

section
variable {P : Type _} (inst : Pattern P) (s : Std.Str) (p : P)

@[step]
theorem Str.starts_with.spec :
    Str.starts_with inst s p ⦃ b => b = (width (inst.literals p) (Slice.val s)).isSome ⦄ := by
  simp [Str.starts_with]

@[step]
theorem Str.ends_with.spec :
    Str.ends_with inst s p ⦃ b => b = ((inst.literals p).any fun lit => lit.isSuffixOf (Slice.val s)) ⦄ := by
  simp [Str.ends_with]

theorem Str.ends_with_iff :
    Str.ends_with inst s p = .ok true ↔ ∃ lit ∈ inst.literals p, lit <:+ Slice.val s := by
  simp [Str.ends_with, List.isSuffixOf_iff_suffix]

@[step]
theorem Str.strip_prefix.spec :
    Str.strip_prefix inst s p ⦃ v =>
      v = (width (inst.literals p) (Slice.val s)).map (Std.Str.dropBytes s) ⦄ := by
  simp [Str.strip_prefix]

@[step]
theorem Str.contains.spec :
    Str.contains inst s p ⦃ b => b = (locate (inst.literals p) (Slice.val s)).isSome ⦄ := by
  simp [Str.contains]

@[step]
theorem Str.split_once.spec :
    Str.split_once inst s p ⦃ v =>
      v = (locate (inst.literals p) (Slice.val s)).map (fun (i,n) =>
        (Std.Str.takeBytes s i, Std.Str.dropBytes s (i+n))) ⦄ := by
  simp [Str.split_once]

@[step]
theorem Str.trim_start_matches.spec :
    Str.trim_start_matches inst s p ⦃ t =>
      t = Std.Str.dropBytes s (skip (inst.literals p) (Slice.val s)) ⦄ := by
  simp [Str.trim_start_matches]

@[step]
theorem Str.eq_ignore_ascii_case.spec (t : Std.Str) :
    Str.eq_ignore_ascii_case s t ⦃ b =>
      b = decide ((Slice.val s).map lowerAscii = (Slice.val t).map lowerAscii) ⦄ := by
  simp [Str.eq_ignore_ascii_case]

end
end core.str

namespace core.str.pattern

theorem width_none (ps : List (List U8)) (bs : List U8) :
    width ps bs = none ↔ ∀ p ∈ ps, ¬ p <+: bs := by
  simp [width, List.find?_eq_none, List.isPrefixOf_iff_prefix]

theorem width_some {ps : List (List U8)} {bs : List U8} {n : Nat}
    (found : width ps bs = some n) :
    ∃ p ∈ ps, p <+: bs ∧ p.length = n := by
  obtain ⟨p, matchP, size⟩ := Option.map_eq_some_iff.mp found
  exact ⟨p, List.mem_of_find?_eq_some matchP,
    List.isPrefixOf_iff_prefix.mp (List.find?_some (p := fun p : List U8 => p.isPrefixOf bs) matchP), size⟩

/-- A failed search rules out every alternative at every byte position. -/
theorem locate_none (ps : List (List U8)) (bs : List U8) :
    locate ps bs = none ↔ ∀ i ≤ bs.length, width ps (bs.drop i) = none := by
  induction bs with
  | nil => simp [locate]
  | cons b bs ih =>
    cases first : width ps (b :: bs) with
    | some n =>
      simp [locate, first]
      exact ⟨0, by simp, by simp [first]⟩
    | none =>
      simp only [locate, first, Option.map_eq_none_iff, ih, List.length_cons]
      constructor
      · intro h i
        cases i with
        | zero => exact fun _ => first
        | succ i => exact fun valid => h i (by omega)
      · exact fun h i valid => h (i+1) (by omega)

/-- A successful search gives the exact length of the leftmost match.
    This implies both slices of split_once are in bounds. -/
theorem locate_some {ps : List (List U8)} {bs : List U8} {i n : Nat}
    (found : locate ps bs = some (i, n)) :
    i + n ≤ bs.length ∧ width ps (bs.drop i) = some n ∧
    ∀ j < i, width ps (bs.drop j) = none := by
  have start (xs : List U8) (h : width ps xs = some n) : n ≤ xs.length := by
    obtain ⟨_, _, pre, rfl⟩ := width_some h
    exact pre.length_le
  induction bs generalizing i with
  | nil =>
    simp [locate] at found
    obtain ⟨h, rfl⟩ := found
    exact ⟨by simpa using start [] h, h, by simp⟩
  | cons b bs ih =>
    cases first : width ps (b :: bs) with
    | some k =>
      simp [locate, first] at found
      obtain ⟨rfl, rfl⟩ := found
      exact ⟨by simpa using start _ first, first, by simp⟩
    | none =>
      simp only [locate, first, Option.map_eq_some_iff] at found
      obtain ⟨⟨j, m⟩, rest, eq⟩ := found
      change (j + 1, m) = (i, n) at eq
      cases eq
      obtain ⟨bound, atJ, early⟩ := ih rest
      refine ⟨by simp; omega, atJ, ?_⟩
      intro k hk
      cases k with
      | zero => exact first
      | succ k => exact early k (by omega)


/-- The trimmed prefix consists of complete positive-width matches and
    stops at the first position where no positive-width match remains. -/
inductive Trim (ps : List (List U8)) : List U8 → Nat → Prop
  | stop {bs} (h : ∀ n, width ps bs ≠ some (n+1)) : Trim ps bs 0
  | more {bs n k} (h : width ps bs = some (n+1))
      (t : Trim ps (bs.drop (n+1)) k) : Trim ps bs (n+1+k)

theorem skip_spec (ps : List (List U8)) (bs : List U8) : Trim ps bs (skip ps bs) := by
  match bs with
  | [] =>
    rw [skip]
    apply Trim.stop
    intro n h
    obtain ⟨p, _, pre, size⟩ := width_some h
    have := pre.length_le
    simp [size] at this
  | b :: bs =>
    rw [skip]
    cases h : width ps (b :: bs) with
    | none => exact .stop (by simp [h])
    | some n =>
      cases n with
      | zero => exact .stop (by simp [h])
      | succ n => exact .more h (skip_spec ps (bs.drop n))
termination_by bs.length
decreasing_by simp

end core.str.pattern
end Aeneas.Std
