module
public import Aeneas.Std.IteratorFlatten
public import Aeneas.Std.IteratorCopied
public import Aeneas.Std.Core.Iter
public import Aeneas.Std.Alloc.Vec.IntoIter
import all Aeneas.Std.Alloc.Vec.IntoIter
public section

namespace Aeneas.Std.core.iter.traits.iterator

open Result core.iter.adapters core.iter.traits.collect alloc.vec

/-- A finite run ending at the first successful `None`. This does not
assume that the iterator stays exhausted on later calls. -/
inductive Iterator.Yields {I T : Type} (it : Iterator I T) : I → List T → Prop
  | nil {s t : I} (endStep : it.next s = ok (none, t)) : it.Yields s []
  | cons {s t : I} {x : T} {xs : List T} (step : it.next s = ok (some x, t))
      (rest : it.Yields t xs) : it.Yields s (x :: xs)

namespace Iterator.Yields

variable {I J T U F : Type} {it : Iterator I T} {i : I} {xs : List T}

/-- It suffices to identify the first transition, including its new state. -/
theorem same {j : I} (h : it.Yields i xs) (step : it.next j = it.next i) :
    it.Yields j xs := by
  cases h with
  | nil stop => exact .nil (step.trans stop)
  | cons next tail => exact .cons (step.trans next) tail

theorem unique {ys : List T} (h : it.Yields i xs) (other : it.Yields i ys) : xs = ys := by
  induction h generalizing ys with
  | nil stop => cases other <;> simp_all
  | cons step rest ih =>
    cases other with
    | nil stop => simp_all
    | cons next tail =>
      rw [step] at next
      simp only [ok.injEq, Prod.mk.injEq, Option.some.injEq] at next
      rcases next with ⟨rfl,rfl⟩
      exact congrArg (_ :: ·) (ih tail)

theorem ofOption (v : Option T) :
    (IteratorIntoIterOption T).Yields ⟨v⟩ v.toList := by
  cases v with
  | none => exact .nil (t := ⟨none⟩) rfl
  | some x => exact .cons (t := ⟨none⟩) rfl (.nil (t := ⟨none⟩) rfl)

theorem ofArray (n : Usize) (xs : List T) :
    (IteratorIntoIterArray T n).Yields ⟨xs⟩ xs := by
  induction xs with
  | nil => exact .nil (t := ⟨[]⟩) rfl
  | cons x xs ih => exact .cons rfl ih

theorem ofVec (v : Vec T) : (IteratorVecIntoIter T).Yields v v.val := by
  generalize eq : v.val = xs
  induction xs generalizing v with
  | nil =>
    refine .nil (t := v) ?_
    change into_iter.IteratorIntoIter.next (T := T) v = _
    unfold into_iter.IteratorIntoIter.next
    split <;> simp_all [into_iter.IntoIter]
  | cons x xs ih =>
    have bound := v.property
    rw [eq, List.length_cons] at bound
    let w := Vec.from xs (by omega)
    refine .cons (t := w) ?_ (ih w (Vec.from_val _ _))
    change into_iter.IteratorIntoIter.next (T := T) v = _
    unfold into_iter.IteratorIntoIter.next
    split <;> simp_all [into_iter.IntoIter, w]

/-- `Chain` discards the left iterator at its first `None`, even
when that iterator would produce another value on a second call. -/
private theorem right {jt : Iterator J T} {j : J} {ys : List T} (it : Iterator I T)
    (h : jt.Yields j ys) : (IteratorChain it jt).Yields ⟨none,j⟩ ys := by
  induction h with
  | @nil s t stop =>
    refine .nil (t := ⟨none,t⟩) ?_
    simp [chain.Chain.next, stop]
  | cons next _ ih =>
    refine .cons ?_ ih
    simp [chain.Chain.next, next]

theorem chain {jt : Iterator J T} {j : J} {ys : List T} (left : it.Yields i xs)
    (h : jt.Yields j ys) : (IteratorChain it jt).Yields ⟨some i,j⟩ (xs ++ ys) := by
  induction left with
  | nil stop =>
    rw [List.nil_append]
    apply (right it h).same
    simp [chain.Chain.next, stop]
  | cons next _ ih =>
    rw [List.cons_append]
    refine .cons ?_ ih
    simp [chain.Chain.next, next]

