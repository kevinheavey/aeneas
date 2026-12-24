import SplitPlacesUser
open Aeneas Aeneas.Std Result split_places_user

theorem set_opt_some {α : Type} (l : List α) (i : Nat) (x : α) :
    l.set_opt i (some x) = l.set i x := by
  induction l generalizing i with
  | nil => simp
  | cons y l ih => cases i <;> simp [ih]

/-- The writes through the dependency's structure reach the caller's slice. -/
theorem fill_writes (items : Slice Std.U32) (i : Std.Usize) (h : i.val < items.length) :
    fill items i ⦃ used after => used = 1#usize ∧ after = items.set i 4#u32 ⦄ := by
  unfold fill split_places.Table.put split_places.Table.raise
  step*
  simp_all [core.slice.Slice.get_mut, core.slice.index.Usize.get_mut]
  step as ⟨four, hfour⟩
  obtain rfl : four = 4#u32 := by scalar_tac
  refine ⟨by scalar_tac, ?_⟩
  apply Slice.ext
  simp [set_opt_some]
