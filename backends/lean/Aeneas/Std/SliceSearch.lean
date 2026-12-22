module
public import Aeneas.Std.Slice
public import Aeneas.Std.Core.Result
public import Aeneas.Std.Core.Cmp
public section

namespace Aeneas.Std.core.slice.Slice

open Result
variable {T F : Type _}

/-- Rust checks the midpoint until one element remains. Equality selects
the upper half and still performs the final comparison. Preserve the order
of calls for a stateful or failing comparator, including repeated indices. -/
@[expose] def binary_search_by.search (cmp : core.ops.function.FnMut F T Ordering)
    (s : Slice T) (f : F) (base size : Nat) (bound : base + size ≤ s.val.length) :
    Result (core.result.Result Usize Usize) :=
  if more : 1 < size then do
    let mid := base + size / 2
    let (ord, f') ← cmp.call_mut f (getElem s.val mid (by unfold mid; omega))
    search cmp s f' (if ord = .gt then base else mid) (size - size / 2)
      (by unfold mid; split <;> omega)
  else if last : 0 < size then do
    let (ord, _) ← cmp.call_mut f (getElem s.val base (by omega))
    match ord with
    | .eq => ok (.Ok (Usize.ofNatCore base (by have := s.property; scalar_tac)))
    | .lt => ok (.Err (Usize.ofNatCore (base+1) (by have := s.property; scalar_tac)))
    | .gt => ok (.Err (Usize.ofNatCore base (by have := s.property; scalar_tac)))
  else ok (.Err (Usize.ofNatCore base (by have := s.property; scalar_tac)))
termination_by size
decreasing_by omega

/-- Model of [slice::binary_search_by](https://doc.rust-lang.org/std/primitive.slice.html#method.binary_search_by)
using the pivot and duplicate policy of the pinned Rust core. -/
@[expose, rust_fun "core::slice::{[@T]}::binary_search_by"]
def binary_search_by (cmp : core.ops.function.FnMut F T Ordering) (s : Slice T) (f : F) :
    Result (core.result.Result Usize Usize) :=
  binary_search_by.search cmp s f 0 s.val.length (by simp)

/-- Rust searches with the comparator [fun p => p.cmp x]. -/
@[expose, reducible] def binary_search.compare (ord : core.cmp.Ord T) :
    core.ops.function.FnMut T T Ordering where
  FnOnceInst := ⟨fun x p => ord.cmp p x⟩
  call_mut x p := do
    let c ← ord.cmp p x
    ok (c, x)

@[expose, rust_fun "core::slice::{[@T]}::binary_search"]
def binary_search (ord : core.cmp.Ord T) (s : Slice T) (x : T) :
    Result (core.result.Result Usize Usize) :=
  binary_search_by (binary_search.compare ord) s x

namespace binary_search_by

/-- The comparator returns equal on the half-open interval [lo, hi).
If that interval is empty its sole boundary is the insertion point. -/
def ordered (cmp : core.ops.function.FnMut F T Ordering) (s : Slice T)
    (f : F) (lo hi : Nat) : Prop :=
  ∀ i (h : i < s.val.length),
    cmp.call_mut f s.val[i] = ok ((if i < lo then .lt else if i < hi then .eq else .gt), f)

def answer (lo hi : Nat) (bound : hi ≤ Usize.max) : core.result.Result Usize Usize :=
  if lo < hi then .Ok (Usize.ofNatCore (hi - 1) (by scalar_tac))
  else .Err (Usize.ofNatCore hi (by scalar_tac))

theorem search_eq (cmp : core.ops.function.FnMut F T Ordering) (s : Slice T)
    (f : F) (lo hi : Nat) (le : lo ≤ hi) (within : hi ≤ s.val.length)
    (sorted : ordered cmp s f lo hi)
    (base size : Nat) (bound : base + size ≤ s.val.length)
    (left : base ≤ hi - 1) (right : hi ≤ base + size) :
    search cmp s f base size bound =
      ok (answer lo hi (by have := s.property; scalar_tac)) := by
  unfold ordered at sorted
  induction size using Nat.strong_induction_on generalizing base with
  | ind size ih =>
    rw [search]
    split
    · simp only [sorted, bind_tc_ok]
      apply ih (size - size / 2) (by omega) <;> split_ifs <;> first | contradiction | omega
    · split
      · simp only [sorted, bind_tc_ok]
        by_cases none : hi = 0
        · have v : base = 0 := by omega
          have u : lo = 0 := by omega
          subst hi lo base
          simp [answer]
        · have v : hi = base + 1 := by omega
          subst hi
          by_cases found : lo ≤ base
          · simp [answer, found, show ¬base < lo by omega]
          · have u : lo = base + 1 := by omega
            subst lo
            simp [answer]
      · have v : hi = 0 := by omega
        have u : lo = 0 := by omega
        have b : base = 0 := by omega
        subst hi lo base
        rfl

/-- A deterministic comparator returns the last matching index or the
exact insertion point, including zero and the length of the slice. -/
theorem eq (cmp : core.ops.function.FnMut F T Ordering) (s : Slice T)
    (f : F) (lo hi : Nat) (le : lo ≤ hi) (within : hi ≤ s.val.length)
    (sorted : ordered cmp s f lo hi) :
    binary_search_by cmp s f = ok (answer lo hi (by have := s.property; scalar_tac)) :=
  search_eq cmp s f lo hi le within sorted 0 s.val.length (by simp) (by omega) (by omega)

@[step]
theorem spec (cmp : core.ops.function.FnMut F T Ordering) (s : Slice T)
    (f : F) (lo hi : Nat) (le : lo ≤ hi) (within : hi ≤ s.val.length)
    (sorted : ordered cmp s f lo hi) :
    binary_search_by cmp s f ⦃ r => r = answer lo hi (by have := s.property; scalar_tac) ⦄ := by
  rw [eq cmp s f lo hi le within sorted]
  simp [WP.spec_ok]

end binary_search_by
end Aeneas.Std.core.slice.Slice
