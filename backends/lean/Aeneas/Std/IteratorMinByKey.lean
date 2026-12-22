module
public import Aeneas.Std.IteratorFold
public section

namespace Aeneas.Std.core.iter.traits.iterator
open Result

/-- Compute each key once, as the element is reached, and replace the best
element only by one whose key is strictly less: the first minimum wins. -/
@[expose, trait_default, rust_fun "core::iter::traits::iterator::Iterator::min_by_key"]
def Iterator.min_by_key.default {I K F Item : Type _} (it : Iterator I Item)
    (ord : core.cmp.Ord K) (key : core.ops.function.FnMut F Item K) (i : I) (f : F) :
    Result (Option Item) := do
  let (item, i) ← it.next i
  match item with
  | none => ok none
  | some first =>
    let (k, f) ← key.call_mut f first
    loop (fun (i, best, f) => do
      let (item, i) ← it.next i
      match item with
      | none => ok (.done (some best.2))
      | some x =>
        let (k, f) ← key.call_mut f x
        let order ← ord.cmp best.1 k
        match order with
        | Ordering.gt => ok (.cont (i, (k, x), f))
        | _ => ok (.cont (i, best, f))) (i, (k, first), f)

end Aeneas.Std.core.iter.traits.iterator
