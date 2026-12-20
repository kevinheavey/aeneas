import Evaluated

open Aeneas Aeneas.Std Result

example (wide : Bool) : evaluated.select wide =
    ok (if wide then (8#usize, 13#u16, 17#u16, 42#u8)
        else (2#usize, 7#u16, 11#u16, 0#u8)) := by
  cases wide <;> simp [evaluated.select]
