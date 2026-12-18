import Aeneas.Control.Data

/-!
Decision trees for normal ULLBC edges with scalar or enum tests.

The caller names the observed result place, assigns meanings to its
writes and supplies predicates for switch labels. These are explicit
inputs to the projection. No evaluation of calls or alias analysis is
implied. Every edge must reach a specified cut or a return within the
depth bound. A write to the observed place invalidates its old value
even when there is no interpretation for the new value.
-/
namespace Aeneas.Control.Branches

open Data

inductive Tree (Q A : Type) where
  | leaf (x : A)
  | branch (test : Q) (yes no : Tree Q A)
  deriving DecidableEq, Repr

variable {Q A B : Type}

def Tree.eval (ask : Q → Bool) (result : A → B) : Tree Q A → B
  | .leaf x => result x
  | .branch q y n => if ask q then y.eval ask result else n.eval ask result

inductive Split (Q A : Type) where
  /-- Exactly the two Boolean arms, in compiler order. -/
  | binary (q : Q)
  /-- One predicate per arm. If there is no default edge, supply the
      result for inputs outside the domain of the discriminant. -/
  | multi (qs : List Q) (invalid : Option A := none)

inductive Stop (A : Type) where
  | result
  | value (x : A)

structure Region (Q A : Type) where
  entry : Nat := 0
  stop : Nat → Option (Stop A) := fun _ => none
  result : String := "_0"
  write : Nat → Write → Option A := fun _ _ => none
  split : Nat → Test → List String → Option (Split Q A)

private def chain (arm : Nat → Option (Tree Q A)) :
    List Q → List (String × Nat) → Tree Q A → Option (Tree Q A)
  | [], [], d => some d
  | q :: qs, (_, pc) :: rest, d => do
    return .branch q (← arm pc) (← chain arm qs rest d)
  | _, _, _ => none

private def visit (p : Program) (writes : Table) (r : Region Q A) :
    Nat → Nat → Option A → Option (Tree Q A)
  | 0, _, _ => none
  | fuel+1, pc, prev => do
    let some b ← p[pc]? | none
    let row ← writes.row? pc
    match r.stop pc with
    | some .result => return .leaf (← prev)
    | some (.value x) => return .leaf x
    | none =>
      let v := row.foldl (fun acc w =>
        if w.place == r.result then r.write pc w else acc) prev
      let arm := fun k => visit p writes r fuel k v
      match b.exit with
      | .ret => return .leaf (← v)
      | .jump k => arm k
      | .abort => none
      | .switch t arms other =>
        match ← r.split pc t (arms.map Prod.fst) with
        | .binary q =>
          let ([(yt, y), (nt, n)], none) := (arms, other) | none
          guard (yt == "true" && nt == "false")
          return .branch q (← arm y) (← arm n)
        | .multi qs invalid =>
          let d ← match other, invalid with
            | some k, none => arm k
            | none, some x => some (.leaf x)
            | _, _ => none
          chain arm qs arms d

def project (p : Program) (writes : Table) (r : Region Q A) (fuel : Nat := 32) :=
  visit p writes r fuel r.entry none

end Aeneas.Control.Branches
