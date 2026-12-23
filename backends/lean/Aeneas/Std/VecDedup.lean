module
public import Aeneas.Std.Alloc.Vec
public import Aeneas.Std.Core.Cmp
public import Aeneas.Std.Core.Ops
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

/-- The elements which `dedup_by` keeps, given the last one kept so far.

`same_bucket` receives the current element first and the last one kept second.
It may update both. The last one kept retains its update either way; the
current element only if it is kept. -/
@[expose]
def Vec.dedup_by.scan {T F : Type _} (inst : core.ops.function.FnMut F (T × T) (Bool × T × T)) :
    F → T → List T → Result (List T)
  | _, last, [] => ok [last]
  | f, last, x :: rest => do
    let ((same, x, last), f) ← inst.call_mut f (x, last)
    if same then scan inst f last rest
    else do
      let kept ← scan inst f x rest
      ok (last :: kept)

/-- `scan` never adds elements, so the length check never fails
(`Vec.dedup_by.scan_length`). -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::dedup_by" (keepParams := [true, false, true])]
def Vec.dedup_by {T F : Type _} (inst : core.ops.function.FnMut F (T × T) (Bool × T × T))
    (v : Vec T) (f : F) : Result (Vec T) :=
  match v.val with
  | [] => ok v
  | x :: rest => do
    let kept ← dedup_by.scan inst f x rest
    if h : kept.length ≤ Usize.max then ok (.from kept h)
    else fail .maximumSizeExceeded

theorem Vec.dedup_by.scan_length {T F : Type _}
    (inst : core.ops.function.FnMut F (T × T) (Bool × T × T)) (f : F) (last : T) (l : List T)
    {kept : List T} (run : scan inst f last l = ok kept) : kept.length ≤ l.length + 1 := by
  induction l generalizing f last kept with
  | nil => simp only [scan, ok.injEq] at run; simp [← run]
  | cons x rest ih =>
    simp only [scan] at run
    cases call : inst.call_mut f (x, last) with
    | vis e k => simp [call] at run
    | div => simp [call] at run
    | ret out =>
      obtain ⟨⟨same, x', last'⟩, f'⟩ := out
      simp only [call, bind_tc_ok] at run
      cases same with
      | true =>
        have := ih f' last' (by simpa using run)
        simp only [List.length_cons]; omega
      | false =>
        cases tail : scan inst f' x' rest with
        | vis e k => simp [tail] at run
        | div => simp [tail] at run
        | ret more =>
          have := ih f' x' tail
          simp only [tail, bind_tc_ok, Bool.false_eq_true, ite_false, ok.injEq] at run
          simp only [← run, List.length_cons]; omega

/-- A completed scan gives the vector it describes. -/
theorem Vec.dedup_by_eq {T F : Type _} (inst : core.ops.function.FnMut F (T × T) (Bool × T × T))
    (v : Vec T) (f : F) (x : T) (rest kept : List T) (cons : v.val = x :: rest)
    (run : dedup_by.scan inst f x rest = ok kept) :
    v.dedup_by inst f ⦃ out => out.val = kept ⦄ := by
  have short : kept.length ≤ Usize.max :=
    (dedup_by.scan_length inst f x rest run).trans (by simpa [cons] using v.property)
  unfold dedup_by
  split
  next empty => simp [cons] at empty
  next y tail eq =>
    obtain ⟨rfl, rfl⟩ := List.cons.inj (cons.symm.trans eq)
    simp only [run, bind_tc_ok, short, dite_eq_left, WP.spec_ok, Vec.from_val]

end Aeneas.Std.alloc.vec
