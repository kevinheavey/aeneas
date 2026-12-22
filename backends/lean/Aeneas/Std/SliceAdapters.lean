module
public import Aeneas.Std.Array.ArraySlice
public import Aeneas.Std.Core.Convert
public import Aeneas.Std.Alloc.Vec
public import Aeneas.Std.Core.Adapters
public import Aeneas.Std.Core.Fmt
public section

namespace Aeneas.Std
open Result

/-- Both arguments are already evaluated. The prediction hint cannot
change which value is selected. -/
@[expose, rust_fun "core::hint::select_unpredictable"]
def core.hint.select_unpredictable {T : Type _} (b : Bool) (yes no : T) : Result T :=
  ok (if b then yes else no)

@[step]
theorem core.hint.select_unpredictable.spec {T : Type _} (b : Bool) (yes no : T) :
    core.hint.select_unpredictable b yes no ⦃ x => x = if b then yes else no ⦄ := by
  simp [core.hint.select_unpredictable]

@[expose, rust_fun "core::slice::{[@T]}::first"]
def core.slice.Slice.first {T : Type _} (s : Slice T) : Result (Option T) := ok s.val.head?

@[step]
theorem core.slice.Slice.first.spec {T : Type _} (s : Slice T) :
    core.slice.Slice.first s ⦃ x => x = s.val.head? ⦄ := by
  simp [core.slice.Slice.first]

@[expose, simp, rust_fun "core::bool::{bool}::then_some"]
def core.bool.Bool.then_some {T : Type _} (b : Bool) (x : T) : Result (Option T) :=
  ok (if b then some x else none)

@[expose, simp, rust_fun "core::option::{core::default::Default<core::option::Option<@T>>}::default"]
def core.option.Option.Insts.CoreDefaultDefault.default (T : Type _) : Result (Option T) :=
  ok none

-- The borrower can change the payload but cannot change the discriminant.
@[expose, simp, rust_fun "core::option::{core::option::Option<@T>}::as_mut"]
def core.option.Option.as_mut {T : Type _} (x : Option T) :
    Result (Option T × (Option T → Option T)) :=
  ok (x, fun y => match x, y with
    | some _, some v => some v
    | _, _ => x)

/-- Store the value only in an empty option, then borrow the payload. -/
@[expose, rust_fun "core::option::{core::option::Option<@T>}::get_or_insert"]
def core.option.Option.get_or_insert {T : Type _} (x : Option T) (v : T) :
    Result (T × (T → Option T)) :=
  ok (x.getD v, some)

-- The translated signature of Try::branch includes a backward function
-- when its output carries a mutable borrow.
@[expose, simp]
def core.option.Try.branch_mut {T : Type _} (x : Option T) :
    Result (core.ops.control_flow.ControlFlow (Option Never) T ×
      (core.ops.control_flow.ControlFlow (Option Never) T → Option T)) :=
  ok ((match x with | some a => .Continue a | none => .Break none),
    fun cf => match cf with | .Continue a => some a | .Break _ => none)

@[expose, rust_fun "core::slice::{[@T]}::split_first"]
def core.slice.Slice.split_first {T : Type _} (s : Slice T) :
    Result (Option (T × Slice T)) :=
  match h : s.val with
  | [] => ok none
  | x :: xs => ok (some (x, .from xs (by have := s.property; rw [h] at this; simp at this; omega)))

