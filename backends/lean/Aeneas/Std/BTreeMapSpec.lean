module
public import Aeneas.Std.BTreeMap
public section

/-! Relate insertion and both predecessor queries to a single cut of
the sorted keys. The key projection only needs to describe comparison.
Distinct stored keys can have the same projection as a query. -/
namespace Aeneas.Std.alloc.collections.btree.map
open Result
variable {K V : Type}

/-- A numeric observation of an order, for example an unsigned address
or the first component of a record ordered by address. -/
def Compares (ord : core.cmp.Ord K) (f : K → Nat) : Prop :=
  ∀ k q, ord.cmp k q = ok (compare (f k) (f q))

def Ordered (f : K → Nat) (xs : List (K × V)) : Prop :=
  xs.Pairwise fun a b => f a.1 < f b.1

structure Cut (f : K → Nat) (q : K) (xs left : List (K × V))
    (hit : Option (K × V)) (right : List (K × V)) : Prop where
  join : xs = left ++ hit.toList ++ right
  before : ∀ e ∈ left, f e.1 < f q
  equal : ∀ e ∈ hit, f e.1 = f q
  after : ∀ e ∈ right, f q < f e.1

/-- Range checks compare keys by their order. Equal excluded bounds
panic even if the query uses two different representations of one key. -/
theorem validate.equal {ord : core.cmp.Ord K} {f : K → Nat} (law : Compares ord f)
    {a b : K} (eq : f a = f b) :
    validate ord (.Excluded a) (.Excluded b) = fail .panic ∧
    validate ord (.Included a) (.Excluded b) = ok () ∧
    validate ord (.Excluded a) (.Included b) = ok () ∧
    validate ord (.Included a) (.Included b) = ok () := by
  simp [validate,law a b,Nat.compare_eq_eq.mpr eq]

theorem split.spec {ord : core.cmp.Ord K} {f : K → Nat} (law : Compares ord f)
    (q : K) {xs : List (K × V)} (sorted : Ordered f xs) :
    ∃ l h r, split (core.borrow.Borrow.Blanket K) ord q xs = ok (l,h,r) ∧ Cut f q xs l h r := by
  induction xs with
  | nil => exact ⟨[],none,[],rfl,rfl,by simp,by simp,by simp⟩
  | cons e xs ih =>
    obtain ⟨head,rest⟩ := List.pairwise_cons.mp sorted
    simp only [split,core.borrow.Borrow.Blanket.borrow,bind_ok,law e.1 q]
    rcases Nat.lt_trichotomy (f e.1) (f q) with lt|eq|gt
    · obtain ⟨l,h,r,run,cut⟩ := ih rest
      simp only [Nat.compare_eq_lt.mpr lt,run,bind_ok]
      refine ⟨e::l,h,r,rfl,by simp [cut.join],?_,cut.equal,cut.after⟩
      intro a ha
      rcases List.mem_cons.mp ha with rfl|mem
      · exact lt
      · exact cut.before _ mem
    · simp only [Nat.compare_eq_eq.mpr eq]
      refine ⟨[],some e,xs,rfl,rfl,by simp,by simp [eq],?_⟩
      exact fun a ha => eq ▸ head a ha
    · simp only [Nat.compare_eq_gt.mpr gt]
      refine ⟨[],none,e::xs,rfl,rfl,by simp,by simp,?_⟩
      intro a ha
      rcases List.mem_cons.mp ha with rfl|mem
      · exact gt
      · exact Nat.lt_trans gt (head a mem)

/-- A strict upper bound stops at the very key that splits the map
during insertion, whether or not an equal key already exists. -/
theorem between.exclusive {ord : core.cmp.Ord K} {f : K → Nat} (law : Compares ord f)
    {q : K} {xs l r : List (K × V)} {h : Option (K × V)} (cut : Cut f q xs l h r) :
    between (core.borrow.Borrow.Blanket K) ord .Unbounded (.Excluded q) xs = ok l := by
  obtain ⟨rfl,prior,same,later⟩ := cut
  induction l with
  | nil =>
    cases h with
    | some e =>
      have eq := same e rfl
      simp [between,above,below,core.borrow.Borrow.Blanket.borrow,law e.1 q,eq]
    | none =>
      cases r with
      | nil => rfl
      | cons e r =>
        have gt := later e (by simp)
        simp [between,above,below,core.borrow.Borrow.Blanket.borrow,law e.1 q,
          Nat.compare_eq_gt.mpr gt]
  | cons e l ih =>
    have lt := prior e (by simp)
    have tail := ih (fun a ha => prior a (by simp [ha]))
    rw [List.append_assoc] at tail
    simp [between,above,below,core.borrow.Borrow.Blanket.borrow,law e.1 q,
      Nat.compare_eq_lt.mpr lt,tail]

