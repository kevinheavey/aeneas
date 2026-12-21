import Focus

open Aeneas Aeneas.Std Result focus

private abbrev applyKey := parent.closure.Insts.CoreOpsFunctionFnTupleU8U8.call

example : applyKey false 3#u8 10#u8 = ok 9#u8 := by
  simp [applyKey, parent.closure.Insts.CoreOpsFunctionFnTupleU8U8.call,
    parent.closure.closure.Insts.CoreOpsFunctionFnTupleU8U8.call, UScalar.eq_equiv]
example : applyKey true 3#u8 10#u8 = ok 246#u8 := by
  simp [applyKey, parent.closure.Insts.CoreOpsFunctionFnTupleU8U8.call,
    parent.closure.closure.Insts.CoreOpsFunctionFnTupleU8U8.call, focus.flip, UScalar.eq_equiv]
  rfl
example : second 255#u8 = ok 0#u8 := by rfl