/-- A callback preserving its state on the reachable inputs maps the
finite run pointwise. -/
theorem map (fn : core.ops.function.FnMut F T U) (f : F)
    (g : T → U) (h : it.Yields i xs)
    (call : ∀ x ∈ xs, fn.call_mut f x = ok (g x,f)) :
    (IteratorMap it fn).Yields ⟨i,f⟩ (xs.map g) := by
  induction h with
  | @nil s t stop =>
    refine .nil (t := ⟨t,f⟩) ?_
    simp [map.Map.next,stop]
  | @cons s t x xs step _ ih =>
    rw [List.map_cons]
    refine .cons ?_ (ih (fun y mem => call y (List.mem_cons_of_mem _ mem)))
    simp [map.Map.next,step,call x (by simp)]

/-- A platform-sized range is empty if reversed. Advancing the last
element of a nonempty range cannot overflow. -/
theorem range (lo hi : Usize) :
    ∃ xs, (IteratorRange core.iter.range.StepUsize).Yields ⟨lo,hi⟩ xs ∧
      xs.map UScalar.val = List.range' lo.val (hi.val - lo.val) := by
  generalize eq : hi.val - lo.val = n
  induction n generalizing lo with
  | zero =>
    have done : ¬lo.val < hi.val := by omega
    refine ⟨[],.nil (t := ⟨lo,hi⟩) ?_,rfl⟩
    simp [core.iter.range.IteratorRange.next,core.iter.range.UScalarStep,
      core.cmp.impls.PartialOrdUsize.lt,done]
  | succ n ih =>
    have lt : lo.val < hi.val := by omega
    have small : lo.val < UScalar.max .Usize := by
      have := UScalar.hmax hi
      rw [UScalar.max]
      omega
    let j := UScalar.ofNatCore (ty := .Usize) (lo.val + 1) (by
      have bound := hi.bv.isLt
      exact Nat.lt_of_le_of_lt lt bound)
    have val : j.val = lo.val + 1 := rfl
    obtain ⟨ys,run,values⟩ := ih j (by omega)
    refine ⟨lo :: ys,.cons ?_ run,?_⟩
    · simp [core.iter.range.IteratorRange.next,core.iter.range.UScalarStep,
        core.cmp.impls.PartialOrdUsize.lt,core.iter.range.UScalarStep.forward_checked,lt,small]
      apply UScalar.eq_of_val_eq
      simp [val]
    · simp [List.range',values,val]

/-- A callback that leaves its environment unchanged implements
`List.filterMap`. The premise is required only on reachable inputs. -/
theorem filterMap (fn : core.ops.function.FnMut F T (Option U)) (f : F)
    (g : T → Option U) (h : it.Yields i xs)
    (call : ∀ x ∈ xs, fn.call_mut f x = ok (g x,f)) :
    (IteratorFilterMap it fn).Yields ⟨i,f⟩ (xs.filterMap g) := by
  induction h with
  | @nil s t stop =>
    refine .nil (t := ⟨t,f⟩) ?_
    simp only [filter_map.FilterMap.next]
    rw [loop.eq_1]
    simp [stop]
  | @cons s t x xs step _ ih =>
    have head := call x (by simp)
    have tail := ih (fun y mem => call y (List.mem_cons_of_mem _ mem))
    rw [List.filterMap_cons]
    cases pick : g x with
    | none =>
      apply tail.same
      simp only [filter_map.FilterMap.next]
      rw [loop.eq_1]
      simp [step, head, pick]
    | some y =>
      refine .cons ?_ tail
      simp only [filter_map.FilterMap.next]
      rw [loop.eq_1]
      simp [step, head, pick]

theorem contents (h : it.Yields i xs) (acc : List T) :
    FromIteratorVec.iterToList it i acc = ok (acc.reverse ++ xs) := by
  induction h generalizing acc with
  | nil stop =>
    rw [FromIteratorVec.iterToList.eq_1, stop]
    simp
  | cons step _ ih =>
    rw [FromIteratorVec.iterToList.eq_1, step]
    simp only [bind_ok, uncurry]
    rw [ih]
    simp

theorem collect (h : it.Yields i xs) (bound : xs.length ≤ Usize.max) :
    ∃ v, Iterator.collect.default it (FromIteratorVec T) i = ok v ∧ v.val = xs := by
  refine ⟨Vec.from xs bound, ?_, Vec.from_val _ _⟩
  simp only [Iterator.collect.default, FromIteratorVec.from_iter,
    IntoIterator.Blanket.into_iter, bind_ok]
  rw [h.contents]
  simp only [bind_ok, List.reverse_nil, List.nil_append, bound, ↓reduceDIte]

end Iterator.Yields
end Aeneas.Std.core.iter.traits.iterator

namespace Aeneas.Std.core.iter.traits.iterator.Iterator.Yields
open Result
variable {I T F : Type} {it : Iterator I T} {i : I} {xs : List T}

/-- Starting at any position, including one past the end, a slice
iterator yields the remaining elements and then stops. -/
theorem ofSlice (s : Slice T) (n : Nat) :
    (IteratorSliceIter T).Yields ⟨s,n⟩ (s.val.drop n) := by
  generalize rest : s.val.drop n = ys
  induction ys generalizing n with
  | nil =>
    have last : s.val.length ≤ n := List.drop_eq_nil_iff.mp rest
    refine .nil (t := ⟨s,n⟩) ?_
    change core.slice.iter.IteratorSliceIter.next _ = _
    simp [core.slice.iter.IteratorSliceIter.next, Nat.not_lt.mpr last]
  | cons x ys ih =>
    have lt : n < s.val.length := by
      have h := congrArg List.length rest
      simp at h
      omega
    have atIndex : s.val[n]? = some x := by rw [← List.head?_drop, rest]; rfl
    have tail : s.val.drop (n+1) = ys := by rw [← List.drop_drop, rest]; rfl
    refine .cons (t := ⟨s,n+1⟩) ?_ (ih _ tail)
    change core.slice.iter.IteratorSliceIter.next _ = _
    simp [core.slice.iter.IteratorSliceIter.next,lt]
    change s.val[n] = x
    simpa [lt] using atIndex

theorem copied (h : it.Yields i xs) (copy : core.marker.Copy T) :
    (IteratorCopied it copy).Yields ⟨i⟩ xs := by
  induction h with
  | @nil s t stop =>
    refine .nil (t := ⟨t⟩) ?_
    simp [core.iter.adapters.copied.IteratorCopied.next, stop]
  | cons step _ ih =>
    refine .cons ?_ ih
    simp [core.iter.adapters.copied.IteratorCopied.next, step]

theorem once (x : T) : (IteratorOnce T).Yields ⟨some x⟩ [x] := .cons rfl (.nil rfl)

/-- A test which keeps its state filters the finite run. -/
theorem filter (h : it.Yields i xs) (fn : core.ops.function.FnMut F T Bool) (f : F)
    (key : T → Bool) (call : ∀ x ∈ xs, fn.call_mut f x = ok (key x,f)) :
    (IteratorFilter it fn).Yields ⟨i,f⟩ (xs.filter key) := by
  induction h with
  | @nil s t stop =>
    refine .nil (t := ⟨t,f⟩) ?_
    simp only [core.iter.adapters.filter.Filter.next]
    rw [loop.eq_1]
    simp [stop]
  | @cons s t x xs step _ ih =>
    have head := call x (by simp)
    have tail := ih (fun y mem => call y (List.mem_cons_of_mem _ mem))
    cases pick : key x with
    | false =>
      rw [List.filter_cons_of_neg (by simp [pick])]
      apply tail.same
      simp only [core.iter.adapters.filter.Filter.next]
      rw [loop.eq_1]
      simp [step, head, pick]
    | true =>
      rw [List.filter_cons_of_pos pick]
      refine .cons ?_ tail
      simp only [core.iter.adapters.filter.Filter.next]
      rw [loop.eq_1]
      simp [step, head, pick]

/-- A test which keeps its state cuts the finite run before the first element it refuses. -/
theorem takeWhile (h : it.Yields i xs) (fn : core.ops.function.FnMut F T Bool) (f : F)
    (key : T → Bool) (call : ∀ x ∈ xs, fn.call_mut f x = ok (key x,f)) :
    (IteratorTakeWhile it fn).Yields ⟨i,false,f⟩ (xs.takeWhile key) := by
  induction h with
  | @nil s t stop =>
    refine .nil (t := ⟨t,false,f⟩) ?_
    simp [core.iter.adapters.take_while.TakeWhile.Insts.CoreIterTraitsIteratorIterator.next, stop]
  | @cons s t x xs step _ ih =>
    have head := call x (by simp)
    have tail := ih (fun y mem => call y (List.mem_cons_of_mem _ mem))
    cases pick : key x with
    | false =>
      rw [List.takeWhile_cons_of_neg (by simp [pick])]
      refine .nil (t := ⟨t,true,f⟩) ?_
      simp [core.iter.adapters.take_while.TakeWhile.Insts.CoreIterTraitsIteratorIterator.next, step, head, pick]
    | true =>
      rw [List.takeWhile_cons_of_pos pick]
      refine .cons ?_ tail
      simp [core.iter.adapters.take_while.TakeWhile.Insts.CoreIterTraitsIteratorIterator.next, step, head, pick]

/-- What `filter_map` yields if its callback changes its state. -/
@[expose] def picks {U : Type} (step : F → T → Option U × F) : F → List T → List U
  | _, [] => []
  | f, x :: xs =>
    match step f x with
    | (none, f) => picks step f xs
    | (some y, f) => y :: picks step f xs

/-- As `filterMap`, for a callback which changes its state. -/
theorem filterMapState {U : Type} (h : it.Yields i xs) (fn : core.ops.function.FnMut F T (Option U))
    (next : F → T → Option U × F) (call : ∀ f, ∀ x ∈ xs, fn.call_mut f x = ok (next f x)) (f : F) :
    (IteratorFilterMap it fn).Yields ⟨i,f⟩ (picks next f xs) := by
  induction h generalizing f with
  | @nil s t stop =>
    refine .nil (t := ⟨t,f⟩) ?_
    simp only [core.iter.adapters.filter_map.FilterMap.next]
    rw [loop.eq_1]
    simp [stop]
  | @cons s t x xs step _ ih =>
    have head := call f x (by simp)
    have tail := ih (fun f y mem => call f y (List.mem_cons_of_mem _ mem)) (next f x).2
    rw [picks]
    split <;> rename_i f' pick <;> rw [pick] at head tail
    · apply tail.same
      simp only [core.iter.adapters.filter_map.FilterMap.next]
      rw [loop.eq_1]
      simp [step, head]
    · refine .cons ?_ tail
      simp only [core.iter.adapters.filter_map.FilterMap.next]
      rw [loop.eq_1]
      simp [step, head]

/-- Searching a finite run consumes through its first matching item.
On failure the iterator has returned None, but it need not be fused. -/
theorem find (h : it.Yields i xs) (fn : core.ops.function.FnMut F T Bool)
    (f : F) (key : T → Bool) (call : ∀ x ∈ xs, fn.call_mut f x = ok (key x,f)) :
    ∃ j, Iterator.find.default it fn i f = ok (xs.find? key,j) ∧
      ((xs.find? key).isSome → it.Yields j ((xs.dropWhile (fun x => !key x)).tail)) := by
  induction h with
  | @nil s t stop =>
    refine ⟨t,?_,by simp⟩
    rw [Iterator.find.default,loop.eq_def]
    simp [stop]
  | @cons s t x xs step tail ih =>
    simp only [List.forall_mem_cons] at call
    cases hx : key x with
    | true =>
      refine ⟨t,?_,by simpa [hx] using tail⟩
      rw [Iterator.find.default,loop.eq_def]
      simp [step,call.1,hx]
    | false =>
      obtain ⟨j,run,after⟩ := ih call.2
      refine ⟨j,?_,by simpa [hx] using after⟩
      unfold Iterator.find.default at run ⊢
      rw [loop.eq_def]
      simp [step,call.1,hx,run]

theorem any (h : it.Yields i xs) (fn : core.ops.function.FnMut F T Bool)
    (f : F) (key : T → Bool) (call : ∀ x ∈ xs, fn.call_mut f x = ok (key x,f)) :
    ∃ j, Iterator.any.default it fn i f = ok (xs.any key,j) ∧
      (xs.any key → it.Yields j ((xs.dropWhile (fun x => !key x)).tail)) := by
  obtain ⟨j,run,after⟩ := h.find fn f key call
  rw [List.isSome_find?] at after
  exact ⟨j,by simp [Iterator.any.default,run,List.isSome_find?],after⟩

end Aeneas.Std.core.iter.traits.iterator.Iterator.Yields
