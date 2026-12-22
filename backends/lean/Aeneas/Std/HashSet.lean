module
public import Aeneas.Std.Slice
public import Aeneas.Std.Core.Borrow
public import Aeneas.Std.Core.Cmp
public section

/-! Extensional membership in a standard set. The keys must implement
lawful pure Eq and Hash, with the same equality on borrowed keys. The
choice of hasher, bucket layout, probe order and allocation are not
observable through this operation. -/
namespace Aeneas.Std.std.collections.hash.set

open Result

@[rust_type "std::collections::hash::set::HashSet" (keepParams := [true, false, false])]
structure HashSet (T : Type _) where
  keys : List T

variable {T Q : Type _}

@[expose] def search (borrow : core.borrow.Borrow T Q) (eq : core.cmp.Eq Q) (q : Q) :
    List T → Result Bool
  | [] => ok false
  | x :: xs => do
    let y ← borrow.borrow x
    let found ← eq.partialEqInst.eq y q
    if found then ok true else search borrow eq q xs

@[expose, rust_fun
  "std::collections::hash::set::{std::collections::hash::set::HashSet<@T, @S, @A>}::contains"
  (keepParams := [true,false,false,true,false])
  (keepTraitClauses := [false,false,false,true,false,true])]
def HashSet.contains (borrow : core.borrow.Borrow T Q) (eq : core.cmp.Eq Q)
    (s : HashSet T) (q : Q) : Result Bool :=
  search borrow eq q s.keys

/-- A Rust set can't hold more than Usize.max keys. Abstract states with
more keys fail. The keys of a set are pairwise distinct. -/
@[expose, rust_fun
  "std::collections::hash::set::{std::collections::hash::set::HashSet<@T, @S, @A>}::len"
  (keepParams := [true,false,false])]
def HashSet.len (s : HashSet T) : Result Usize :=
  if h : s.keys.length ≤ Usize.max then
    ok (Usize.ofNatCore s.keys.length (by scalar_tac))
  else fail .maximumSizeExceeded

@[step]
theorem HashSet.len.step_spec (s : HashSet T) (h : s.keys.length ≤ Usize.max) :
    s.len ⦃ n => n.val = s.keys.length ⦄ := by
  simp [len, h]

theorem HashSet.contains.spec [DecidableEq Q] (borrow : core.borrow.Borrow T Q)
    (eq : core.cmp.Eq Q) (s : HashSet T) (q : Q) (key : T → Q)
    (get : ∀ x ∈ s.keys, borrow.borrow x = ok (key x))
    (compare : ∀ x, eq.partialEqInst.eq x q = ok (decide (x = q))) :
    s.contains borrow eq q = ok (decide (q ∈ s.keys.map key)) := by
  obtain ⟨xs⟩ := s
  simp only [contains] at *
  induction xs with
  | nil => simp [search]
  | cons x xs ih =>
    simp only [List.forall_mem_cons] at get
    by_cases h : key x = q
    · simp [search,get.1,compare,h]
    · simp [search,get.1,compare,h,Ne.symm h,ih get.2]

end Aeneas.Std.std.collections.hash.set
