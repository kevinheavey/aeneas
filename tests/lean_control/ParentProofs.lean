import Parent

open Aeneas Aeneas.Std Result parent

example (v : alloc.vec.Vec Entry) (i : Std.Usize) :
    choose v i false = ok 7#u64 := by
  simp [choose]

example (v : alloc.vec.Vec Entry) (i : Std.Usize) (h : v.val[i.val]? = none) :
    choose v i true = fail .arrayOutOfBounds := by
  simp [choose, alloc.vec.Vec.index_usize, h]

example (v : alloc.vec.Vec Entry) (i : Std.Usize) (e : Entry)
    (h : v.val[i.val]? = some e) :
    choose v i true = ok (match e.origin with
      | .Local => 7#u64
      | .Shared tag => if tag = 2#u8 ∨ tag = 10#u8 then 0#u64 else 7#u64) := by
  simp [choose, alloc.vec.Vec.index_usize, h]
  cases e.origin with
  | Local => simp
  | Shared tag =>
    simp
    split <;> simp_all
    · decide
    · decide
    · constructor <;> assumption
