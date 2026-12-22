module
public import Aeneas.Std.SliceDef
public import Aeneas.Std.Core.Cmp
public import Aeneas.Std.Core.Ops
public section

namespace Aeneas.Std.core.slice.Slice
open Result
universe u

/-- The order in which an unstable sort leaves elements with equal keys. Rust
promises nothing about it, and neither can a proof: only that no element is
lost or repeated is known about this constant. -/
opaque ties {T : Type _} (l : List T) : {r : List T // r.Perm l} := ⟨l,.refl l⟩

/-- What sorting does with a key or an order that breaks the contract below. -/
opaque unlawful {T : Type _} (s : Slice T) : Result (Slice T)

/-- The key function always returns and keeps no state, and `below`, the strict
order of the keys, also always returns and is a strict weak order. -/
@[expose] def KeyOrder {F T K : Type _} (key : core.ops.function.FnMut F T K)
    (ord : core.cmp.Ord K) (f : F) (below : T → T → Bool) : Prop :=
  (∃ k : T → K, (∀ x, key.call_mut f x = ok (k x,f)) ∧
    ∀ a b, ord.partialOrdInst.lt (k a) (k b) = ok (below a b)) ∧
  (∀ a b, below a b = true → below b a = false) ∧
  (∀ a b c, below b a = false → below c b = false → below c a = false)

theorem KeyOrder.unique {F T K : Type _} {key : core.ops.function.FnMut F T K}
    {ord : core.cmp.Ord K} {f : F} {p q : T → T → Bool}
    (hp : KeyOrder key ord f p) (hq : KeyOrder key ord f q) : p = q := by
  obtain ⟨⟨k,run,lt⟩,_⟩ := hp
  obtain ⟨⟨k',run',lt'⟩,_⟩ := hq
  have same : k = k' := by
    funext x
    have h := (run x).symm.trans (run' x)
    simpa using h
  subst same
  funext a b
  have h := (lt a b).symm.trans (lt' a b)
  simpa using h

/-- Insertion sort, only to evaluate `sort_unstable_by_key`. The logic does not
see how this orders equal keys. -/
def sort_unstable_by_key.insert {T K F : Type u} (key : core.ops.function.FnMut F T K)
    (ord : core.cmp.Ord K) (f : F) (x : T) : List T → Result (List T)
  | [] => ok [x]
  | y :: rest => do
    let (kx, _) ← key.call_mut f x
    let (ky, _) ← key.call_mut f y
    Std.bind (ord.partialOrdInst.lt kx ky) fun less =>
      if less then ok (x :: y :: rest)
      else do
        let rest ← insert key ord f x rest
        ok (y :: rest)

@[inherit_doc sort_unstable_by_key.insert]
def sort_unstable_by_key.run {T K F : Type u} (key : core.ops.function.FnMut F T K)
    (ord : core.cmp.Ord K) (s : Slice T) (f : F) : Result (Slice T) := do
  let out ← s.val.foldlM (fun out x => insert key ord f x out) []
  if h : out.length ≤ Usize.max then ok (.from out h) else fail .panic

open Classical in
/-- A sorted permutation, with equal keys in an unknown order. The calls to
the key function are not modeled, so it must keep no state. -/
@[expose, implemented_by sort_unstable_by_key.run,
  rust_fun "core::slice::{[@T]}::sort_unstable_by_key"]
def sort_unstable_by_key {T K F : Type u}
    (key : core.ops.function.FnMut F T K) (ord : core.cmp.Ord K) (s : Slice T) (f : F) :
    Result (Slice T) :=
  if h : ∃ below, KeyOrder key ord f below then
    ok (.from ((ties s.val).val.mergeSort fun a b => !h.choose b a) (by
      rw [List.length_mergeSort, (ties s.val).property.length_eq]; exact s.property))
  else unlawful s

theorem sort_unstable_by_key.spec {T K F : Type _} (key : core.ops.function.FnMut F T K)
    (ord : core.cmp.Ord K) (s : Slice T) (f : F) (below : T → T → Bool)
    (lawful : KeyOrder key ord f below) :
    sort_unstable_by_key key ord s f ⦃ out =>
      out.val.Perm s.val ∧ out.val.Pairwise (fun a b => below b a = false) ⦄ := by
  have h : ∃ below, KeyOrder key ord f below := ⟨below,lawful⟩
  have is : h.choose = below := h.choose_spec.unique lawful
  simp only [sort_unstable_by_key, h, dite_true, is, WP.spec_ok, Slice.from_val]
  refine ⟨(List.mergeSort_perm _ _).trans (ties s.val).property, ?_⟩
  have sorted := List.pairwise_mergeSort (le := fun a b => !below b a)
    (fun a b c ab bc => by simp at *; exact lawful.2.2 a b c ab bc)
    (fun a b => by cases e : below a b <;> simp [lawful.2.1, e]) (ties s.val).val
  simpa using sorted

end Aeneas.Std.core.slice.Slice
