import Std

/-!
Normal control flow of effectful Rust functions.

The compiler generates one block for each regular ULLBC block, leaving
holes for unwinding. Operations are observable labels. Every possible
outcome of a switch is available, even if some of them are infeasible for
particular Rust values. For value semantics use the functional translation.

A view can label or restrict normal edges and select a single iteration or
a region of interest. A finite search is usable as a certificate only after
checking closure. The bound cannot silently truncate the language.
-/

namespace Aeneas.Control

inductive Op where
  | assign (place value : String)
  | call (place invocation : String)
  | tag (text : String)
  | check (text : String)
  | mention (text : String)
  | drop (text : String)
  deriving Repr, DecidableEq

inductive Test where
  | value (operand : String)
  | variant (place : String)
  deriving Repr, DecidableEq

inductive Exit where
  | jump (target : Nat)
  | switch (test : Test) (cases : List (String × Nat)) (fallback : Option Nat)
  | ret
  | abort
  deriving Repr, DecidableEq

structure Block where
  ops : List Op
  exit : Exit
  deriving Repr, DecidableEq

abbrev Program := Array (Option Block)

/-- A choice identifies a case of a multi-way switch, its fallback, or an
unconditional edge. Case labels come from the discriminant or literal. -/
inductive Choice where
  | jump
  | arm (label : String)
  | other
  deriving Repr, DecidableEq

def Exit.edges : Exit → List (Choice × Nat)
  | .jump pc => [(.jump, pc)]
  | .switch _ cases other =>
    cases.map (fun c => (.arm c.1, c.2)) ++
      (match other with | some pc => [(.other, pc)] | none => [])
  | _ => []

structure View (E : Type) where
  entry : Nat := 0
  emit : Nat → Block → List E := fun _ _ => []
  /-- Returning none rules out this outcome (an explicit hypothesis). -/
  onEdge : Nat → Choice → Option (List E) := fun _ _ => some []
  /-- Stop after observing the operations at this site. -/
  stop : Nat → Bool := fun _ => false
  /-- End a single iteration on a back edge to the entry. -/
  iteration : Bool := false

variable {E : Type}

abbrev State (E : Type) := Option Nat × List E

def start (v : View E) : State E := (some v.entry, [])

def next (p : Program) (v : View E) (s : State E) : List (State E) := Id.run do
  let some pc := s.1 | return []
  let some (some b) := p[pc]? | return []
  let out := s.2 ++ v.emit pc b
  if v.stop pc || b.exit == .ret then return [(none, out)]
  return b.exit.edges.filterMap fun (edge, target) => do
    let events ← v.onEdge pc edge
    let dest := if v.iteration && target == v.entry then none else some target
    return (dest, out ++ events)

inductive Reach (p : Program) (v : View E) : State E → Prop where
  | initial : Reach p v (start v)
  | step {s t} : Reach p v s → t ∈ next p v s → Reach p v t

def Returns (p : Program) (v : View E) (word : List E) : Prop :=
  Reach p v (none, word)

variable [DecidableEq E]

private def visit (p : Program) (v : View E) :
    Nat → List (State E) → List (State E) → List (State E)
  | 0, seen, _ => seen
  | _ + 1, seen, [] => seen
  | k + 1, seen, s :: work =>
    if s ∈ seen then visit p v k seen work
    else visit p v k (s :: seen) (next p v s ++ work)

private theorem sound (p : Program) (v : View E) (k : Nat) (seen work : List (State E))
    (hs : ∀ s ∈ seen, Reach p v s) (hw : ∀ s ∈ work, Reach p v s) :
    ∀ s ∈ visit p v k seen work, Reach p v s := by
  induction k generalizing seen work with
  | zero => exact hs
  | succ k ih =>
    cases work with
    | nil => exact hs
    | cons s rest =>
      simp only [List.mem_cons, forall_eq_or_imp] at hw
      rw [visit]
      split
      · exact ih seen rest hs hw.2
      · apply ih
        · intro t h
          rcases List.mem_cons.mp h with rfl | old
          · exact hw.1
          · exact hs _ old
        · intro t h
          rcases List.mem_append.mp h with edge | old
          · exact .step hw.1 edge
          · exact hw.2 _ old

/-- Returns none when closure was not established, including on exhaustion
of the work budget. Visiting a block more than once is allowed. -/
def traces (p : Program) (v : View E) (budget : Nat) : Option (List (List E)) :=
  let seen := visit p v budget [] [start v]
  if start v ∈ seen ∧ ∀ s ∈ seen, ∀ t ∈ next p v s, t ∈ seen then
    some (seen.filterMap fun s => if s.1.isNone then some s.2 else none)
  else none

/-- The entire normal-return language under the given view, including
returns after arbitrarily many transitions. -/
theorem traces_exact {p : Program} {v : View E} {budget : Nat} {table : List (List E)}
    (h : traces p v budget = some table) (w : List E) :
    Returns p v w ↔ w ∈ table := by
  unfold traces at h
  let seen := visit p v budget [] [start v]
  change (if start v ∈ seen ∧ ∀ s ∈ seen, ∀ t ∈ next p v s, t ∈ seen then
    some (seen.filterMap fun s => if s.1.isNone then some s.2 else none) else none) = _ at h
  split at h
  case isFalse => contradiction
  case isTrue closed =>
    have eq (s : State E) : Reach p v s ↔ s ∈ seen := by
      constructor
      · intro r
        induction r with
        | initial => exact closed.1
        | step _ edge ih => exact closed.2 _ ih _ edge
      · exact sound p v budget [] [start v] (by simp) (by simp [Reach.initial]) s
    rw [Returns, eq, ← Option.some.inj h, List.mem_filterMap]
    constructor
    · intro hw
      exact ⟨(none, w), hw, rfl⟩
    · rintro ⟨⟨_ | pc, t⟩, mem, he⟩
      · simp at he
        exact he ▸ mem
      · simp at he

end Aeneas.Control
