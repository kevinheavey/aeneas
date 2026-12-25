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

/-- The place of the first entry for a key. -/
@[expose] def place (eq : core.cmp.Eq K) (q : K) : List (K × V) → Result (Option Nat)
  | [] => ok none
  | (k, _) :: entries => do
    let found ← eq.partialEqInst.eq q k
    if found then ok (some 0) else do
      let n ← place eq q entries
      ok (n.map (· + 1))

/-- The entries of a map, and the place of the one for the key. -/
@[rust_type "std::collections::hash::map::OccupiedEntry" (keepParams := [true, true, false])
  (mutRegions := #[0]) (body := .opaque)]
structure OccupiedEntry (K V : Type _) where
  entries : List (K × V)
  place : Nat

/-- The entries of a map, and a key which has none. -/
@[rust_type "std::collections::hash::map::VacantEntry" (keepParams := [true, true, false])
  (mutRegions := #[0]) (body := .opaque)]
structure VacantEntry (K V : Type _) where
  entries : List (K × V)
  key : K

@[rust_type "std::collections::hash::map::Entry" (keepParams := [true, true, false])
  (mutRegions := #[0])]
inductive Entry (K V : Type _) where
  | Occupied : OccupiedEntry K V → Entry K V
  | Vacant : VacantEntry K V → Entry K V

@[expose] def Entry.entries : Entry K V → List (K × V)
  | .Occupied e => e.entries
  | .Vacant e => e.entries

@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, @V, @S, @A>}::entry"
  (keepParams := [true,true,false,false,false])
  (keepTraitClauses := [true,false,false])]
def HashMap.entry (eq : core.cmp.Eq K) (m : HashMap K V) (k : K) :
    Result (Entry K V × (Entry K V → HashMap K V)) := do
  let n ← place eq k m.entries
  let e := match n with
    | none => .Vacant ⟨m.entries, k⟩
    | some n => .Occupied ⟨m.entries, n⟩
  ok (e, fun e => ⟨e.entries⟩)

@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::Entry<'a, @K, @V, @A>}::or_insert"
  (keepParams := [true,true,false])]
def Entry.or_insert (e : Entry K V) (v : V) : Result (V × (V → Entry K V)) :=
  match e with
  | .Vacant e => ok (v, fun v => .Occupied ⟨(e.key, v) :: e.entries, 0⟩)
  | .Occupied e => match e.entries[e.place]? with
    | none => fail .panic
    | some (k, v) => ok (v, fun v => .Occupied ⟨e.entries.set e.place (k, v), e.place⟩)

@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::OccupiedEntry<'a, @K, @V, @A>}::into_mut"
  (keepParams := [true,true,false])]
def OccupiedEntry.into_mut (e : OccupiedEntry K V) :
    Result (V × (V → OccupiedEntry K V)) :=
  match e.entries[e.place]? with
  | none => fail .panic
  | some (k, v) => ok (v, fun v => ⟨e.entries.set e.place (k, v), e.place⟩)

/-- The entry that we give back only stands for the entries of the map: they
contain the new one. -/
@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::VacantEntry<'a, @K, @V, @A>}::insert"
  (keepParams := [true,true,false])]
def VacantEntry.insert (e : VacantEntry K V) (v : V) :
    Result (V × (V → VacantEntry K V)) :=
  ok (v, fun v => ⟨(e.key, v) :: e.entries, e.key⟩)

/-- `or_insert` is a match which uses these two functions. -/
theorem Entry.or_insert_eq (e : Entry K V) (v : V) :
    (do
      let (w, back) ← e.or_insert v
      ok (w, fun x => (back x).entries)) =
    (match e with
    | .Occupied e => do
      let (w, back) ← e.into_mut
      ok (w, fun x => (back x).entries)
    | .Vacant e => do
      let (w, back) ← e.insert v
      ok (w, fun x => (back x).entries)) := by
  cases e with
  | Vacant e => simp [or_insert, VacantEntry.insert, entries]
  | Occupied e =>
    simp only [or_insert, OccupiedEntry.into_mut]
    split <;> simp [entries]

theorem place.spec [DecidableEq K] (eq : core.cmp.Eq K) (q : K) (entries : List (K × V))
    (compare : ∀ x, eq.partialEqInst.eq q x = ok (decide (q = x))) :
    place eq q entries = ok (entries.findIdx? (fun e => decide (q = e.1))) := by
  induction entries with
  | nil => simp [place]
  | cons e entries ih =>
    obtain ⟨k, v⟩ := e
    have same := compare k
    by_cases h : q = k
    · subst h
      simp only [decide_true] at same
      simp [place, same, List.findIdx?_cons]
    · simp [place, same, h, ih, List.findIdx?_cons]

private theorem find_set [DecidableEq K] (q : K) (w : V) (k : K) :
    ∀ (entries : List (K × V)) (n : Nat), entries.findIdx? (fun e => decide (q = e.1)) = some n →
      ((entries.set n (q, w)).find? (fun e => decide (k = e.1))).map Prod.snd =
        if k = q then some w else (entries.find? (fun e => decide (k = e.1))).map Prod.snd := by
  intro entries
  induction entries with
  | nil => intro n h; simp at h
  | cons e entries ih =>
    intro n found
    rw [List.findIdx?_cons] at found
    by_cases h : q = e.1
    · simp only [h, decide_true, ite_true, Option.some.injEq] at found
      subst found
      by_cases c : k = q
      · simp [c]
      · have c' : ¬k = e.1 := h ▸ c
        simp [c, c']
    · simp only [h, decide_false, Bool.false_eq_true, ite_false, Option.map_eq_some_iff] at found
      obtain ⟨m, hm, rfl⟩ := found
      simp only [List.set_cons_succ, List.find?_cons]
      by_cases c : k = e.1
      · have : ¬k = q := fun x => h (x ▸ c)
        simp [c, show ¬e.1 = q from fun x => h x.symm]
      · simp only [c, decide_false]
        exact ih m hm

/-- `entry` and then `or_insert`: the value that is already there, or the new
one. What is written there is the value of the key from then on. -/
theorem HashMap.entry_or_insert.spec [DecidableEq K] (eq : core.cmp.Eq K) (m : HashMap K V) (q : K) (v : V)
    (compare : ∀ x, eq.partialEqInst.eq q x = ok (decide (q = x))) :
    ∃ e put, m.entry eq q = ok (e, fun e => ⟨e.entries⟩) ∧
      e.or_insert v = ok (((m.entries.find? (fun e => decide (q = e.1))).map Prod.snd).getD v, put) ∧
      ∀ w k, ((put w).entries.find? (fun e => decide (k = e.1))).map Prod.snd =
        if k = q then some w else (m.entries.find? (fun e => decide (k = e.1))).map Prod.snd := by
  obtain ⟨entries⟩ := m
  cases found : entries.findIdx? (fun e => decide (q = e.1)) with
  | none =>
    refine ⟨.Vacant ⟨entries, q⟩, fun v => .Occupied ⟨(q, v) :: entries, 0⟩, ?_, ?_, fun w k => ?_⟩
    · simp [HashMap.entry, place.spec eq q entries compare, found]
    · have none_ : entries.find? (fun e => decide (q = e.1)) = none := by simpa using found
      simp [Entry.or_insert, none_]
    · by_cases h : k = q <;> simp [Entry.entries, h]
  | some n =>
    obtain ⟨lt, here, before⟩ := List.findIdx?_eq_some_iff_getElem.1 found
    have key : q = entries[n].1 := by simpa using here
    have first : entries.find? (fun e => decide (q = e.1)) = some entries[n] :=
      List.find?_eq_some_iff_getElem.2 ⟨here, n, lt, rfl, fun j hj => by simpa using before j hj⟩
    refine ⟨.Occupied ⟨entries, n⟩, fun v => .Occupied ⟨entries.set n (q, v), n⟩, ?_, ?_, fun w k => ?_⟩
    · simp [HashMap.entry, place.spec eq q entries compare, found]
    · simp [Entry.or_insert, first, List.getElem?_eq_getElem lt, ← key]
    · exact find_set q w k entries n found

@[expose, rust_fun
  "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, @V, @S, @A>}::contains_key"
  (keepParams := [true,true,false,false,true,false])
  (keepTraitClauses := [false,false,false,true,false,true])]
def HashMap.contains_key (borrow : core.borrow.Borrow K Q) (eq : core.cmp.Eq Q)
    (m : HashMap K V) (q : Q) : Result Bool := do
  let found ← search borrow eq q m.entries
  ok found.isSome

end Aeneas.Std.std.collections.hash.map
