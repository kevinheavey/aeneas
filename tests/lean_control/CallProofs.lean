import Calls.Funs

set_option linter.concreteInstances false

open Aeneas Aeneas.Std Result
open calls

theorem skip [Lookup] (x y : Std.U32) :
    install false x y = ok (false,y) := by
  simp [install]

theorem install_eq [oracle : Lookup] (x y : Std.U32) (hit : Bool)
    (found : oracle.read x = ok hit) :
    install true x y = ok (hit,if hit then x else y) := by
  cases hit <;> simp [install,through,query,found]
