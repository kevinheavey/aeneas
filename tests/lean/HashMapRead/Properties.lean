module
public import Aeneas
public import HashMapRead.HashMapRead
public section

open Aeneas Aeneas.Std Result

namespace hash_map_read

abbrev Map := std.collections.hash.map.HashMap Std.U32 Std.U64

/-- The value of the first entry for a key -/
@[expose] def value (m : Map) (k : Std.U32) : Option Std.U64 :=
  (m.entries.find? (fun e => decide (k = e.1))).map Prod.snd

theorem map_len_spec (m : Map) (h : m.entries.length ≤ Std.Usize.max) :
    map_len m ⦃ n => n.val = m.entries.length ⦄ := by
  unfold map_len
  step*

theorem map_is_empty_spec (m : Map) :
    map_is_empty m = ok m.entries.isEmpty := by
  rfl

theorem map_get_spec (m : Map) (k : Std.U32) : map_get m k = ok (value m k) := by
  unfold map_get value
  apply std.collections.hash.map.HashMap.get.spec (key := id)
  · intro e _
    rfl
  · intro x
    simp [core.cmp.impls.PartialEqU32.eq]

theorem map_get_or_spec (m : Map) (k : Std.U32) (other : Std.U64) :
    map_get_or m k other = ok ((value m k).getD other) := by
  have get := map_get_spec m k
  unfold map_get at get
  unfold map_get_or
  rw [get]
  cases m with | mk entries =>
  cases entries with
  | nil => simp [std.collections.hash.map.HashMap.is_empty, value]
  | cons e entries =>
    simp only [std.collections.hash.map.HashMap.is_empty, List.isEmpty_cons, bind_ok,
      Bool.false_eq_true, ite_false]
    cases value ⟨e :: entries⟩ k <;>
      simp [core.option.Option.copied, core.option.Option.unwrap_or]

theorem set_len_spec (s : std.collections.hash.set.HashSet Std.U32)
    (h : s.keys.length ≤ Std.Usize.max) :
    set_len s ⦃ n => n.val = s.keys.length ⦄ := by
  unfold set_len
  step*

theorem narrow_spec (x : Std.U32) :
    narrow x ⦃ r => match r with
      | some y => y.val = x.val
      | none => Std.U16.max < x.val ⦄ := by
  unfold narrow
  step as ⟨r, small, large⟩
  by_cases h : x.val ≤ Std.U16.max
  · obtain ⟨y, rfl, hy⟩ := small h
    simp [core.result.Result.ok, hy]
  · rw [large (by omega)]
    simp [core.result.Result.ok]
    omega

end hash_map_read
