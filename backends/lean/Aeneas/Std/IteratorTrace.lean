module
public import Aeneas.Std.IteratorFlatten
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