@[expose, rust_fun "core::slice::{[@T]}::as_chunks"]
def core.slice.Slice.as_chunks {T : Type _} (n : Usize) (s : Slice T) :
    Result (Slice (Array T n) × Slice T) :=
  if n.val = 0 then fail .panic else
  let count := s.val.length / n.val
  let chunks := List.ofFn fun i : Fin count =>
    let start := i.val * n.val
    Array.from ((s.val.drop start).take n.val) (n := n) (by
      have h := Nat.mul_le_mul_right n.val i.isLt
      rw [Nat.succ_mul] at h
      have h' : count * n.val ≤ s.val.length := Nat.div_mul_le_self _ _
      simp only [List.length_take, List.length_drop]
      exact Nat.min_eq_left (by unfold start; omega))
  ok (.from chunks (by
    simp only [chunks, List.length_ofFn]
    exact Nat.le_trans (Nat.div_le_self _ _) s.property),
    .from (s.val.drop (count * n.val)) (by
      rw [List.length_drop]
      exact Nat.le_trans (Nat.sub_le _ _) s.property))

private theorem chunkListLength {T : Type _} {n : Usize} (xs : List (Array T n)) :
    (xs.flatMap (·.val)).length = n.val * xs.length := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    simp only [List.flatMap_cons, List.length_append, x.property, ih, List.length_cons,
      Nat.mul_succ, Nat.add_comm n.val]

