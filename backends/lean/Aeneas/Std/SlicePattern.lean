module
public import Aeneas.Std.SliceAdapters
public section

namespace Aeneas.Std
open Result

@[rust_trait "core::slice::SlicePattern"]
structure core.slice.SlicePattern (P : Type u) (T : Type v) where
  as_slice : P → Result (Slice T)

@[expose, rust_fun "core::slice::{core::slice::SlicePattern<[@T], @T>}::as_slice"]
def Slice.Insts.CoreSliceSlicePattern.as_slice {T : Type _} (s : Slice T) : Result (Slice T) :=
  ok s

@[expose, reducible, rust_trait_impl "core::slice::SlicePattern<[@T], @T>"]
def Slice.Insts.CoreSliceSlicePattern (T : Type _) : core.slice.SlicePattern (Slice T) T where
  as_slice := Slice.Insts.CoreSliceSlicePattern.as_slice

@[expose, rust_fun "core::slice::{core::slice::SlicePattern<[@T; @N], @T>}::as_slice"]
def Array.Insts.CoreSliceSlicePattern.as_slice {T : Type _} {N : Usize} (a : Array T N) :
    Result (Slice T) :=
  ok a.to_slice

@[expose, reducible, rust_trait_impl "core::slice::SlicePattern<[@T; @N], @T>"]
def Array.Insts.CoreSliceSlicePattern (T : Type _) (N : Usize) :
    core.slice.SlicePattern (Array T N) T where
  as_slice := Array.Insts.CoreSliceSlicePattern.as_slice

/-- Both ends are views of the original slice, including at either boundary. -/
@[expose] def Slice.cutAt {T : Type _} (s : Slice T) (n : Nat) : Slice T × Slice T :=
  (.from (s.val.take n) (by rw [List.length_take]; exact (Nat.min_le_right _ _).trans s.length_ineq),
   .from (s.val.drop n) (by rw [List.length_drop]; exact (Nat.sub_le _ _).trans s.length_ineq))

/-- Rust compares the input window to the pattern in this order. -/
@[expose, rust_fun "core::slice::{[@T]}::strip_prefix"]
def core.slice.Slice.strip_prefix {T P : Type _} (pat : core.slice.SlicePattern P T)
    (cmp : core.cmp.PartialEq T T) (s : Slice T) (p : P) : Result (Option (Slice T)) := do
  let needle ← pat.as_slice p
  if needle.length ≤ s.length then
    let (window, rest) := s.cutAt needle.length
    let found ← core.slice.cmp.PartialEqSlice.eq cmp window needle
    ok (if found then some rest else none)
  else ok none

@[expose, rust_fun "core::slice::{[@T]}::strip_suffix"]
def core.slice.Slice.strip_suffix {T P : Type _} (pat : core.slice.SlicePattern P T)
    (cmp : core.cmp.PartialEq T T) (s : Slice T) (p : P) : Result (Option (Slice T)) := do
  let needle ← pat.as_slice p
  if needle.length ≤ s.length then
    let (rest, window) := s.cutAt (s.length - needle.length)
    let found ← core.slice.cmp.PartialEqSlice.eq cmp window needle
    ok (if found then some rest else none)
  else ok none

private theorem octets (x y : Slice U8) :
    core.slice.cmp.PartialEqSlice.eq core.cmp.PartialEqU8 x y = ok (decide (x.val = y.val)) := by
  rw [core.slice.cmp.PartialEqSlice.eq_u8]
  congr 1
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, decide_eq_true_eq]
  exact (List.map_injective_iff.mpr (fun _ _ h => UScalar.eq_of_val_eq h)).eq_iff

/-- A successful strip returns exactly the unmatched suffix, even for an
empty pattern. The two pattern instances discharge the view premise by rfl. -/
theorem core.slice.Slice.strip_prefix_u8 {P : Type _} (pat : core.slice.SlicePattern P U8)
    (s : Slice U8) (p : P) (y : Slice U8) (view : pat.as_slice p = ok y) :
    core.slice.Slice.strip_prefix pat core.cmp.PartialEqU8 s p =
      ok (if s.val.take y.length = y.val then some (s.cutAt y.length).2 else none) := by
  simp only [core.slice.Slice.strip_prefix, view, Bind.bind, bind_ok]
  split
  · rw [octets]
    simp [Slice.cutAt]
  · rename_i h
    have ne : s.val.take y.length ≠ y.val := by
      intro e
      apply h
      have hl := congrArg List.length e
      rw [List.length_take] at hl
      exact hl.symm.le.trans (Nat.min_le_right _ _)
    rw [ite_eq_right ne]

theorem core.slice.Slice.strip_suffix_u8 {P : Type _} (pat : core.slice.SlicePattern P U8)
    (s : Slice U8) (p : P) (y : Slice U8) (view : pat.as_slice p = ok y) :
    core.slice.Slice.strip_suffix pat core.cmp.PartialEqU8 s p =
      ok (if s.val.drop (s.length - y.length) = y.val then
        some (s.cutAt (s.length - y.length)).1 else none) := by
  simp only [core.slice.Slice.strip_suffix, view, Bind.bind, bind_ok]
  split
  · rw [octets]
    simp [Slice.cutAt]
  · rename_i h
    have ne : s.val.drop (s.length - y.length) ≠ y.val := by
      intro e
      apply h
      have hl := congrArg List.length e
      rw [List.length_drop] at hl
      exact hl.symm.le.trans (Nat.sub_le _ _)
    rw [ite_eq_right ne]

end Aeneas.Std
