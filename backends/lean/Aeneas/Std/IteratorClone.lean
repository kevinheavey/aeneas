module
public import Aeneas.Std.IteratorAdapters
public section

namespace Aeneas.Std
open Result

/-- A shared slice traversal copies its current position. No element
is cloned and the element type need not implement Clone. -/
@[expose, rust_fun
  "core::slice::iter::{core::clone::Clone<core::slice::iter::Iter<'0, @T>>}::clone"]
def core.slice.iter.Iter.clone {T : Type _} (s : core.slice.iter.Iter T) :
    Result (core.slice.iter.Iter T) :=
  ok s

@[expose, reducible, rust_trait_impl "core::clone::Clone<core::slice::iter::Iter<'0, @T>>"]
def core.clone.CloneSliceIter (T : Type _) : core.clone.Clone (core.slice.iter.Iter T) where
  clone := core.slice.iter.Iter.clone

/-- The derived Clone for Map clones its fields in declaration order.
In particular, the mapper's state may have its own clone operation. -/
@[expose, rust_fun
  "core::iter::adapters::map::{core::clone::Clone<core::iter::adapters::map::Map<@I, @F>>}::clone"]
def core.iter.adapters.map.Map.clone {I F : Type _}
    (iter : core.clone.Clone I) (func : core.clone.Clone F) (s : core.iter.adapters.map.Map I F) :
    Result (core.iter.adapters.map.Map I F) := do
  let i ← iter.clone s.iter
  let f ← func.clone s.f
  ok ⟨i,f⟩

@[expose, reducible, rust_trait_impl "core::clone::Clone<core::iter::adapters::map::Map<@I, @F>>"]
def core.clone.CloneMap {I F : Type _} (iter : core.clone.Clone I) (func : core.clone.Clone F) :
    core.clone.Clone (core.iter.adapters.map.Map I F) where
  clone := core.iter.adapters.map.Map.clone iter func

theorem core.iter.adapters.map.Map.clone_eq {I F : Type _}
    (iter : core.clone.Clone I) (func : core.clone.Clone F) (s : core.iter.adapters.map.Map I F)
    (i : iter.clone s.iter = ok s.iter) (f : func.clone s.f = ok s.f) :
    (core.clone.CloneMap iter func).clone s = ok s := by
  simp [core.iter.adapters.map.Map.clone, i, f]

end Aeneas.Std
