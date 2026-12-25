import Shared

open Aeneas Aeneas.Std Result shared

variable (dir : Directory) (i : Std.Usize) (test : Bool)

example (h : dir.lookup.val[i.val]? = none) :
    slot dir i test = fail .arrayOutOfBounds := by
  cases test <;> simp [slot, Directory.at, alloc.vec.Vec.index_usize, alloc.vec.Vec.deref,
    core.slice.Slice.get, core.option.Option.is_some_and, h]

example (x : Std.U8) (h : dir.lookup.val[i.val]? = some x) :
    slot dir i test = ok (if test ∧ x = 42#u8 then 43#u8 else x) := by
  cases test <;> by_cases found : x = 42#u8 <;>
    simp [slot, Directory.at, alloc.vec.Vec.index_usize, alloc.vec.Vec.deref, h,
      core.slice.Slice.get,
      core.option.Option.is_some_and,
      slot.closure.Insts.CoreOpsFunctionFnOnceTupleShared2U8Bool.call_once,
      lift, core.convert.num.FromU8Bool.from, found]
  decide

private def expected (tag : Tag) (x : Std.U64) :=
  match tag with
  | .Absent => none
  | _ => some x

example (row : Row) (x : Std.U64) :
    concrete row x = ok (expected row.tag x) := by
  rcases row with ⟨_, tag⟩
  cases tag <;> simp [concrete, expected, core.bool.Bool.then,
    concrete.closure.Insts.CoreOpsFunctionFnOnceTupleU64.call_once]

example (row : Bucket) (x : Std.U64) :
    symbolic row x = ok (expected row.tag x) := by
  rcases row with ⟨_, tag⟩
  cases tag <;> simp [symbolic, expected, core.bool.Bool.then,
    symbolic.closure.Insts.CoreOpsFunctionFnOnceTupleU64.call_once]

variable (table : Columns) (file index : Std.Usize)

example : entry table file none = ok none := by
  simp [entry]

example (h : table.rows.val[file.val]? = none) :
    entry table file (some index) = fail .arrayOutOfBounds := by
  simp [entry, Slice.index_usize, h]

example (row : Slice Std.U8) (h : table.rows.val[file.val]? = some row) :
    entry table file (some index) = ok row.val[index.val]? := by
  cases found : row.val[index.val]? <;>
    simp [entry, Slice.index_usize, core.slice.Slice.get, h, found]
