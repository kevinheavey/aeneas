module
public import Aeneas.Std.IteratorCopied
public import Aeneas.Std.Core.Ops
public section

namespace Aeneas.Std
open Result

/-- Stop at the first value of `R` that breaks. The iterator keeps the
elements after it. -/
@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::try_fold"]
def core.iter.traits.iterator.Iterator.try_fold.default {I B F R Item Residual : Type _}
    (it : core.iter.traits.iterator.Iterator I Item)
    (f : core.ops.function.FnMut F (B × Item) R) (try_ : core.ops.try_trait.Try R B Residual)
    (i : I) (init : B) (op : F) : Result (R × I) :=
  loop (fun (i, acc, op) => do
    let (item, i) ← it.next i
    match item with
    | none =>
      let r ← try_.from_output acc
      ok (.done (r, i))
    | some x =>
      let (r, op) ← f.call_mut op (acc, x)
      let flow ← try_.branch r
      match flow with
      | .Continue acc => ok (.cont (i, acc, op))
      | .Break residual =>
        let r ← try_.FromResidualInst.from_residual residual
        ok (.done (r, i))) (i, init, op)

@[expose, rust_fun
  "core::iter::adapters::copied::{core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, @T>}::try_fold"]
def core.iter.adapters.copied.IteratorCopied.try_fold {I T B F R Residual : Type _}
    (inner : core.iter.traits.iterator.Iterator I T) (copy : core.marker.Copy T)
    (f : core.ops.function.FnMut F (B × T) R) (try_ : core.ops.try_trait.Try R B Residual)
    (i : core.iter.adapters.copied.Copied I) (init : B) (op : F) :
    Result (R × core.iter.adapters.copied.Copied I) :=
  core.iter.traits.iterator.Iterator.try_fold.default
    (core.iter.traits.iterator.IteratorCopied inner copy) f try_ i init op

end Aeneas.Std
