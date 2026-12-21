module
public import Aeneas.Std.Slice
public import Aeneas.Std.Core.Cmp
public section

namespace Aeneas.Std.core.slice.Slice

open Result

variable {T F K : Type _}

/-- `is_sorted_by_key` maps once per visited element and tests neighboring
keys with `PartialOrd::le`. Stop at the first false comparison, including
incomparability. Preserve callback state and failure even on singletons. -/
@[expose] def is_sorted_by_key.scan
    (key : core.ops.function.FnMut F T K) (ord : core.cmp.PartialOrd K K)
    (state : F) (previous : Option K) : List T → Result Bool
  | [] => ok true
  | x :: xs => do
    let (k, state') ← key.call_mut state x
    match previous with
    | none => scan key ord state' (some k) xs
    | some last =>
      if ← ord.le last k then scan key ord state' (some k) xs
      else ok false

@[expose, rust_fun "core::slice::{[@T]}::is_sorted_by_key"]
def is_sorted_by_key (key : core.ops.function.FnMut F T K) (ord : core.cmp.PartialOrd K K)
    (s : Slice T) (state : F) : Result Bool :=
  is_sorted_by_key.scan key ord state none s.val

private theorem adjacent {r : K → K → Prop} (trans : ∀ a b c, r a b → r b c → r a c)
    (x y : K) (ys : List K) :
    (x :: y :: ys).Pairwise r ↔ r x y ∧ (y :: ys).Pairwise r := by
  rw [List.pairwise_cons,List.forall_mem_cons]
  refine ⟨fun h => ⟨h.1.1,h.2⟩,?_⟩
  intro h
  exact ⟨⟨h.1,fun z m => trans x y z h.1 ((List.pairwise_cons.mp h.2).1 z m)⟩,h.2⟩

theorem is_sorted_by_key.scan_spec
    (key : core.ops.function.FnMut F T K) (ord : core.cmp.PartialOrd K K)
    (state : F) (get : T → K) (r : K → K → Prop) [DecidableRel r]
    (eval : ∀ x, key.call_mut state x = ok (get x, state))
    (compare : ∀ x y, ord.le x y = ok (decide (r x y)))
    (trans : ∀ a b c, r a b → r b c → r a c)
    (previous : Option K) (xs : List T) :
    ∃ b, scan key ord state previous xs = ok b ∧
      (b = true ↔ (previous.toList ++ xs.map get).Pairwise r) := by
  induction xs generalizing previous with
  | nil => cases previous <;> exact ⟨true,rfl,by simp⟩
  | cons x xs ih =>
    obtain ⟨b,run,h⟩ := ih (some (get x))
    change b = true ↔ (get x :: xs.map get).Pairwise r at h
    cases previous with
    | none => exact ⟨b,by simp [scan,eval,run],h⟩
    | some last =>
      by_cases le : r last (get x)
      · refine ⟨b,by simp [scan,eval,compare,le,run],?_⟩
        change b = true ↔ (last :: get x :: xs.map get).Pairwise r
        rw [adjacent trans,and_iff_right le,h]
      · refine ⟨false,by simp [scan,eval,compare,le],?_⟩
        change false = true ↔ (last :: get x :: xs.map get).Pairwise r
        rw [adjacent trans]
        simp [le]

/-- For a pure key and transitive order, the adjacent comparisons
characterize the order of every pair, including ties. -/
theorem is_sorted_by_key.pairwise
    (key : core.ops.function.FnMut F T K) (ord : core.cmp.PartialOrd K K)
    (s : Slice T) (state : F) (get : T → K) (r : K → K → Prop) [DecidableRel r]
    (eval : ∀ x, key.call_mut state x = ok (get x, state))
    (compare : ∀ x y, ord.le x y = ok (decide (r x y)))
    (trans : ∀ a b c, r a b → r b c → r a c) :
    ∃ b, is_sorted_by_key key ord s state = ok b ∧
      (b = true ↔ s.val.Pairwise (fun x y => r (get x) (get y))) := by
  simpa only [Option.toList_none,List.nil_append,List.pairwise_map,is_sorted_by_key] using
    scan_spec key ord state get r eval compare trans none s.val

end Aeneas.Std.core.slice.Slice
