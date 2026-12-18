import Aeneas.Control.Data

/-!
Short-circuit Boolean expressions in a region of a control projection.

The input is a graph emitted with the -control-boolean option. Use
explicit live-ins at the entry and summaries for named constants and calls. Only
Boolean values of named places are tracked. As with other control views,
the caller must account for aliasing, indirect effects and the meaning of
the predicates. This is useful for isolating a decision inside a function
whose other effects are outside the functional translation.

Both successors of a Boolean switch must reach an exit within the depth
bound. Unsupported writes invalidate the destination even if it held a
known value. A read of an unknown condition or result fails the projection.
-/
namespace Aeneas.Control.Boolean
open Data

inductive Edge where
  | jump (dest : Nat)
  | branch (arg : Arg) (yes no : Nat)
  | ret
  | other
  deriving Repr, DecidableEq

abbrev Edges := Array (Option Edge)

structure Graph where
  writes : Table
  edge? : Nat → Option Edge

def Graph.ofChunks (writes : Table) (width : Nat) (chunks : Array Edges) : Graph where
  writes := writes
  edge? pc := do
    guard (width > 0)
    let page ← chunks[pc / width]?
    page[pc % width]?.join

inductive Expr where
  | const (b : Bool)
  | input (name : String)
  | neg (x : Expr)
  | conj (x y : Expr)
  | disj (x y : Expr)
  | xor (x y : Expr)
  | branch (test yes no : Expr)
  deriving Repr, DecidableEq

def Expr.eval (lookup : String → Bool) : Expr → Bool
  | .const b => b
  | .input name => lookup name
  | .neg x => !(x.eval lookup)
  | .conj x y => x.eval lookup && y.eval lookup
  | .disj x y => x.eval lookup || y.eval lookup
  | .xor x y => x.eval lookup != y.eval lookup
  | .branch x y z => if x.eval lookup then y.eval lookup else z.eval lookup

inductive Output where
  | place (name : String)
  | value (b : Bool)

structure Region where
  entry : Nat := 0
  /-- Observe a place or mark the outcome on entry to a stop block. -/
  stop : Nat → Option Output := fun _ => none
  /-- Result place on a normal return. -/
  result : String := "_0"
  inputs : List (String × Expr) := []
  /-- Bind a call or other non-Boolean computation to an external predicate. -/
  external : Nat → Write → Option Expr := fun _ _ => none

private abbrev Env := List (String × Option Expr)

private def operand (e : Env) : Arg → Option Expr
  | .bool b => some (.const b)
  | .move p .bool | .copy p .bool | .read p .bool => (e.lookup p).join
  | _ => none

private def rhs (r : Region) (pc : Nat) (e : Env) (w : Write) : Option Expr :=
  match w.value with
  | .use (.constant _) => r.external pc w
  | .use a => operand e a
  | .not a => (operand e a).map .neg
  | .binary op a b => do
    let some x := operand e a | r.external pc w
    let some y := operand e b | r.external pc w
    match op with
    | .and => return .conj x y
    | .or => return .disj x y
    | .xor | .ne => return .xor x y
    | .eq => return .neg (.xor x y)
    | _ => none
  | _ => r.external pc w

private def walk (g : Graph) (r : Region) :
    Nat → Nat → Env → Option Expr
  | 0, _, _ => none
  | fuel+1, pc, e => do
    let edge ← g.edge? pc
    let row ← g.writes.row? pc
    match r.stop pc with
    | some (.place name) => (e.lookup name).join
    | some (.value v) => return .const v
    | none =>
      let next := row.foldl (fun acc w => (w.place,rhs r pc acc w) :: acc) e
      match edge with
      | .ret => (next.lookup r.result).join
      | .jump dest => walk g r fuel dest next
      | .branch test yes no => do
        let x ← operand next test
        let y ← walk g r fuel yes next
        let z ← walk g r fuel no next
        return .branch x y z
      | _ => none

/-- Reconstruct a Boolean decision tree. Fuel counts visited blocks on
each path, including an explicit stop block. -/
def project (g : Graph) (r : Region) (fuel : Nat := 32) : Option Expr :=
  if (r.inputs.map Prod.fst).Nodup then
    walk g r fuel r.entry (r.inputs.map fun (k,v) => (k,some v))
  else none

end Aeneas.Control.Boolean
