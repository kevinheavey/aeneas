module
public import Aeneas.Std.Alloc.Vec
public import Aeneas.Std.Core.Cmp
public import Mathlib.Data.List.Destutter
public section

namespace Aeneas.Std.alloc.vec
open Result

/-- Compare each element with the last one kept, as `dedup_by` does: the
later element is the receiver of `eq`. -/
@[expose]
def Vec.dedup.scan {T : Type _} (inst : core.cmp.PartialEq T T) : T → List T → Result (List T)
  | _, [] => ok []
  | last, x :: rest => do
    if ← inst.eq x last then scan inst last rest
    else do
      let kept ← scan inst x rest
      ok (x :: kept)

/-- `scan` only drops elements, so the length check never fails (`Vec.dedup_spec`). -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::dedup" (keepParams := [true, false])]
def Vec.dedup {T : Type _} (inst : core.cmp.PartialEq T T) (v : Vec T) : Result (Vec T) :=
  match v.val with
  | [] => ok v
  | x :: rest => do
    let kept ← dedup.scan inst x rest
    if h : (x :: kept).length ≤ Usize.max then ok (.from (x :: kept) h)
    else fail .maximumSizeExceeded

theorem Vec.dedup.scan_eq {T : Type _} [DecidableEq T] (inst : core.cmp.PartialEq T T)
    (lawful : ∀ a b, inst.eq a b = ok (decide (a = b))) (last : T) (l : List T) :
    ∃ kept, scan inst last l = ok kept ∧ last :: kept = l.destutter' (· ≠ ·) last := by
  induction l generalizing last with
  | nil => exact ⟨[], rfl, rfl⟩
  | cons x rest ih =>
    simp only [scan, lawful, bind_tc_ok]
    by_cases same : x = last
    · obtain ⟨kept, run, is⟩ := ih last
      exact ⟨kept, by simpa [same] using run, by simpa [same] using is⟩
    · obtain ⟨kept, run, is⟩ := ih x
      refine ⟨x :: kept, by simp [same, run], ?_⟩
      rw [List.destutter'_cons_pos _ (Ne.symm same), is]

/-- With a lawful equality, each run of equal neighbours leaves one element. -/
theorem Vec.dedup_spec {T : Type _} [DecidableEq T] (inst : core.cmp.PartialEq T T)
    (lawful : ∀ a b, inst.eq a b = ok (decide (a = b))) (v : Vec T) :
    v.dedup inst ⦃ out => out.val = v.val.destutter (· ≠ ·) ⦄ := by
  unfold dedup
  split
  next empty => simp [empty]
  next x rest cons =>
    obtain ⟨kept, run, is⟩ := dedup.scan_eq inst lawful x rest
    have short : (x :: kept).length ≤ Usize.max := by
      rw [is, ← List.destutter_cons']
      exact ((List.destutter_sublist _ _).length_le).trans (cons ▸ v.property)
    simp only [run, bind_tc_ok, short, dite_eq_left, WP.spec_ok, Vec.from_val]
    rw [is, cons, List.destutter_cons']

/-- In a sorted vector equal elements are neighbours, so none repeats. -/
theorem Vec.dedup_sorted {T : Type _} [DecidableEq T] (inst : core.cmp.PartialEq T T)
    (lawful : ∀ a b, inst.eq a b = ok (decide (a = b))) (le : T → T → Prop) [Std.Antisymm le]
    (v : Vec T) (sorted : v.val.Pairwise le) :
    v.dedup inst ⦃ out => out.val = v.val.dedup ⦄ := by
  have run := dedup_spec inst lawful v
  rwa [sorted.destutter_eq_dedup] at run

end Aeneas.Std.alloc.vec
