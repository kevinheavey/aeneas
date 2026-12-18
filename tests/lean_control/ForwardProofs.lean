import Forward

open Aeneas Aeneas.Std Result forward

private def expected (a b c : Bool) (old : Option Std.U8)
    (ask : Std.U8 → Result Bool) (send : Std.U8 → Result Unit) :
    Result (Bool × Std.U8) := do
  if a && (b || c) then ok (true, 1#u8)
  else
    let hit ← match old with
      | none => ok false
      | some v => if b then ask v else ok false
    if hit || (c && !a) then
      let _ ← match old with
        | none => ok ()
        | some v => send v
      ok (false, if hit then 2#u8 else 3#u8)
    else ok (true, 4#u8)

-- Failures and side effects in callbacks must stay on the same paths.
example (a b c : Bool) (old : Option Std.U8) (dst : Std.U8)
    (ask : Std.U8 → Result Bool) (send : Std.U8 → Result Unit) :
    update (BuiltinFn ..) (BuiltinFnOnce ..) a b c old dst ask send =
      expected a b c old ask send := by
  cases a <;> cases b <;> cases c <;> cases old <;>
    simp [update, expected, BuiltinFn, BuiltinFnOnce]
  all_goals
    congr 1
    funext hit
    cases hit <;> simp

example (bit : Bool) :
    backedge_loop.body bit = ok (if bit then .cont false else .done false) := by
  cases bit <;> rfl

example : bands 1#u32 = ok (some (1#u32, 0#u32)) := by
  simp [bands]
  rw [show 1#u32 - 1#u32 = ok 0#u32 by rfl, bind_ok]

example : bands 18#u32 = ok (some (6#u32, 2#u32)) := by
  simp [bands]
  rw [show 18#u32 - 16#u32 = ok 2#u32 by rfl, bind_ok]

example : bands 24#u32 = ok none := by simp [bands]
example : bands 43#u32 = ok none := by simp [bands]
example : bands 42#u32 = ok (some (12#u32, 2#u32)) := by
  simp [bands]
  rw [show 42#u32 - 40#u32 = ok 2#u32 by rfl, bind_ok]

example (old : Bool) (n : Std.U32) :
    sticky old n = ok (if old || decide (n.val < 4) then (true, 0#u32) else (false, n)) := by
  cases old <;> by_cases h : n.val < 4 <;> simp [sticky, h]