private theorem chunkAt {T : Type _} {n : Usize} (chunks : List (Array T n))
    (i : Nat) (hi : i < chunks.length) :
    ((chunks.flatMap (·.val)).drop (i * n.val)).take n.val = chunks[i].val := by
  induction chunks generalizing i with
  | nil => simp at hi
  | cons x xs ih =>
    cases i with
    | zero =>
      simp only [List.flatMap_cons, Nat.zero_mul, List.drop_zero, List.getElem_cons_zero]
      exact List.take_left' x.property
    | succ i =>
      rw [List.flatMap_cons, List.getElem_cons_succ, Nat.succ_mul, Nat.add_comm,
        ← List.drop_drop, List.drop_left' x.property]
      exact ih i (by simpa using hi)

/-- Splitting the concatenation of complete records recovers each
record in order with no remainder. -/
theorem core.slice.Slice.as_chunks.exact {T : Type _} (n : Usize)
    (s : Slice T) (chunks : Slice (Array T n)) (positive : 0 < n.val)
    (packed : s.val = chunks.val.flatMap (·.val)) :
    core.slice.Slice.as_chunks n s = ok (chunks, Slice.from [] (by simp)) := by
  have len : s.val.length = n.val * chunks.val.length := by rw [packed, chunkListLength]
  have count : s.val.length / n.val = chunks.val.length := by
    rw [len, Nat.mul_div_cancel_left _ positive]
  simp only [core.slice.Slice.as_chunks, Nat.ne_of_gt positive, ite_false]
  apply congrArg ok
  apply Prod.ext
  · apply Slice.ext
    rw [Slice.from_val]
    apply List.ext_getElem
    · rw [List.length_ofFn, count]
    · intro i hi hj
      rw [List.getElem_ofFn, Array.eq_iff, Array.from_val]
      change (s.val.drop (i * n.val)).take n.val = chunks.val[i].val
      rw [packed]
      exact chunkAt chunks.val i hj
  · apply Slice.ext
    simp only [Slice.from_val, count, Nat.mul_comm chunks.val.length, ← len, List.drop_length]

/-- [`as_chunks_mut`](https://doc.rust-lang.org/std/primitive.slice.html#method.as_chunks_mut)
borrows the same complete arrays and remainder as `as_chunks`. Write back
both disjoint regions in order. As for `split_at_mut`, Rust preserves both
lengths, so keep the original slice for an ill-shaped backward argument. -/
@[expose, rust_fun "core::slice::{[@T]}::as_chunks_mut"]
def core.slice.Slice.as_chunks_mut {T : Type _} (n : Usize) (s : Slice T) :
    Result ((Slice (Array T n) × Slice T) × ((Slice (Array T n) × Slice T) → Slice T)) :=
  let back (p : Slice (Array T n) × Slice T) : Slice T :=
    if h : p.1.val.length = s.val.length / n.val ∧ p.2.val.length = s.val.length % n.val then
      .from (p.1.val.flatMap (·.val) ++ p.2.val) (by
        rw [List.length_append, chunkListLength, h.1, h.2, Nat.div_add_mod]
        exact s.property)
    else s
  do
    let parts ← core.slice.Slice.as_chunks n s
    ok (parts, back)

private theorem chunkListPrefix {T : Type _} (xs : List T) (n k : Nat) :
    (List.ofFn fun i : Fin k => (xs.drop (i.val * n)).take n).flatten = xs.take (k * n) := by
  induction k with
  | zero => simp
  | succ k ih =>
    rw [List.ofFn_succ', List.concat_eq_append, List.flatten_append, Nat.succ_mul, List.take_add]
    simp only [Fin.val_castSucc, Fin.val_last, List.flatten_cons, List.flatten_nil,
      List.append_nil, ih]

@[simp]
theorem core.slice.Slice.as_chunks_mut.zero {T : Type _} (s : Slice T) :
    core.slice.Slice.as_chunks_mut 0#usize s = fail .panic := by
  simp [core.slice.Slice.as_chunks_mut, core.slice.Slice.as_chunks]

@[step]
theorem core.slice.Slice.as_chunks_mut.spec {T : Type _} (n : Usize) (s : Slice T)
    (positive : 0 < n.val) :
    core.slice.Slice.as_chunks_mut n s
      ⦃ (p : Slice (Array T n) × Slice T) (back : (Slice (Array T n) × Slice T) → Slice T) =>
        p.1.val.length = s.val.length / n.val ∧
        p.2.val.length = s.val.length % n.val ∧
        (∀ i (hi : i < p.1.val.length),
          p.1.val[i].val = (s.val.drop (i * n.val)).take n.val) ∧
        p.2.val = s.val.drop (p.1.val.length * n.val) ∧
        p.1.val.flatMap (·.val) ++ p.2.val = s.val ∧
        (∀ chunks rest, chunks.val.length = p.1.val.length → rest.val.length = p.2.val.length →
          (back (chunks, rest)).val = chunks.val.flatMap (·.val) ++ rest.val) ⦄ := by
  simp only [core.slice.Slice.as_chunks_mut, core.slice.Slice.as_chunks,
    Nat.ne_of_gt positive, ↓reduceIte, Bind.bind, bind_ok, WP.spec_ok, WP.uncurry'_pair, Slice.from_val,
    List.length_ofFn, List.length_drop]
  have rem : s.val.length - s.val.length / n.val * n.val = s.val.length % n.val := by
    rw [Nat.mul_comm, Nat.mod_eq_sub_mul_div]
  refine ⟨trivial, rem, ?_, trivial, ?_, ?_⟩
  · intro i hi
    simp only [List.getElem_ofFn, Array.from_val]
  · rw [List.flatMap_def, List.map_ofFn]
    simp only [Function.comp_def, Array.from_val, chunkListPrefix,
      List.take_append_drop]
  · intro chunks rest hc hr
    rw [rem] at hr
    simp [hc, hr]

@[expose, simp, rust_fun
  "alloc::vec::{core::convert::AsRef<alloc::vec::Vec<@T>, [@T]>}::as_ref"
  (keepParams := [true, false])]
def alloc.vec.Vec.as_ref {T : Type _} (v : alloc.vec.Vec T) : Result (Slice T) :=
  ok v.deref

@[expose, reducible, rust_trait_impl "core::convert::AsRef<alloc::vec::Vec<@T>, [@T]>"
  (keepParams := [true, false])]
def core.convert.AsRefVec (T : Type _) : core.convert.AsRef (alloc.vec.Vec T) (Slice T) where
  as_ref := alloc.vec.Vec.as_ref

/-- Model of the reflexive slice implementation of [`AsRef`](https://doc.rust-lang.org/core/convert/trait.AsRef.html).
A slice already has the required representation. -/
@[expose, simp, rust_fun "core::convert::{core::convert::AsRef<[@T], [@T]>}::as_ref"]
def core.convert.AsRefSlice.as_ref {T : Type _} (s : Slice T) : Result (Slice T) :=
  ok s

@[step]
theorem core.convert.AsRefSlice.as_ref.spec {T : Type _} (s : Slice T) :
    core.convert.AsRefSlice.as_ref s ⦃ r => r = s ⦄ := by
  simp

@[expose, reducible, rust_trait_impl "core::convert::AsRef<[@T], [@T]>"]
def core.convert.AsRefSlice (T : Type _) : core.convert.AsRef (Slice T) (Slice T) where
  as_ref := core.convert.AsRefSlice.as_ref

/-- [`AsRef` for a shared reference](https://doc.rust-lang.org/core/convert/trait.AsRef.html#generic-implementations)
forwards to the underlying implementation, including any failure it returns.
Shared references are erased in the Lean translation. -/
@[expose, simp, step_simps, rust_fun "core::convert::{core::convert::AsRef<&'0 @T, @U>}::as_ref"]
def core.convert.AsRefShared.as_ref {T U : Type _} (inst : core.convert.AsRef T U) (x : T) :
    Result U :=
  inst.as_ref x

@[step]
theorem core.convert.AsRefShared.as_ref.spec {T U : Type _} (inst : core.convert.AsRef T U)
    (x : T) (post : U → Prop) (h : inst.as_ref x ⦃ post ⦄) :
    core.convert.AsRefShared.as_ref inst x ⦃ post ⦄ :=
  h

@[expose, reducible, rust_trait_impl "core::convert::AsRef<&'0 @T, @U>"]
def core.convert.AsRefShared {T U : Type _} (inst : core.convert.AsRef T U) :
    core.convert.AsRef T U where
  as_ref := core.convert.AsRefShared.as_ref inst

-- As with DebugBool, formatting succeeds and the formatter is opaque.
@[expose, rust_fun "core::fmt::num::{core::fmt::LowerHex<u64>}::fmt"]
def core.fmt.LowerHexU64.format (_ : U64) (fmt : core.fmt.Formatter) :
    Result (core.result.Result Unit core.fmt.Error × core.fmt.Formatter) :=
  ok (.Ok (), fmt)

@[expose, reducible, rust_trait_impl "core::fmt::LowerHex<u64>"]
def core.fmt.LowerHexU64 : core.fmt.LowerHex U64 where
  fmt := core.fmt.LowerHexU64.format

@[expose, rust_fun "core::option::{core::option::Option<@T>}::is_none_or"]
def core.option.Option.is_none_or {T P : Type _} (pred : core.ops.function.FnOnce P T Bool)
    (x : Option T) (p : P) : Result Bool :=
  match x with
  | none => ok true
  | some a => pred.call_once p a

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<[@T], [@U; @N]>}::eq"]
def core.array.equality.SliceArray.eq {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (s : Slice T) (a : Array U N) : Result Bool :=
  if s.val.length = a.val.length then
    List.allM (fun (x, y) => cmp.eq x y) (s.val.zip a.val)
  else ok false

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<[@T], [@U; @N]>}::ne"]
def core.array.equality.SliceArray.ne {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (s : Slice T) (a : Array U N) : Result Bool := do
  let same ← core.array.equality.SliceArray.eq cmp s a
  ok (!same)

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<[@T; @N], [@U]>}::eq"]
def core.array.equality.ArraySlice.eq {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (a : Array T N) (s : Slice U) : Result Bool :=
  if a.val.length = s.val.length then
    List.allM (fun (x, y) => cmp.eq x y) (a.val.zip s.val)
  else ok false

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<[@T; @N], [@U]>}::ne"]
def core.array.equality.ArraySlice.ne {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (a : Array T N) (s : Slice U) : Result Bool := do
  let same ← core.array.equality.ArraySlice.eq cmp a s
  ok (!same)

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<[@T; @N], &'0 [@U]>}::eq"]
def core.array.equality.ArraySharedSlice.eq {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (a : Array T N) (s : Slice U) : Result Bool :=
  core.array.equality.ArraySlice.eq cmp a s

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<[@T; @N], &'0 [@U]>}::ne"]
def core.array.equality.ArraySharedSlice.ne {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (a : Array T N) (s : Slice U) : Result Bool :=
  core.array.equality.ArraySlice.ne cmp a s

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<&'0 [@T], [@U; @N]>}::ne"]
def core.array.equality.SharedSliceArray.ne {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (s : Slice T) (a : Array U N) : Result Bool :=
  core.array.equality.SliceArray.ne cmp s a

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<&'0 [@T], [@U; @N]>}::eq"]
def core.array.equality.SharedSliceArray.eq {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (s : Slice T) (a : Array U N) : Result Bool :=
  core.array.equality.SliceArray.eq cmp s a

/-- A chunk of length zero is present even on an empty slice. -/
@[expose, rust_fun "core::slice::{[@T]}::first_chunk"]
def core.slice.Slice.first_chunk {T : Type _} (n : Usize) (s : Slice T) :
    Result (Option (Array T n)) :=
  if h : n.val ≤ s.val.length then
    ok (some (Array.from (s.val.take n.val) (by simp; omega)))
  else ok none

@[expose, rust_fun "core::slice::{[@T]}::last_chunk"]
def core.slice.Slice.last_chunk {T : Type _} (n : Usize) (s : Slice T) :
    Result (Option (Array T n)) :=
  if h : n.val ≤ s.val.length then
    ok (some (Array.from (s.val.drop (s.val.length - n.val)) (by simp; omega)))
  else ok none

@[expose, rust_fun "core::slice::{[@T]}::split_first_chunk"]
def core.slice.Slice.split_first_chunk {T : Type _} (n : Usize) (s : Slice T) :
    Result (Option (Array T n × Slice T)) :=
  if h : n.val ≤ s.val.length then
    ok (some (Array.from (s.val.take n.val) (by simp; omega), s.drop n))
  else ok none

@[step]
theorem core.slice.Slice.first_chunk.spec {T : Type _} (n : Usize) (s : Slice T) :
    core.slice.Slice.first_chunk n s ⦃ r =>
      (n.val ≤ s.val.length → ∃ a, r = some a ∧ a.val = s.val.take n.val) ∧
      (s.val.length < n.val → r = none) ⦄ := by
  unfold core.slice.Slice.first_chunk
  split <;> simp_all [WP.spec_ok]

@[step]
theorem core.slice.Slice.last_chunk.spec {T : Type _} (n : Usize) (s : Slice T) :
    core.slice.Slice.last_chunk n s ⦃ r =>
      (n.val ≤ s.val.length → ∃ a, r = some a ∧ a.val = s.val.drop (s.val.length - n.val)) ∧
      (s.val.length < n.val → r = none) ⦄ := by
  unfold core.slice.Slice.last_chunk
  split <;> simp_all [WP.spec_ok]

@[step]
theorem core.slice.Slice.split_first_chunk.spec {T : Type _} (n : Usize) (s : Slice T) :
    core.slice.Slice.split_first_chunk n s ⦃ r =>
      (n.val ≤ s.val.length → ∃ a, r = some (a, s.drop n) ∧ a.val = s.val.take n.val) ∧
      (s.val.length < n.val → r = none) ⦄ := by
  unfold core.slice.Slice.split_first_chunk
  split <;> simp_all [WP.spec_ok]

/-- Model of [slice::first_chunk_mut](https://doc.rust-lang.org/std/primitive.slice.html#method.first_chunk_mut).
A successful borrow can only replace the first N elements. A missing
borrow never changes the slice, including if the caller supplies a value
to its backward function. -/
@[expose, rust_fun "core::slice::{[@T]}::first_chunk_mut"]
def core.slice.Slice.first_chunk_mut {T : Type _} (n : Usize) (s : Slice T) :
    Result (Option (Array T n) × (Option (Array T n) → Slice T)) :=
  if h : n.val ≤ s.val.length then
    ok (some (.from (s.val.take n.val) (by simp [Nat.min_eq_left h])),
        fun replacement => match replacement with
          | none => s
          | some a => .from (a.val ++ s.val.drop n.val) (by
              have := s.property
              simp only [List.length_append, Array.property, List.length_drop]
              omega))
  else ok (none, fun _ => s)

@[step]
theorem core.slice.Slice.first_chunk_mut.spec {T : Type _} (n : Usize) (s : Slice T) :
    core.slice.Slice.first_chunk_mut n s ⦃ out =>
      out.2 out.1 = s ∧
      (n.val ≤ s.val.length → ∃ a, out.1 = some a ∧ a.val = s.val.take n.val ∧
        ∀ b, (out.2 (some b)).val = b.val ++ s.val.drop n.val) ∧
      (s.val.length < n.val → out.1 = none ∧ ∀ r, out.2 r = s) ⦄ := by
  unfold core.slice.Slice.first_chunk_mut
  split
  · rename_i h
    simp [WP.spec_ok, h, Nat.not_lt.mpr h, Slice.ext_iff]
  · rename_i h
    simp [WP.spec_ok, h]


-- A function item taking &mut [T] and lending &mut [T; N] has a
-- backward function. FnOnce's ordinary, by-value output would lose it.
-- Keep the actual function as the argument, even for the standard
-- first_chunk_mut item. The adapter just applies it.
structure core.ops.function.LendingOnce (F A B : Type _) where
  call_once : F → A → Result (B × (B → A))

@[expose, rust_fun
  "core::slice::{[@T]}::{core::ops::function::FnOnce<@, (&'0 mut [@T]), core::option::Option<&'0 mut [@T; @N]>>}::call_once"]
def core.ops.function.LendingSlice.call_once {T : Type _} {N : Usize}
    (f : Slice T → Result (Option (Array T N) × (Option (Array T N) → Slice T))) (x : Slice T) :
    Result (Option (Array T N) × (Option (Array T N) → Slice T)) :=
  f x

@[expose, reducible, rust_trait_impl
  "core::ops::function::FnOnce<@, (&'0 mut [@T]), core::option::Option<&'0 mut [@T; @N]>>"]
def core.ops.function.LendingSlice (T : Type _) (N : Usize) :
    core.ops.function.LendingOnce
      (Slice T → Result (Option (Array T N) × (Option (Array T N) → Slice T)))
      (Slice T) (Option (Array T N)) where
  call_once := core.ops.function.LendingSlice.call_once

@[expose]
def core.option.Option.and_then_mut {T U F : Type _}
    (fnOnce : core.ops.function.LendingOnce F T (Option U)) (x : Option T) (f : F) :
    Result (Option U × (Option U → Option T)) :=
  match x with
  | none => ok (none, fun _ => none)
  | some a => do
    let (y, back) ← fnOnce.call_once f a
    ok (y, fun b => some (back b))

@[expose]
def core.option.Option.ok_or_mut {T E : Type _} (x : Option T) (e : E) :
    Result (core.result.Result T E × (core.result.Result T E → Option T)) :=
  match x with
  | some a => ok (.Ok a, fun r => match r with | .Ok b => some b | .Err _ => x)
  | none => ok (.Err e, fun _ => none)

@[expose]
def core.result.Result.Insts.CoreOpsTry.branch_mut {T E : Type _} (r : core.result.Result T E) :
    Std.Result (core.ops.control_flow.ControlFlow (core.result.Result Never E) T ×
      (core.ops.control_flow.ControlFlow (core.result.Result Never E) T → core.result.Result T E)) :=
  match r with
  | .Ok a => .ok (.Continue a, fun cf => match cf with | .Continue b => .Ok b | .Break _ => r)
  | .Err e => .ok (.Break (.Err e), fun _ => r)

/-- Keep the needle on the left, including for user-defined PartialEq. -/
@[expose, rust_fun "core::slice::{[@T]}::starts_with"]
def core.slice.Slice.starts_with {T : Type _} (eq : core.cmp.PartialEq T T)
    (s needle : Slice T) : Result Bool :=
  if needle.length ≤ s.length then
    core.slice.cmp.PartialEqSlice.eq eq needle
      (.from (s.val.take needle.length) ((List.length_take_le _ _).trans needle.length_ineq))
  else ok false

/-- The standard byte comparison observes exactly the two lists of octets. -/
theorem core.slice.cmp.PartialEqSlice.eq_u8 (x y : Slice U8) :
    core.slice.cmp.PartialEqSlice.eq core.cmp.PartialEqU8 x y =
      ok (x.val.map UScalar.val == y.val.map UScalar.val) := by
  have same : (x.val.map UScalar.val = y.val.map UScalar.val) ↔ x.val = y.val :=
    (List.map_injective_iff.mpr (fun _ _ h => UScalar.eq_of_val_eq h)).eq_iff
  have h := core.slice.cmp.PartialEqSlice.eq_homo_spec core.cmp.PartialEqU8 x y
    (fun a b => by
      change ok (decide (a ≠ b)) ⦃ r => r ↔ a ≠ b ⦄
      simp)
  cases he : core.slice.cmp.PartialEqSlice.eq core.cmp.PartialEqU8 x y <;>
    rw [he] at h <;> simp at h
  rename_i b
  congr 1
  apply Bool.eq_iff_iff.mpr
  simpa only [beq_iff_eq, same, Slice.eq_iff] using h

theorem core.slice.Slice.starts_with_u8 (x y : Slice U8) :
    core.slice.Slice.starts_with core.cmp.PartialEqU8 x y =
      ok ((y.val.map UScalar.val).isPrefixOf (x.val.map UScalar.val)) := by
  unfold core.slice.Slice.starts_with
  split
  · rw [core.slice.cmp.PartialEqSlice.eq_u8]
    congr 1
    apply Bool.eq_iff_iff.mpr
    simp only [List.isPrefixOf_iff_prefix, List.prefix_iff_eq_take, beq_iff_eq,
      List.length_map, ← List.map_take, Slice.from_val, Slice.length]
  · rename_i shorter
    have ne : (y.val.map UScalar.val).isPrefixOf (x.val.map UScalar.val) = false := by
      apply Bool.eq_false_iff.mpr
      intro h
      apply shorter
      simpa using (List.isPrefixOf_iff_prefix.mp h).length_le
    rw [ne]

/-- Synthetic helper for rustc's byte string patterns. Only used where
the result immediately branches on equality to zero. Never assigns an
ordering or a magnitude to an arbitrary raw pointer comparison. -/
@[expose, rust_fun "core::intrinsics::slice_prefix_mismatch"]
def core.intrinsics.slice_prefix_mismatch (left right : Slice U8) (n : Usize) :
    Result I32 :=
  if n.val ≤ left.length ∧ n.val ≤ right.length then
    ok (if left.val.take n.val = right.val.take n.val then 0#i32 else 1#i32)
  else fail .undef

@[step]
theorem core.intrinsics.slice_prefix_mismatch.spec (left right : Slice U8) (n : Usize)
    (hl : n.val ≤ left.length) (hr : n.val ≤ right.length) :
    core.intrinsics.slice_prefix_mismatch left right n
    ⦃ r => (r = 0#i32 ↔ left.val.take n.val = right.val.take n.val) ⦄ := by
  unfold core.intrinsics.slice_prefix_mismatch
  rw [ite_eq_left (And.intro hl hr)]
  split <;> simp_all

end Aeneas.Std
