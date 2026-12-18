import Aeneas.Control

/-!
Operand observations for the normal control-flow projection.
Each row corresponds to a basic block, in source order. A missing row is an
unwind block. Only assignments and calls write a result. The companion
control program retains drop, assertion, discriminant and branch events.

This is syntax, with explicit fallbacks for unmodeled values. Places and
callee names are identifiers. No identification of aliases or execution of
an opaque operation is implied by observing it.
-/
namespace Aeneas.Control.Data

/-- The layout chosen for a struct by the compiler on one target.
Field offsets are measured in bytes in declaration order. This makes no
claim about a different compiler, configuration or target. -/
structure Layout where
  name : String
  target : String
  size : Nat
  alignment : Nat
  fields : List (String × Nat)
  deriving Repr, DecidableEq

inductive Scalar where
  | bool | char
  | u8 | u16 | u32 | u64 | u128 | usize
  | i8 | i16 | i32 | i64 | i128 | isize
  | f16 | f32 | f64 | f128
  | other
  deriving Repr, DecidableEq

inductive Arg where
  | copy (place : String) (ty : Scalar)
  | move (place : String) (ty : Scalar)
  | read (place : String) (ty : Scalar)
  | int (ty : Scalar) (n : Int)
  | bool (value : Bool)
  | constant (text : String)
  deriving Repr, DecidableEq

inductive Overflow where
  | panic | ub | wrap
  deriving Repr, DecidableEq

inductive Bin where
  | xor | and | or | eq | lt | le | ne | ge | gt | cmp
  | add (mode : Overflow)
  | sub (mode : Overflow)
  | mul (mode : Overflow)
  | div (mode : Overflow)
  | rem (mode : Overflow)
  | shl (mode : Overflow)
  | shr (mode : Overflow)
  deriving Repr, DecidableEq

inductive Rhs where
  | use (arg : Arg)
  | not (arg : Arg)
  | neg (mode : Overflow) (arg : Arg)
  | cast (ty : Scalar) (arg : Arg)
  | binary (op : Bin) (left right : Arg)
  | array (args : List Arg)
  | construct (ty : String) (variant : Option Nat) (fields : List Arg)
  | call (callee : String) (args : List Arg)
  | indirect (callee : Arg) (args : List Arg)
  | other (text : String)
  deriving Repr, DecidableEq

structure Write where
  place : String
  value : Rhs
  deriving Repr, DecidableEq

abbrev Rows := Array (Option (List Write))

/-- Index the generated chunks directly. Concatenating every chunk forces
kernel reduction of large array appends even to inspect a single block. -/
structure Table where
  row? : Nat → Option (List Write)

def Table.ofChunks (width : Nat) (chunks : Array Rows) : Table where
  row? pc := do
    guard (width > 0)
    let page ← chunks[pc / width]?
    page[pc % width]?.join

def Table.ofRows (rows : Rows) : Table where
  row? pc := rows[pc]?.join

def Table.withRow (t : Table) (pc : Nat) (row : List Write) : Table where
  row? i := if pc == i then some row else t.row? i

/-- Resolve a single definition. Ambiguous writes (including a reassignment
within a block) require reasoning about the ordered list instead. -/
def at? (table : Table) (pc : Nat) (place : String) : Option Rhs := do
  let row ← table.row? pc
  let [write] := row.filter (·.place == place) | none
  return write.value

end Aeneas.Control.Data
