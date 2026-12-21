module
public import Aeneas.Std.Scalar.CoreConvertNum
public import Aeneas.Std.Core.Convert
public section

namespace Aeneas.Std
open Result

/-- An unsigned source is zero-extended into the signed accumulator. -/
@[expose, rust_fun "core::convert::num::{core::convert::From<i128, u32>}::from"
  (canFail := false)]
def core.convert.num.FromI128U32.from (n : U32) : I128 :=
  UScalar.hcast .I128 n

@[simp, step_simps]
theorem core.convert.num.FromI128U32.from_val_eq (n : U32) :
    (core.convert.num.FromI128U32.from n).val = (n.val : Int) := by
  have h := UScalar.hcast_inBounds_spec .I128 n (by scalar_tac)
  simp only [lift,WP.spec_ok] at h
  exact h

@[expose, reducible, rust_trait_impl "core::convert::From<i128, u32>"]
def core.convert.num.FromI128U32 : core.convert.From I128 U32 where
  «from» n := ok (core.convert.num.FromI128U32.from n)

/-- Narrow only after checking both endpoints of the unsigned range. -/
@[expose, rust_fun
  "core::convert::num::{core::convert::TryFrom<u64, i128, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.TryFromU64I128.try_from (x : I128) :
    Result (core.result.Result U64 core.num.error.TryFromIntError) :=
  if 0 ≤ x.val ∧ x.val ≤ U64.max then
    ok (.Ok (IScalar.hcast .U64 x))
  else ok (.Err ())

@[expose, reducible, rust_trait_impl
  "core::convert::TryFrom<u64, i128, core::num::error::TryFromIntError>"]
def core.convert.num.TryFromU64I128 :
    core.convert.TryFrom U64 I128 core.num.error.TryFromIntError where
  try_from := core.convert.num.TryFromU64I128.try_from

@[step]
theorem core.convert.num.TryFromU64I128.try_from.step_spec (x : I128) :
    core.convert.num.TryFromU64I128.try_from x
    ⦃ (r : core.result.Result U64 core.num.error.TryFromIntError) =>
      (0 ≤ x.val ∧ x.val ≤ U64.max → ∃ y : U64, r = .Ok y ∧ (y.val : Int) = x.val) ∧
      (x.val < 0 ∨ U64.max < x.val → r = .Err ()) ⦄ := by
  unfold core.convert.num.TryFromU64I128.try_from
  split <;> rename_i h <;> simp only [WP.spec_ok]
  · refine ⟨fun _ => ⟨_,rfl,?_⟩,fun _ => by omega⟩
    have eq := IScalar.hcast_inBounds_spec .U64 x (by simpa only [UScalar.max_UScalarTy_U64_eq] using h)
    simpa only [lift,WP.spec_ok] using eq
  · exact ⟨fun ok => (h ok).elim,fun _ => trivial⟩

/-- A positive magnitude must fit below the sign bit. -/
@[expose, rust_fun
  "core::convert::num::{core::convert::TryFrom<i64, u64, core::num::error::TryFromIntError>}::try_from"]
def core.convert.num.TryFromI64U64.try_from (x : U64) :
    Result (core.result.Result I64 core.num.error.TryFromIntError) :=
  if h : x.val < 2^63 then
    ok (.Ok (.ofIntCore x.val (show -(2 : Int)^63 ≤ (x.val : Int) ∧ (x.val : Int) < 2^63 by omega)))
  else ok (.Err ())

@[expose, reducible, rust_trait_impl
  "core::convert::TryFrom<i64, u64, core::num::error::TryFromIntError>"]
def core.convert.num.TryFromI64U64 :
    core.convert.TryFrom I64 U64 core.num.error.TryFromIntError where
  try_from := core.convert.num.TryFromI64U64.try_from

@[step]
theorem core.convert.num.TryFromI64U64.try_from.step_spec (x : U64) :
    core.convert.num.TryFromI64U64.try_from x
    ⦃ (r : core.result.Result I64 core.num.error.TryFromIntError) =>
      (x.val < 2^63 → ∃ y : I64, r = .Ok y ∧ y.val = (x.val : Int)) ∧
      (2^63 ≤ x.val → r = .Err ()) ⦄ := by
  unfold core.convert.num.TryFromI64U64.try_from
  split <;> rename_i h <;> simp only [WP.spec_ok]
  · refine ⟨fun _ => ⟨_,rfl,?_⟩,fun _ => by omega⟩
    simp
  · exact ⟨fun ok => (h ok).elim,fun _ => trivial⟩

end Aeneas.Std
