module
public import Aeneas.Std.Core.Convert
public import Aeneas.Std.Alloc.Vec
public import Aeneas.Std.Core.Adapters
public import Aeneas.Std.Core.Fmt
public section

namespace Aeneas.Std
open Result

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

@[expose, simp, rust_fun
  "alloc::vec::{core::convert::AsRef<alloc::vec::Vec<@T>, [@T]>}::as_ref"
  (keepParams := [true, false])]
def alloc.vec.Vec.as_ref {T : Type _} (v : alloc.vec.Vec T) : Result (Slice T) :=
  ok v.deref

@[expose, reducible, rust_trait_impl "core::convert::AsRef<alloc::vec::Vec<@T>, [@T]>"
  (keepParams := [true, false])]
def core.convert.AsRefVec (T : Type _) : core.convert.AsRef (alloc.vec.Vec T) (Slice T) where
  as_ref := alloc.vec.Vec.as_ref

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

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<&'0 [@T], [@U; @N]>}::ne"]
def core.array.equality.SharedSliceArray.ne {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (s : Slice T) (a : Array U N) : Result Bool :=
  core.array.equality.SliceArray.ne cmp s a

@[expose, rust_fun "core::array::equality::{core::cmp::PartialEq<&'0 [@T], [@U; @N]>}::eq"]
def core.array.equality.SharedSliceArray.eq {T U : Type _} {N : Usize} (cmp : core.cmp.PartialEq T U)
    (s : Slice T) (a : Array U N) : Result Bool :=
  core.array.equality.SliceArray.eq cmp s a

end Aeneas.Std