private theorem remaining {ord : core.cmp.Ord K} {f : K → Nat} (law : Compares ord f)
    {q : K} {xs : List (K × V)} (later : ∀ a ∈ xs, f q < f a.1) :
    between (core.borrow.Borrow.Blanket K) ord .Unbounded (.Included q) xs = ok [] := by
  cases xs with
  | nil => rfl
  | cons e es =>
    have gt := later e (by simp)
    simp [between,above,below,core.borrow.Borrow.Blanket.borrow,law e.1 q,Nat.compare_eq_gt.mpr gt]

theorem between.inclusive {ord : core.cmp.Ord K} {f : K → Nat} (law : Compares ord f)
    {q : K} {xs l r : List (K × V)} {h : Option (K × V)} (cut : Cut f q xs l h r) :
    between (core.borrow.Borrow.Blanket K) ord .Unbounded (.Included q) xs = ok (l ++ h.toList) := by
  obtain ⟨rfl,prior,same,later⟩ := cut
  induction l with
  | nil =>
    cases h with
    | some e =>
      have eq := same e rfl
      simp [between,above,below,core.borrow.Borrow.Blanket.borrow,law e.1 q,eq,remaining law later]
    | none => exact remaining law later
  | cons e l ih =>
    have lt := prior e (by simp)
    have tail := ih (fun a ha => prior a (by simp [ha]))
    rw [List.append_assoc] at tail
    simp [between,above,below,core.borrow.Borrow.Blanket.borrow,law e.1 q,
      Nat.compare_eq_lt.mpr lt,tail]

theorem Cut.sorted {f : K → Nat} {q : K} {xs l r : List (K × V)}
    {h : Option (K × V)} (cut : Cut f q xs l h r) (sorted : Ordered f xs)
    (v : V) : Ordered f (l ++ ((h.map Prod.fst).getD q,v) :: r) := by
  have stored : f ((h.map Prod.fst).getD q) = f q := by
    cases h with
    | none => rfl
    | some e => exact cut.equal e rfl
  rw [Ordered,cut.join,List.pairwise_append,List.pairwise_append] at sorted
  rw [Ordered,List.pairwise_append,List.pairwise_cons]
  refine ⟨sorted.1.1,⟨?_,sorted.2.1⟩,?_⟩
  · intro a ha
    exact stored.symm ▸ cut.after a ha
  · intro a ha b hb
    have lt := cut.before a ha
    rcases List.mem_cons.mp hb with rfl|mem
    · exact stored.symm ▸ lt
    · exact Nat.lt_trans lt (cut.after b mem)

/-- Range and insertion agree at the boundary. This also describes a
replacement: the old value is returned and the original key survives. -/
theorem BTreeMap.boundary {A : Type} (a : core.alloc.AllocatorClone A)
    {ord : core.cmp.Ord K} {f : K → Nat} (law : Compares ord f)
    (m : BTreeMap K V A) (q : K) (sorted : Ordered f m.entries)
    (fresh : m.allocated = false → m.entries = [])
    (size : m.entries.length ≤ Usize.max) :
    ∃ l h r, Cut f q m.entries l h r ∧
      BTreeMap.range a ord (core.borrow.Borrow.Blanket K) ord (core.ops.range.BoundsRangeTo K)
        m ⟨q⟩ = ok ⟨l⟩ ∧
      BTreeMap.range a ord (core.borrow.Borrow.Blanket K) ord (core.ops.range.BoundsRangeToInclusive K)
        m ⟨q⟩ = ok ⟨l ++ h.toList⟩ ∧
      ∀ v, (h.isSome ∨ m.entries.length < Usize.max) →
        BTreeMap.insert a ord m q v =
          ok (h.map Prod.snd,⟨l ++ ((h.map Prod.fst).getD q,v) :: r,true⟩) := by
  obtain ⟨l,h,r,run,cut⟩ := split.spec law q sorted
  refine ⟨l,h,r,cut,?_,?_,?_⟩
  · cases has : m.allocated
    · rw [fresh has] at run
      simp [split] at run
      simp [BTreeMap.range,has,run.1]
    · simp [BTreeMap.range,has,core.ops.range.BoundsRangeTo.start_bound,
        core.ops.range.BoundsRangeTo.end_bound,validate,between.exclusive law cut]
  · cases has : m.allocated
    · rw [fresh has] at run
      simp [split] at run
      simp [BTreeMap.range,has,run.1,run.2.1]
    · simp [BTreeMap.range,has,core.ops.range.BoundsRangeToInclusive.start_bound,
        core.ops.range.BoundsRangeToInclusive.end_bound,validate,between.inclusive law cut]
  · intro v enough
    have fit : l.length + (r.length + 1) ≤ Usize.max := by
      rw [cut.join] at enough size
      cases h <;> simp at enough size
      · omega
      · omega
    simp [BTreeMap.insert,run,fit]

end Aeneas.Std.alloc.collections.btree.map
