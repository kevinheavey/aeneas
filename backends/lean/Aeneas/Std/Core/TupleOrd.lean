module
public import Aeneas.Std.Core.Cmp
public import Aeneas.Std.Core.Ops
public section

namespace Aeneas.Std
open Result

/-- Pairs compare lexicographically. The second fields are compared only
when the first ones are equal, so a panic there cannot be observed otherwise. -/
@[expose, rust_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::partial_cmp"]
def core.tuple.PartialOrdPair.partial_cmp {U T : Type _} (first : core.cmp.PartialOrd U U)
    (second : core.cmp.PartialOrd T T) (x y : U × T) : Result (Option Ordering) := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => second.partial_cmp x.2 y.2
  | ordering => ok ordering

@[expose, rust_fun "core::tuple::{core::cmp::Ord<(@U, @T)>}::cmp"]
def core.tuple.OrdPair.cmp {U T : Type _} (first : core.cmp.Ord U)
    (second : core.cmp.Ord T) (x y : U × T) : Result Ordering := do
  match ← first.cmp x.1 y.1 with
  | .eq => second.cmp x.2 y.2
  | ordering => ok ordering

/-! rustc compares the first fields with `partial_cmp` and decides at once
unless they are equal; an incomparable pair answers `false`. -/

@[expose, rust_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::lt"]
def core.tuple.PartialOrdPair.lt {U T : Type _} (first : core.cmp.PartialOrd U U)
    (second : core.cmp.PartialOrd T T) (x y : U × T) : Result Bool := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => second.lt x.2 y.2
  | ordering => ok (ordering == some .lt)

@[expose, rust_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::le"]
def core.tuple.PartialOrdPair.le {U T : Type _} (first : core.cmp.PartialOrd U U)
    (second : core.cmp.PartialOrd T T) (x y : U × T) : Result Bool := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => second.le x.2 y.2
  | ordering => ok (ordering == some .lt)

@[expose, rust_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::gt"]
def core.tuple.PartialOrdPair.gt {U T : Type _} (first : core.cmp.PartialOrd U U)
    (second : core.cmp.PartialOrd T T) (x y : U × T) : Result Bool := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => second.gt x.2 y.2
  | ordering => ok (ordering == some .gt)

@[expose, rust_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::ge"]
def core.tuple.PartialOrdPair.ge {U T : Type _} (first : core.cmp.PartialOrd U U)
    (second : core.cmp.PartialOrd T T) (x y : U × T) : Result Bool := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => second.ge x.2 y.2
  | ordering => ok (ordering == some .gt)

/-! Triples compare in the same way. -/

@[expose, rust_fun
  "core::tuple::{core::cmp::PartialEq<(@V, @U, @T), (@V, @U, @T)>}::eq"]
def core.tuple.PartialEqTriple.eq {V U T : Type _} (first : core.cmp.PartialEq V V)
    (second : core.cmp.PartialEq U U) (third : core.cmp.PartialEq T T) (x y : V × U × T) : Result Bool := do
  if ← first.eq x.1 y.1 then core.tuple.PartialEqPair.eq second third x.2 y.2 else ok false

@[expose, rust_fun
  "core::tuple::{core::cmp::PartialEq<(@V, @U, @T), (@V, @U, @T)>}::ne"]
def core.tuple.PartialEqTriple.ne {V U T : Type _} (first : core.cmp.PartialEq V V)
    (second : core.cmp.PartialEq U U) (third : core.cmp.PartialEq T T) (x y : V × U × T) : Result Bool := do
  if ← first.ne x.1 y.1 then ok true else core.tuple.PartialEqPair.ne second third x.2 y.2

@[expose, rust_fun
  "core::tuple::{core::cmp::PartialOrd<(@V, @U, @T), (@V, @U, @T)>}::partial_cmp"]
def core.tuple.PartialOrdTriple.partial_cmp {V U T : Type _} (first : core.cmp.PartialOrd V V)
    (second : core.cmp.PartialOrd U U) (third : core.cmp.PartialOrd T T) (x y : V × U × T) :
    Result (Option Ordering) := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => core.tuple.PartialOrdPair.partial_cmp second third x.2 y.2
  | ordering => ok ordering

@[expose, rust_fun
  "core::tuple::{core::cmp::PartialOrd<(@V, @U, @T), (@V, @U, @T)>}::lt"]
def core.tuple.PartialOrdTriple.lt {V U T : Type _} (first : core.cmp.PartialOrd V V)
    (second : core.cmp.PartialOrd U U) (third : core.cmp.PartialOrd T T) (x y : V × U × T) :
    Result Bool := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => core.tuple.PartialOrdPair.lt second third x.2 y.2
  | ordering => ok (ordering == some .lt)

@[expose, rust_fun
  "core::tuple::{core::cmp::PartialOrd<(@V, @U, @T), (@V, @U, @T)>}::le"]
def core.tuple.PartialOrdTriple.le {V U T : Type _} (first : core.cmp.PartialOrd V V)
    (second : core.cmp.PartialOrd U U) (third : core.cmp.PartialOrd T T) (x y : V × U × T) :
    Result Bool := do
  match ← first.partial_cmp x.1 y.1 with
  | some .eq => core.tuple.PartialOrdPair.le second third x.2 y.2
  | ordering => ok (ordering == some .lt)

@[expose, rust_fun "core::tuple::{core::cmp::Ord<(@V, @U, @T)>}::cmp"]
def core.tuple.OrdTriple.cmp {V U T : Type _} (first : core.cmp.Ord V)
    (second : core.cmp.Ord U) (third : core.cmp.Ord T) (x y : V × U × T) : Result Ordering := do
  match ← first.cmp x.1 y.1 with
  | .eq => core.tuple.OrdPair.cmp second third x.2 y.2
  | ordering => ok ordering

/-! Methods of `Ordering`. -/

@[expose, rust_fun "core::cmp::{core::cmp::Ordering}::is_eq"]
def core.cmp.Ordering.is_eq (x : Ordering) : Result Bool := ok (x == .eq)

@[expose, rust_fun "core::cmp::{core::cmp::Ordering}::is_ne"]
def core.cmp.Ordering.is_ne (x : Ordering) : Result Bool := ok (x != .eq)

@[expose, rust_fun "core::cmp::{core::cmp::Ordering}::is_lt"]
def core.cmp.Ordering.is_lt (x : Ordering) : Result Bool := ok (x == .lt)

@[expose, rust_fun "core::cmp::{core::cmp::Ordering}::is_gt"]
def core.cmp.Ordering.is_gt (x : Ordering) : Result Bool := ok (x == .gt)

@[expose, rust_fun "core::cmp::{core::cmp::Ordering}::is_le"]
def core.cmp.Ordering.is_le (x : Ordering) : Result Bool := ok (x != .gt)

@[expose, rust_fun "core::cmp::{core::cmp::Ordering}::is_ge"]
def core.cmp.Ordering.is_ge (x : Ordering) : Result Bool := ok (x != .lt)

/-- The alternative runs only for equal arguments. -/
@[expose, rust_fun "core::cmp::{core::cmp::Ordering}::then_with"]
def core.cmp.Ordering.then_with {F : Type _} (inst : core.ops.function.FnOnce F Unit Ordering)
    (x : Ordering) (f : F) : Result Ordering :=
  match x with
  | .eq => inst.call_once f ()
  | _ => ok x

end Aeneas.Std
