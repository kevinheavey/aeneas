module
public import Aeneas.Std.SliceAdapters
public import Aeneas.Std.SliceIter
public section

namespace Aeneas.Std
open Result

/-- A concrete closure returning `()` may have had the unit erased.
Restore it at the polymorphic trait boundary, retaining the updated input. -/
@[expose]
def core.ops.function.FnOnce.restoreUnit {F A : Type _} (call : F → A → Result A)
    (f : F) (a : A) : Result (Unit × A) := do
  let b ← call f a
  ok ((), b)

/-- On success the backward function restores the updated payload.
The failure path alone calls the error constructor. -/
@[expose]
def core.option.Option.ok_or_else_mut {T E F : Type _}
    (make : core.ops.function.FnOnce F Unit E) (x : Option T) (f : F) :
    Result (core.result.Result T E × (core.result.Result T E → Option T)) :=
  match x with
  | some a => ok (.Ok a, fun r => match r with | .Ok b => some b | .Err _ => x)
  | none => do
    let e ← make.call_once f ()
    ok (.Err e, fun _ => none)

theorem core.option.Option.ok_or_else_mut.some {T E F : Type _}
    (make : core.ops.function.FnOnce F Unit E) (a : T) (f : F) :
    core.option.Option.ok_or_else_mut make (some a) f
      ⦃ r back => r = .Ok a ∧ ∀ b, back (.Ok b) = some b ⦄ := by
  simp [core.option.Option.ok_or_else_mut]

theorem core.option.Option.ok_or_else_mut.none {T E F : Type _}
    (make : core.ops.function.FnOnce F Unit E) (f : F) :
    core.option.Option.ok_or_else_mut (T := T) make none f =
      (do let e ← make.call_once f (); ok (.Err e, fun _ => none)) := rfl

open core.iter.adapters.enumerate core.iter.traits.iterator

/-- Like `Iterator`, with the backward map of an item borrowing the iterator's
underlying slice mutably. The ordinary trait erases that map. -/
structure core.iter.traits.iterator.MutIterator (I T : Type _) where
  next : I → Result (Option T × I × (I → Option T → I))

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::slice::iter::IterMut<'a, @T>, &'a mut @T>"]
def core.iter.traits.iterator.IteratorSliceIterMut (T : Type _) :
    MutIterator (core.slice.iter.IterMut T) T where
  next := core.slice.iter.IteratorIterMut.next

