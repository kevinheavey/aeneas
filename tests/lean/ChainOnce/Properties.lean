module
public import ChainOnce.ChainOnce
public section

open Aeneas Aeneas.Std Result
open core.iter.traits.iterator core.iter.adapters.chain
namespace chain_once

-- Each side yields None and then a distinct value. Only the right side
-- can be polled again after that first None.
private def resumes (x : Nat) : Iterator Bool Nat where
  next seen := ok (if seen then some x else none, true)

example (a b : Nat) : Chain.next (resumes a) (resumes b) ⟨some false, false⟩ =
    ok (none, ⟨none, true⟩) := by simp [Chain.next, resumes]

example (a b : Nat) : Chain.next (resumes a) (resumes b) ⟨none, true⟩ =
    ok (some b, ⟨none, true⟩) := by simp [Chain.next, resumes]

end chain_once
