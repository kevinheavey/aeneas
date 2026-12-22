module
public import Aeneas.Std.SliceSearch
public section

namespace Aeneas.Std.core.slice.Slice
open Result

/-- Rust searches with the comparator `|k| f(k).cmp(b)`. -/
@[expose, reducible] def binary_search_by_key.compare {T F K : Type _}
    (key : core.ops.function.FnMut F T K) (ord : core.cmp.Ord K) (b : K) :
    core.ops.function.FnMut F T Ordering where
  FnOnceInst := ⟨fun f x => do
    let (k, _) ← key.call_mut f x
    ord.cmp k b⟩
  call_mut f x := do
    let (k, f) ← key.call_mut f x
    let c ← ord.cmp k b
    ok (c, f)

@[expose, rust_fun "core::slice::{[@T]}::binary_search_by_key"]
def binary_search_by_key {T K F : Type _} (key : core.ops.function.FnMut F T K)
    (ord : core.cmp.Ord K) (s : Slice T) (b : K) (f : F) :
    Result (core.result.Result Usize Usize) :=
  binary_search_by (binary_search_by_key.compare key ord b) s f

end Aeneas.Std.core.slice.Slice
