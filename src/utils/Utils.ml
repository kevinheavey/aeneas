include Charon.Utils
include Charon.GAstUtils

(** Structural equality with a physical-equality fast path. [phys_eq a b] is
    equivalent to [a = b] but tries the O(1) physical-equality check [a == b]
    first. *)
let phys_eq (a : 'a) (b : 'a) : bool = a == b || a = b

(** Structural inequality with a physical-equality fast path. [phys_neq a b] is
    equivalent to [a <> b] but skips the structural comparison when the values
    are physically identical. *)
let phys_neq (a : 'a) (b : 'a) : bool = (not (a == b)) && a <> b

(** [share x y] is [y], but returns [x] itself if [y] is an exact copy of its
    outermost block (that is, if they have the same constructor and physically
    equal fields).

    Map visitors rebuild everything they go through. By calling this function
    after visiting every node we preserve the sharing of the parts which didn't
    change, which matters when we update large terms and keep the old versions.

    Only use this on immutable data. *)
let share (x : 'a) (y : 'a) : 'a =
  if x == y then x
  else
    let ox = Obj.repr x in
    let oy = Obj.repr y in
    if
      Obj.is_block ox && Obj.is_block oy
      && Obj.tag ox = Obj.tag oy
      && Obj.tag ox < Obj.no_scan_tag
      && Obj.size ox = Obj.size oy
    then
      let rec same i =
        i < 0 || (Obj.field ox i == Obj.field oy i && same (i - 1))
      in
      if same (Obj.size ox - 1) then x else y
    else y
