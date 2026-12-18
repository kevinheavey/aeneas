import Borrowed

open Aeneas Aeneas.Std Result borrowed

private abbrev Words := Slice ((Slice Std.U8) × Std.U8)

private def search (xs : List Nat) : List ((Slice Std.U8) × Std.U8) → Std.U8
  | [] => 0#u8
  | (w, tag) :: rest =>
    if (w.val.map UScalar.val).isPrefixOf xs then tag else search xs rest

private theorem walk (s : Slice Std.U8) (words : Words) (i : Nat) :
    lookup_loop ⟨words,i⟩ s =
      ok (search (s.val.map UScalar.val) (words.val.drop i)) := by
  unfold lookup_loop
  rw [loop.eq_def]
  by_cases h : i < words.val.length
  · rw [List.drop_eq_getElem_cons h]
    have ih := walk s words (i+1)
    unfold lookup_loop at ih
    have next : core.slice.iter.IteratorSliceIter.next ⟨words,i⟩ =
        ok (some words.val[i],⟨words,i+1⟩) := by
      simp [core.slice.iter.IteratorSliceIter.next, h]
      rfl
    rw [lookup_loop.body, next]
    generalize words.val[i] = entry
    obtain ⟨word, tag⟩ := entry
    by_cases pre : word.val.map UScalar.val <+: s.val.map UScalar.val
    · simp [core.slice.Slice.starts_with_u8, search, pre]
    · simp [core.slice.Slice.starts_with_u8, search, pre, ih]
  · rw [List.drop_eq_nil_of_le (by omega)]
    simp [lookup_loop.body, core.slice.iter.IteratorSliceIter.next, h, search]
termination_by words.val.length - i

example (s : Slice Std.U8) : lookup s =
    ok (let xs := s.val.map UScalar.val
        if [122,122].isPrefixOf xs then 1#u8
        else if [122,121].isPrefixOf xs then 2#u8
        else if [97,98].isPrefixOf xs then 3#u8
        else 0#u8) := by
  simp only [lookup, lift, bind_ok, SharedSlice.Insts.CoreIterTraitsCollectIntoIteratorSharedIter.into_iter,
    walk]
  rfl

example : REPEATED.val = [259#u16,259#u16,259#u16] := by
  unfold REPEATED
  rfl
