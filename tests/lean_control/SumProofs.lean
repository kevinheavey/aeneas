import SumChecked
import SumWrapping

/- Both direct calls and the default Iterator method inherit the
caller's overflow setting. Intermediate sums also matter. -/
open Aeneas Aeneas.Std

private def overflow {T : Type} (r : Result T) : Bool :=
  match r.match with
  | .vis (.fail .integerOverflow) _ => true
  | _ => false

private def answer {T : Type} (r : Result T) : Option T :=
  match r.match with
  | .ok v => some v
  | _ => none

private def bytes : Slice Std.U8 := .from [255#u8,1#u8,4#u8] (by scalar_tac)

#guard overflow (sum_checked.borrowed bytes)
#guard overflow (sum_checked.direct bytes)
#guard overflow (sum_checked.signed 127#i8 1#i8 (-1)#i8)
#guard overflow (sum_checked.signed (-128)#i8 (-1)#i8 1#i8)
#guard answer (sum_wrapping.borrowed bytes) == some 4#u8
#guard answer (sum_wrapping.direct bytes) == some 4#u8
#guard answer (sum_wrapping.signed 127#i8 1#i8 (-1)#i8) == some 127#i8
#guard answer (sum_wrapping.signed (-128)#i8 (-1)#i8 1#i8) == some (-128)#i8