@[expose]
def core.iter.traits.iterator.Iterator.enumerate.trait_default_mut {I T : Type _}
    (_ : MutIterator I T) (inner : I) :
    Result (Enumerate I × (Enumerate I → I)) :=
  ok (⟨inner, 0#usize⟩, Enumerate.iter)

@[expose]
def core.iter.adapters.enumerate.IteratorEnumerate.next_mut {I T : Type _}
    (it : MutIterator I T) (self : Enumerate I) :
    Result (Option (Usize × T) × Enumerate I ×
      (Enumerate I → Option (Usize × T) → Enumerate I)) := do
  let (x, rest, back) ← it.next self.iter
  -- Only the borrowed value flows back. The index belongs to the
  -- enumerator, and later calls may already have advanced its count.
  let restore := fun (later : Enumerate I) (y : Option (Usize × T)) =>
    { later with iter := back later.iter (y.map Prod.snd) }
  match x with
  | none => ok (none, ⟨rest, self.count⟩, restore)
  | some a =>
    let n ← self.count + 1#usize
    ok (some (self.count, a), ⟨rest, n⟩, restore)

theorem core.iter.adapters.enumerate.IteratorEnumerate.next_mut.some {I T : Type _}
    (it : MutIterator I T) (self : Enumerate I) (x : T) (rest : I)
    (back : I → Option T → I) (h : it.next self.iter = ok (some x, rest, back))
    (room : self.count.val < Usize.max) :
    IteratorEnumerate.next_mut it self ⦃ r next restore =>
      r = some (self.count, x) ∧ next.iter = rest ∧ next.count.val = self.count.val + 1 ∧
      ∀ later i y, restore later (some (i,y)) =
        { later with iter := back later.iter (some y) } ⦄ := by
  simp only [IteratorEnumerate.next_mut, h, bind_ok, uncurry]
  apply WP.spec_bind (Usize.add_spec (x := self.count) (y := 1#usize) (by scalar_tac))
  intro n hn
  simp [hn]

theorem core.iter.adapters.enumerate.IteratorEnumerate.next_mut.none {I T : Type _}
    (it : MutIterator I T) (self : Enumerate I) (rest : I) (back : I → Option T → I)
    (h : it.next self.iter = ok (none, rest, back)) :
    IteratorEnumerate.next_mut it self ⦃ r next restore =>
      r = none ∧ next = ⟨rest,self.count⟩ ∧
      ∀ later, restore later none = { later with iter := back later.iter none } ⦄ := by
  simp [IteratorEnumerate.next_mut, h]

open core.iter.adapters.zip

/-- `a.zip(b)`, where the items of `a` are mutable borrows, and those of `b`
are not. -/
@[expose]
def core.iter.traits.iterator.Iterator.zip.trait_default_mut
    {Self U Item0 Item1 IntoIter : Type _}
    (_ : MutIterator Self Item0)
    (into : core.iter.traits.collect.IntoIterator U Item1 IntoIter)
    (self : Self) (other : U) :
    Result (Zip Self IntoIter × (Zip Self IntoIter → Self)) := do
  let b ← into.into_iter other
  ok (⟨self, b⟩, Zip.fst)

/-- If only the first iterator has an item left, then nobody can change this
item: it goes back as it is. -/
@[expose]
def core.iter.adapters.zip.Zip.Insts.CoreIterTraitsIteratorIteratorPair.next_mut
    {A B Item_A Item_B : Type _} (IA : MutIterator A Item_A)
    (IB : core.iter.traits.iterator.Iterator B Item_B) (z : Zip A B) :
    Result (Option (Item_A × Item_B) × Zip A B ×
      (Zip A B → Option (Item_A × Item_B) → Zip A B)) := do
  let (oa, a', back_a) ← IA.next z.fst
  match oa with
  | none => ok (none, ⟨a', z.snd⟩, fun later _ =>
      { later with fst := back_a later.fst none })
  | some a =>
    let (ob, b') ← IB.next z.snd
    match ob with
    | none =>
      ok (none, ⟨a', b'⟩, fun later _ =>
        { later with fst := back_a later.fst (some a) })
    | some b =>
      ok (some (a, b), ⟨a', b'⟩, fun later y =>
        { later with fst := back_a later.fst (y.map Prod.fst) })

theorem core.iter.adapters.zip.next_mut.some {A B Item_A Item_B : Type _}
    (IA : MutIterator A Item_A) (IB : core.iter.traits.iterator.Iterator B Item_B)
    (z : Zip A B) (a : Item_A) (b : Item_B) (a' : A) (b' : B)
    (back_a : A → Option Item_A → A)
    (ha : IA.next z.fst = ok (some a, a', back_a))
    (hb : IB.next z.snd = ok (some b, b')) :
    Zip.Insts.CoreIterTraitsIteratorIteratorPair.next_mut IA IB z ⦃ r next restore =>
      r = some (a, b) ∧ next = ⟨a', b'⟩ ∧
      ∀ later x y, restore later (some (x, y)) =
        { later with fst := back_a later.fst (some x) } ⦄ := by
  simp [Zip.Insts.CoreIterTraitsIteratorIteratorPair.next_mut, ha, hb]

/-! # Options and results that hold a mutable borrow

These functions pass the borrow on, or let a closure write through it. Each one
also gives back what the option or the result holds at the end. -/

@[expose]
def core.option.Option.unwrap_mut {T : Type _} (x : Option T) :
    Result (T × (T → Option T)) :=
  match x with
  | some a => ok (a, some)
  | none => .fail .panic

@[step]
theorem core.option.Option.unwrap_mut.spec {T : Type _} (x : Option T) (h : x.isSome) :
    core.option.Option.unwrap_mut x ⦃ a back => x = some a ∧ back = some ⦄ := by
  cases x <;> simp_all [core.option.Option.unwrap_mut]

@[expose]
def core.option.Option.expect_mut {T : Type _} (x : Option T) (_msg : Str) :
    Result (T × (T → Option T)) :=
  core.option.Option.unwrap_mut x

@[step]
theorem core.option.Option.expect_mut.spec {T : Type _} (x : Option T) (msg : Str)
    (h : x.isSome) :
    core.option.Option.expect_mut x msg ⦃ a back => x = some a ∧ back = some ⦄ :=
  core.option.Option.unwrap_mut.spec x h

/-- Only one of the two borrows is returned: the other one keeps its value. -/
@[expose]
def core.option.Option.unwrap_or_mut {T : Type _} (x : Option T) (fallback : T) :
    T × (T → Option T × T) :=
  match x with
  | some a => (a, fun b => (some b, fallback))
  | none => (fallback, fun b => (none, b))

@[simp]
theorem core.option.Option.unwrap_or_mut_some {T : Type _} (a fallback : T) :
    core.option.Option.unwrap_or_mut (some a) fallback =
      (a, fun b => (some b, fallback)) := rfl

@[simp]
theorem core.option.Option.unwrap_or_mut_none {T : Type _} (fallback : T) :
    core.option.Option.unwrap_or_mut none fallback =
      (fallback, fun b => (none, b)) := rfl

@[expose]
def core.option.Option.or_mut {T : Type _} (a b : Option T) :
    Result (Option T × (Option T → Option T × Option T)) :=
  match a with
  | some _ => ok (a, fun r => (r, b))
  | none => ok (b, fun r => (none, r))

@[simp]
theorem core.option.Option.or_mut_some {T : Type _} (a : T) (b : Option T) :
    core.option.Option.or_mut (some a) b = ok (some a, fun r => (r, b)) := rfl

@[simp]
theorem core.option.Option.or_mut_none {T : Type _} (b : Option T) :
    core.option.Option.or_mut none b = ok (b, fun r => (none, r)) := rfl

/-- The closure also returns the new value behind the borrow. -/
@[expose]
def core.option.Option.map_or_mut {T U F : Type _}
    (fnOnce : core.ops.function.FnOnce F T (U × T)) (x : Option T) (fallback : U)
    (f : F) : Result (U × Option T) :=
  match x with
  | none => ok (fallback, none)
  | some a => do
    let (r, a) ← fnOnce.call_once f a
    ok (r, some a)

@[simp]
theorem core.option.Option.map_or_mut_none {T U F : Type _}
    (fnOnce : core.ops.function.FnOnce F T (U × T)) (fallback : U) (f : F) :
    core.option.Option.map_or_mut fnOnce none fallback f = ok (fallback, none) := rfl

@[simp]
theorem core.option.Option.map_or_mut_some {T U F : Type _}
    (fnOnce : core.ops.function.FnOnce F T (U × T)) (a : T) (fallback : U) (f : F) :
    core.option.Option.map_or_mut fnOnce (some a) fallback f =
      (do let (r, a) ← fnOnce.call_once f a; ok (r, some a)) := rfl

@[expose, simp]
def core.option.Option.is_some_and_mut {T F : Type _}
    (pred : core.ops.function.FnOnce F T (Bool × T)) (x : Option T) (f : F) :
    Result (Bool × Option T) :=
  core.option.Option.map_or_mut pred x false f

@[expose, simp]
def core.option.Option.is_none_or_mut {T F : Type _}
    (pred : core.ops.function.FnOnce F T (Bool × T)) (x : Option T) (f : F) :
    Result (Bool × Option T) :=
  core.option.Option.map_or_mut pred x true f

@[expose]
def core.result.Result.is_ok_and_mut {T E F : Type _}
    (pred : core.ops.function.FnOnce F T (Bool × T)) (x : core.result.Result T E)
    (f : F) : Std.Result (Bool × core.result.Result T E) :=
  match x with
  | .Err _ => .ok (false, x)
  | .Ok a => do
    let (r, a) ← pred.call_once f a
    .ok (r, .Ok a)

@[expose]
def core.result.Result.expect_mut {T E : Type _} (_ : core.fmt.Debug E)
    (x : core.result.Result T E) (_msg : Str) :
    Std.Result (T × (T → core.result.Result T E)) :=
  match x with
  | .Ok a => .ok (a, .Ok)
  | .Err _ => .fail .panic

/-- An error is not part of the option, so it goes back as it was. -/
@[expose]
def core.result.Result.ok_mut {T E : Type _} (x : core.result.Result T E) :
    Std.Result (Option T × (Option T → core.result.Result T E)) :=
  match x with
  | .Ok a => .ok (some a, fun r => match r with | some b => .Ok b | none => x)
  | .Err _ => .ok (none, fun _ => x)

end Aeneas.Std
