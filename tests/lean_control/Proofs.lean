import Control_flow

open Aeneas.Control Control_flow
set_option maxRecDepth 4096
set_option maxHeartbeats 1000000

private def logCalls : View String where
  emit _ b := b.ops.filterMap fun op =>
    match op with
    | .call _ name => some name
    | _ => none

example (word : List String) :
    Returns fn_choose logCalls word ↔ word ∈ [[], ["flow::classify(move _4)"]] := by
  apply traces_exact (budget := 12)
  decide

example : traces fn_choose logCalls 1 = none := by decide

private def arms : View Choice where
  onEdge _ c := some (if c == .jump then [] else [c])

-- 1 and 3 share a target. Both labels survive, as does the default case.
example : traces fn_classify arms 20 =
    some [[.other], [.arm "2u8"], [.arm "3u8"], [.arm "1u8"]] := by decide

-- The abstraction does not assume repeated reads of a flag agree.
example : traces fn_cycle arms 10 = none := by decide
example : traces fn_cycle { arms with entry := 1, iteration := true } 10 =
    some [[.arm "false"], [.arm "true"]] := by decide
example : traces fn_cycle logCalls 10 = some [[]] := by decide
