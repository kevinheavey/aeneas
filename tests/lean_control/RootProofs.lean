import Roots

open Aeneas.Std Result roots

example (b : Bool) : dep.selected b = ok (!b) := by cases b <;> rfl
example (b : Bool) : dep.Flag.Insts.DepFlip.flip b = ok (!b) := by cases b <;> rfl
