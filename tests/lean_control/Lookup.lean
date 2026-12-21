module
public import Calls.Types
@[expose] public section

set_option linter.concreteInstances false

open Aeneas Aeneas.Std

namespace calls

class Lookup where
  read : Std.U32 → Result Bool

def query [model : Lookup] (x : Std.U32) : Result Bool := model.read x

end calls
