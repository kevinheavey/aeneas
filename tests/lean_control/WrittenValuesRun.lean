import WrittenValues

/-! Evaluate the functions of `written_values.rs`: see `check.sh`. -/
open Aeneas Aeneas.Std
def row (l : List U64) (h : l.length ≤ Usize.max) : Aeneas.Std.Slice U64 := Slice.from l h
def tableInput : Aeneas.Std.Slice (Aeneas.Std.Slice U64) :=
  Slice.from [row [1#u64, 2#u64, 3#u64] (by simp; scalar_tac),
    row [4#u64, 5#u64, 6#u64] (by simp; scalar_tac),
    row [6#u64, 7#u64, 8#u64, 9#u64] (by simp; scalar_tac)] (by simp; scalar_tac)
def flatInput : alloc.vec.Vec U64 :=
  ⟨Slice.from [1#u64, 2#u64, 3#u64, 4#u64, 5#u64] (by simp; scalar_tac)⟩
def printed {T : Type} (what : String) (r : Result T) (text : T → String) : IO Unit :=
  match r.match with
  | .ok x => IO.println s!"{what} {text x}"
  | _ => IO.println s!"{what} failed"
def runTable (n : String) (f : Aeneas.Std.Slice (Aeneas.Std.Slice U64) → Result (Aeneas.Std.Slice (Aeneas.Std.Slice U64))) :=
  printed s!"table.{n}" (f tableInput) (fun t => toString (t.val.map (·.val.map (·.val))))
def runFlat (n : String) (f : alloc.vec.Vec U64 → Result (alloc.vec.Vec U64)) :=
  printed s!"flat.{n}" (f flatInput) (fun v => toString (v.val.map (·.val)))
#eval runTable "index" written_values.table.index
#eval runTable "index_loop" written_values.table.index_loop
#eval runTable "nested_loops" written_values.table.nested_loops
#eval runTable "early_exit" written_values.table.early_exit
#eval runTable "enumerate" written_values.table.enumerate
#eval runTable "zip" written_values.table.zip
#eval runTable "zip_short" written_values.table.zip_short
#eval runTable "returned_row" written_values.table.returned_row
#eval runTable "get_mut" written_values.table.get_mut
#eval runTable "through_trait" written_values.table.through_trait
#eval runTable "method" written_values.table.method
#eval runTable "skipped_rows" written_values.table.skipped_rows
#eval runFlat "zip" written_values.flat.zip
#eval runFlat "loops_in_a_row" written_values.flat.loops_in_a_row
#eval runFlat "struct_loops" written_values.flat.struct_loops
#eval runFlat "matched" written_values.flat.matched
#eval runFlat "slice_pattern" written_values.flat.slice_pattern
#eval runFlat "constructors" written_values.flat.constructors
#eval runFlat "closure_early_return" written_values.flat.closure_early_return
#eval runFlat "closure_by_value" written_values.flat.closure_by_value
#eval runFlat "nested_closures" written_values.flat.nested_closures
#eval runFlat "skipped" written_values.flat.skipped
#eval runFlat "question" written_values.flat.question
#eval runFlat "arms" written_values.flat.arms
#eval runFlat "pieces" written_values.flat.pieces
#eval runFlat "pieces_in_loop" written_values.flat.pieces_in_loop
#eval runFlat "runs" written_values.flat.runs
#eval runFlat "local_closure" written_values.flat.local_closure
#eval runFlat "optional" written_values.flat.optional
#eval runFlat "two_iterators" written_values.flat.two_iterators
#eval runFlat "three_iterators" written_values.flat.three_iterators
#eval runFlat "leave_first" written_values.flat.leave_first
#eval runFlat "loops_then_leave" written_values.flat.loops_then_leave
#eval runFlat "zip_both" written_values.flat.zip_both
#eval runFlat "zip_three" written_values.flat.zip_three
#eval runFlat "zip_leaves" written_values.flat.zip_leaves
#eval runFlat "chunks" written_values.flat.chunks
#eval runFlat "zip_chunks" written_values.flat.zip_chunks
#eval runFlat "collected" written_values.flat.collected
#eval runFlat "collected_pieces" written_values.flat.collected_pieces
#eval runFlat "collected_in_loop" written_values.flat.collected_in_loop
#eval runFlat "passed_on" written_values.flat.passed_on
#eval runFlat "two_passed" written_values.flat.two_passed
#eval runFlat "passed_slot" written_values.flat.passed_slot
#eval runFlat "passed_borrow" written_values.flat.passed_borrow
#eval runFlat "chars" written_values.flat.chars
#eval runFlat "passed_dyn" written_values.flat.passed_dyn
#eval runFlat "escapes" written_values.flat.escapes
#eval runFlat "sinks" written_values.flat.sinks
#eval runFlat "optional_outputs" written_values.flat.optional_outputs
#eval runFlat "changed_in_place" written_values.flat.changed_in_place
#eval runFlat "after_exits" written_values.flat.after_exits
#eval runFlat "outer_items" written_values.flat.outer_items
#eval runFlat "branches_in_loops" written_values.flat.branches_in_loops
#eval runFlat "partly_moved" written_values.flat.partly_moved
#eval runFlat "callbacks_with_mut_args" written_values.flat.callbacks_with_mut_args
#eval runFlat "iterators_over_fields" written_values.flat.iterators_over_fields
#eval runFlat "no_width" written_values.flat.no_width
