module
public import Aeneas
public import StringPattern.StringPattern
public section

open Aeneas Aeneas.Std core.str.pattern

namespace string_pattern

theorem first_spec (s : Str) (c : Char) :
    first s c ⦃ v => v = (locate [character c] (Slice.val s)).map
      (fun (i,n) => (Str.takeBytes s i, Str.dropBytes s (i+n))) ⦄ := by
  unfold first
  step*

theorem value_spec (s k : Str) :
    value s k ⦃ v => v = (width [Slice.val k] (Slice.val s)).map (Str.dropBytes s) ⦄ := by
  unfold value
  step*

theorem option_spec (s : Str) :
    option s ⦃ v => v = (width [character '/', character '-'] (Slice.val s)).map (Str.dropBytes s) ⦄ := by
  unfold option
  step*
  simpa [Array.make] using v_post

theorem contains_spec (s p : Str) :
    contains s p ⦃ b => b = (locate [Slice.val p] (Slice.val s)).isSome ⦄ := by
  unfold contains
  step*

theorem starts_spec (s p : Str) :
    starts s p ⦃ b => b = (width [Slice.val p] (Slice.val s)).isSome ⦄ := by
  unfold starts
  step*

theorem ends_spec (s p : Str) :
    ends s p ⦃ b => b = (Slice.val p).isSuffixOf (Slice.val s) ⦄ := by
  unfold ends
  step*
  simpa using b_post

theorem trim_spec (s : Str) (chars : Slice Char) :
    trim s chars ⦃ t => t = Str.dropBytes s (skip (chars.val.map character) (Slice.val s)) ⦄ := by
  unfold trim
  step*

theorem equal_spec (s t : Str) :
    equal s t ⦃ b => b = decide ((Slice.val s).map core.str.lowerAscii =
      (Slice.val t).map core.str.lowerAscii) ⦄ := by
  unfold equal
  step*

end string_pattern
