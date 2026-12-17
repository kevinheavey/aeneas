module
public import Aeneas.Std.Scalar.CloneCopy
public import Aeneas.Std.Scalar.Elab
public section

namespace Aeneas.Std
open Result ScalarElab

-- Rust's sealed ZeroablePrimitive trait relates each integer to its nonzero
-- representation. Keep the proof in the inner type, including for signed values.
@[rust_trait "core::num::nonzero::ZeroablePrimitive"
  (parentClauses := ["markerCopyInst", "markerCopySelfNonZeroInnerInst"])]
structure core.num.nonzero.ZeroablePrimitive (T Inner : Type) where
  markerCopyInst : core.marker.Copy T
  markerCopySelfNonZeroInnerInst : core.marker.Copy Inner
  toInner : T → Option Inner
  fromInner : Inner → T

scalar abbrev core.num.niche_types.NonZero'SInner := { x : «%S» // x.val ≠ 0 }

-- The derived Clone implementation copies the value and its invariant.
scalar @[expose, simp]
def core.num.niche_types.NonZero'SInner.clone (x : core.num.niche_types.NonZero'SInner) :
    Result core.num.niche_types.NonZero'SInner := ok x

scalar @[expose, reducible]
def core.num.nonzero.ZeroablePrimitive'S :
    core.num.nonzero.ZeroablePrimitive «%S» core.num.niche_types.NonZero'SInner where
  markerCopyInst := core.marker.Copy'S
  markerCopySelfNonZeroInnerInst := BuiltinCopy _
  toInner x := if h : x.val = 0 then none else some ⟨x, h⟩
  fromInner x := x.val

@[rust_type "core::num::nonzero::NonZero" (body := .opaque)]
structure core.num.nonzero.NonZero (_T Inner : Type) where
  inner : Inner

@[expose, simp, rust_fun
  "core::num::nonzero::{core::num::nonzero::NonZero<@T, @I>}::new"]
def core.num.nonzero.NonZero.new {T I : Type} (p : core.num.nonzero.ZeroablePrimitive T I)
    (x : T) : Result (Option (core.num.nonzero.NonZero T I)) :=
  ok ((p.toInner x).map core.num.nonzero.NonZero.mk)

@[expose, simp, rust_fun
  "core::num::nonzero::{core::num::nonzero::NonZero<@T, @I>}::get"]
def core.num.nonzero.NonZero.get {T I : Type} (p : core.num.nonzero.ZeroablePrimitive T I)
    (x : core.num.nonzero.NonZero T I) : Result T :=
  ok (p.fromInner x.inner)

end Aeneas.Std
