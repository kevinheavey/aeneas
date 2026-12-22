module
public import Aeneas.Std.HashSet
public section

/-! Reading from a standard map. As for the standard sets, the keys must
implement lawful pure Eq and Hash, with the same equality on borrowed
keys. The choice of hasher, bucket layout, probe order and allocation are
not observable through these operations. -/
namespace Aeneas.Std.std.collections.hash.map

open Result

/-- The entries, in an unspecified order. The keys of the maps built by
Rust are pairwise distinct: proofs can take this as an hypothesis. -/
@[rust_type "std::collections::hash::map::HashMap" (keepParams := [true, true, false, false])]
structure HashMap (K V : Type _) where
  entries : List (K × V)

variable {K V Q : Type _}

/-- A Rust map can't hold more than Usize.max entries. Abstract states
with more entries fail. -/
@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, @V, @S, @A>}::len"
  (keepParams := [true,true,false,false])]
def HashMap.len (m : HashMap K V) : Result Usize :=
  if h : m.entries.length ≤ Usize.max then
    ok (Usize.ofNatCore m.entries.length (by scalar_tac))
  else fail .maximumSizeExceeded

@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, @V, @S, @A>}::is_empty"
  (keepParams := [true,true,false,false])]
def HashMap.is_empty (m : HashMap K V) : Result Bool :=
  ok m.entries.isEmpty

@[expose] def search (borrow : core.borrow.Borrow K Q) (eq : core.cmp.Eq Q) (q : Q) :
    List (K × V) → Result (Option V)
  | [] => ok none
  | (k, v) :: entries => do
    let k ← borrow.borrow k
    let found ← eq.partialEqInst.eq q k
    if found then ok (some v) else search borrow eq q entries

@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, @V, @S, @A>}::get"
  (keepParams := [true,true,false,false,true,false])
  (keepTraitClauses := [false,false,false,true,false,true])]
def HashMap.get (borrow : core.borrow.Borrow K Q) (eq : core.cmp.Eq Q)
    (m : HashMap K V) (q : Q) : Result (Option V) :=
  search borrow eq q m.entries

@[step]
theorem HashMap.len.step_spec (m : HashMap K V) (h : m.entries.length ≤ Usize.max) :
    m.len ⦃ n => n.val = m.entries.length ⦄ := by
  simp [len, h]

/-- With a pure lawful equality, get returns the first entry for the key,
which is the only one if the keys are distinct. -/
theorem HashMap.get.spec [DecidableEq Q] (borrow : core.borrow.Borrow K Q)
    (eq : core.cmp.Eq Q) (m : HashMap K V) (q : Q) (key : K → Q)
    (get : ∀ e ∈ m.entries, borrow.borrow e.1 = ok (key e.1))
    (compare : ∀ x, eq.partialEqInst.eq q x = ok (decide (q = x))) :
    m.get borrow eq q =
      ok ((m.entries.find? (fun e => decide (q = key e.1))).map Prod.snd) := by
  obtain ⟨entries⟩ := m
  simp only [HashMap.get] at *
  induction entries with
  | nil => simp [search]
  | cons e entries ih =>
    obtain ⟨k, v⟩ := e
    simp only [List.forall_mem_cons] at get
    by_cases h : q = key k
    · subst h
      have same := compare (key k)
      simp [search, get.1, same]
    · simp [search, get.1, compare, h, ih get.2]

end Aeneas.Std.std.collections.hash.map
