module
public import Aeneas
public import AsRef.AsRef
public section

open Aeneas Aeneas.Std Result

namespace as_ref

theorem slice_spec {T : Type _} (s : Slice T) : slice s ⦃ r => r = s ⦄ := by
  unfold slice
  step*

/-- Forward the exact computation, including failure of a user-defined implementation. -/
theorem forward_spec {T : Type _} (inst : core.convert.AsRef T (Slice Std.U8)) (x : T) :
    forward inst x = inst.as_ref x := by
  rfl

theorem borrowed_spec (s : Slice Std.U8) : borrowed s ⦃ n => n.val = s.val.length ⦄ := by
  unfold borrowed length
  step*

theorem nested_spec (s : Slice Std.U8) : nested s ⦃ n => n.val = s.val.length ⦄ := by
  unfold nested length
  step*

attribute [local step_simps] alloc.vec.Vec.as_ref

theorem vector_spec (v : alloc.vec.Vec Std.U8) : vector v ⦃ n => n.val = v.val.length ⦄ := by
  unfold vector length
  step*
  simp [alloc.vec.Vec.deref]

end as_ref
