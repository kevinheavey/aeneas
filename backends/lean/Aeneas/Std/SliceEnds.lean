module
public import Aeneas.Std.SliceAdapters
public section

namespace Aeneas.Std
open Result

/-- Keep the needle on the left, as `starts_with` does. -/
@[expose, rust_fun "core::slice::{[@T]}::ends_with"]
def core.slice.Slice.ends_with {T : Type _} (eq : core.cmp.PartialEq T T)
    (s needle : Slice T) : Result Bool :=
  if needle.length ≤ s.length then
    core.slice.cmp.PartialEqSlice.eq eq needle
      (.from (s.val.drop (s.length - needle.length)) (by
        rw [List.length_drop]; exact (Nat.sub_le _ _).trans s.property))
  else ok false

/-- The rest comes first and the last `n` elements second. -/
@[expose, rust_fun "core::slice::{[@T]}::split_last_chunk"]
def core.slice.Slice.split_last_chunk {T : Type _} (n : Usize) (s : Slice T) :
    Result (Option (Slice T × Array T n)) :=
  if h : n.val ≤ s.val.length then
    ok (some (.from (s.val.take (s.val.length - n.val)) (by
        rw [List.length_take]; exact (Nat.min_le_right _ _).trans s.property),
      Array.from (s.val.drop (s.val.length - n.val)) (by simp; omega)))
  else ok none

@[expose, rust_fun "core::slice::{[@T]}::last_mut"]
def core.slice.Slice.last_mut {T : Type _} (s : Slice T) :
    Result (Option T × (Option T → Slice T)) :=
  ok (s.val.getLast?, fun x => match x with
    | some x => .from (s.val.set (s.val.length - 1) x) (by rw [List.length_set]; exact s.property)
    | none => s)

@[step]
theorem core.slice.Slice.last_mut.spec {T : Type _} (s : Slice T) :
    core.slice.Slice.last_mut s ⦃ r =>
      r.1 = s.val.getLast? ∧ (r.2 none = s) ∧
      ∀ x, (r.2 (some x)).val = s.val.set (s.val.length - 1) x ⦄ := by
  simp [last_mut]

end Aeneas.Std
