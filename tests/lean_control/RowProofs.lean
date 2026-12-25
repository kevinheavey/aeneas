import Rows

open Aeneas Aeneas.Std Result rows

example (rows : alloc.vec.Vec (Slice Std.U32)) (row column : Std.Usize)
    (s : Slice Std.U32) (h : rows.val[row.val]? = some s) :
    pick_vec rows row column = ok (core.num.U32.wrapping_add
      (s.val[column.val]?.getD 0#u32) 11#u32) := by
  simp [pick_vec, alloc.vec.Vec.index_usize, h, core.slice.Slice.get]
  cases s.val[column.val]? <;> simp

example (rows : Slice (Slice Std.U32)) (row column : Std.Usize)
    (s : Slice Std.U32) (h : rows.val[row.val]? = some s) :
    pick_slice rows row column = ok (core.num.U32.wrapping_add
      (s.val[column.val]?.getD 0#u32) 11#u32) := by
  simp [pick_slice, Slice.index_usize, h, core.slice.Slice.get]
  cases s.val[column.val]? <;> simp

example (rows : alloc.vec.Vec (Slice Std.U32)) (row column : Std.Usize)
    (h : rows.val[row.val]? = none) :
    pick_vec rows row column = fail .arrayOutOfBounds := by
  simp [pick_vec, alloc.vec.Vec.index_usize, h]

example (rows : Slice (Slice Std.U32)) (row column : Std.Usize)
    (h : rows.val[row.val]? = none) :
    pick_slice rows row column = fail .arrayOutOfBounds := by
  simp [pick_slice, Slice.index_usize, h]
