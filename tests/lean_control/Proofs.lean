import Aeneas.Control.Branches
import Control_flow

open Aeneas.Control Control_flow
set_option maxRecDepth 4096
set_option maxHeartbeats 1000000

example : layout_head.size = 8 ∧ layout_head.alignment = 4 ∧
    layout_head.fields = [("tag", 0), ("word", 4)] := by decide +kernel
example : layout_payload.name = "flow::Packed" ∧ layout_payload.size = 5 ∧
    layout_payload.alignment = 1 ∧ layout_payload.fields = [("tag", 0), ("word", 1)] := by
  decide +kernel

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

open Aeneas.Control.Data

example : at? data_fn_adv 0 "_2" =
    some (.binary .and (.move "_3" .u16) (.int .u16 32767)) := by decide

example : at? data_fn_adv 0 "_0" =
    some (.call "core::num::{u16}::checked_add" [.move "_2" .u16, .int .u16 1]) := by decide

example : at? data_fn_fields 0 "_2" = some (.cast .u16 (.move "_3" .u32)) := by decide
example : at? data_fn_fields 0 "_6" =
    some (.binary (.add .panic) (.copy "_5" .u32) (.int .u32 16)) := by decide
example : at? data_fn_fields 0 "_0" = some (.construct "()<u16, u32, i64>" none
    [.move "_2" .u16, .move "_4" .u32, .int .i64 (-7)]) := by decide

example : at? data_fn_indirect 0 "_0" =
    some (.indirect (.move "_3" .other) [.move "_4" .bool]) := by decide
example : at? data_fn_indirect 5 "_0" = none := by decide
example : at? (.ofRows #[some [⟨"x", .use (.bool true)⟩, ⟨"x", .use (.bool false)⟩]]) 0 "x" = none :=
  by decide

private def chunks : Table := .ofChunks 2 #[
  #[some [], some [⟨"x", .use (.bool false)⟩]],
  #[some [⟨"x", .use (.bool true)⟩], none],
  #[some []]]

example : at? chunks 1 "x" = some (.use (.bool false)) ∧
    at? chunks 2 "x" = some (.use (.bool true)) ∧
    chunks.row? 3 = none ∧ chunks.row? 4 = some [] ∧
    chunks.row? 5 = none ∧ chunks.row? 6 = none := by decide +kernel

example : let t := chunks.withRow 2 []
          at? t 1 "x" = some (.use (.bool false)) ∧ at? t 2 "x" = none := by
  decide +kernel

namespace BooleanTests
open Aeneas.Control.Boolean

private def args : Region where
  inputs := [("_1",.input "enabled"),("_2",.input "owner"),("_3",.input "busy")]

example : project bool_fn_allowed args =
    some (.branch (.input "enabled")
      (.branch (.input "owner") (.const true) (.neg (.input "busy"))) (.const false)) := by
  decide +kernel

-- Bounding depth cannot discard the longer successor.
example : project bool_fn_allowed args 4 = none := by decide +kernel
example : project bool_fn_allowed {args with inputs := [("_1",.input "enabled")]} = none :=
  by decide +kernel
example : project bool_fn_allowed {args with inputs := args.inputs ++ args.inputs} = none :=
  by decide +kernel
private def stop (pc : Nat) : Option Output := if pc == 1 then some (.value true) else none

example : project bool_fn_allowed {args with stop := stop} =
    some (.branch (.input "enabled") (.const true) (.const false)) := by decide +kernel

-- An opaque computation invalidates the previous result.
private def unknown : Graph :=
  let row : List Write := [⟨"_0",.use (.bool true)⟩, ⟨"_0",.other "opaque computation"⟩]
  {bool_fn_allowed with writes := data_fn_allowed.withRow 2 row}
example : project unknown args = none := by decide +kernel
example : project bool_fn_guarded args = none := by decide +kernel

private def guarded : Region where
  inputs := [("_1",.input "enabled")]
  external pc w := match pc, w.value with
    | 1, .call "flow::check" [_] => some (.input "ok")
    | _,_ => none

example : project bool_fn_guarded guarded =
    some (.branch (.input "enabled") (.input "ok") (.const false)) := by decide +kernel
example : project {bool_fn_allowed with edge? := fun _ => some (.jump 0)} args 8 = none :=
  by decide +kernel
example : project {bool_fn_allowed with edge? := fun _ => some .other} args = none :=
  by decide +kernel

private def settings : Region where
  inputs := [("_1", .input "ready")]
  external _ w := match w.value with
    | .use (.constant "const ENABLED") => some (.input "enabled")
    | _ => none

example : project bool_fn_configured args = none := by decide +kernel
example : project bool_fn_configured settings =
    some (.branch (.input "enabled") (.input "ready") (.const false)) := by decide +kernel

end BooleanTests

section
open Branches

private def casesOf : Region String Int where
  write _ w := match w.value with
    | .use (.int .u8 n) => some n
    | _ => none
  split _ t keys := match t with
    | .value "copy _1" => some (.multi keys)
    | _ => none

example : project fn_classify data_fn_classify casesOf =
    some (.branch "1u8" (.leaf 42)
      (.branch "3u8" (.leaf 42) (.branch "2u8" (.leaf 72) (.leaf 0)))) := by decide +kernel
example : project fn_classify data_fn_classify casesOf 1 = none := by decide +kernel
example : project fn_classify data_fn_classify
    { casesOf with split := fun _ _ _ => some (.multi ["1u8"]) } = none := by decide +kernel
example : project fn_classify data_fn_classify
    { casesOf with write := fun _ _ => none } = none := by decide +kernel
example : project fn_classify data_fn_classify
    { casesOf with split := fun _ _ _ => some (.binary "flag") } = none := by decide +kernel
end
