module
public import Aeneas.Std.IteratorTrace
public import Aeneas.Std.Scalar.WrappingOps.Add
public section

namespace Aeneas.Std
open Result core.iter.traits.iterator core.iter.traits.accum

/-- The iterator method dispatches to `Sum`. A user implementation can
stop early, fail, or use a different accumulator type. -/
@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::sum"]
def core.iter.traits.iterator.Iterator.sum.default {I S T : Type}
    (it : Iterator I T) (inst : core.iter.traits.accum.Sum S T) (i : I) : Result S :=
  inst.sum it i

abbrev core.iter.traits.iterator.Iterator.sum {I S T : Type}
    (it : Iterator I T) (inst : core.iter.traits.accum.Sum S T) :=
  Iterator.sum.default it inst

namespace core.iter.traits.accum

/-- Integer `Sum` folds from zero with inherited overflow checks.
A failure in either the iterator or the addition stops the fold. -/
@[expose]
def sumStep {I T : Type} (it : Iterator I T) (add : T → T → Result T)
    (s : I × T) : Result (ControlFlow (I × T) T) := do
  let (item,next) ← it.next s.1
  match item with
  | none => ok (.done s.2)
  | some x =>
    let total ← add s.2 x
    ok (.cont (next,total))

@[expose]
def integerSum {T I : Type} (zero : T) (add : T → T → Result T) (it : Iterator I T)
    (i : I) : Result T :=
  loop (sumStep it add) (i,zero)

/- Shared references to integers erase to their values. Register the
two distinct Rust impls and their methods. The extractor selects the
wrapping names for crates built without overflow checks. -/
open Lean in
local macro "integer_sum " ty:ident " with " zero:term " and " wrap:ident : command => do
  let n := ty.getId.toString
  let t := n.toLower
  let mk (borrow : Bool) : MacroM (TSyntax `command) := do
    let base := (if borrow then "SumShared" else "Sum") ++ n
    let checked := Name.mkSimple "checked" |>.str base
    let wrapping := Name.mkSimple "wrapping" |>.str base
    let ci := mkIdent checked
    let wi := mkIdent wrapping
    let cf := mkIdent (checked.str "sum")
    let wf := mkIdent (wrapping.str "sum")
    let pat := "core::iter::traits::accum::Sum<" ++ t ++ ", " ++
      (if borrow then "&'a " else "") ++ t ++ ">"
    let method := "core::iter::traits::accum::{" ++ pat ++ "}::sum"
    `(section
      @[expose, rust_fun $(quote method)]
      def $cf {I : Type} (it : Iterator I $ty) : I → Result $ty :=
        integerSum $zero (fun a b => a + b) it
      @[expose, reducible, rust_trait_impl $(quote pat)]
      def $ci : Sum $ty $ty := ⟨$cf⟩
      @[expose]
      def $wf {I : Type} (it : Iterator I $ty) : I → Result $ty :=
        integerSum $zero (fun a b => ok ($wrap a b)) it
      abbrev $wi : Sum $ty $ty := ⟨$wf⟩
      end)
  let owned ← mk false
  let shared ← mk true
  `(section
    $owned:command
    $shared:command
    end)

integer_sum U8 with 0#u8 and UScalar.wrapping_add
integer_sum U16 with 0#u16 and UScalar.wrapping_add
integer_sum U32 with 0#u32 and UScalar.wrapping_add
integer_sum U64 with 0#u64 and UScalar.wrapping_add
integer_sum U128 with 0#u128 and UScalar.wrapping_add
integer_sum Usize with 0#usize and UScalar.wrapping_add
integer_sum I8 with 0#i8 and IScalar.wrapping_add
integer_sum I16 with 0#i16 and IScalar.wrapping_add
integer_sum I32 with 0#i32 and IScalar.wrapping_add
integer_sum I64 with 0#i64 and IScalar.wrapping_add
integer_sum I128 with 0#i128 and IScalar.wrapping_add
integer_sum Isize with 0#isize and IScalar.wrapping_add

end core.iter.traits.accum
end Aeneas.Std
