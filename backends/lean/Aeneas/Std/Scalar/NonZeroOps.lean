module
public import Aeneas.Std.Scalar.Notations
public import Aeneas.Std.Scalar.Ops.Rem
public import Aeneas.Std.Scalar.NonZero
public import Aeneas.Std.Scalar.Pow
public import Aeneas.Std.Scalar.WrappingOps.Sub
public section

namespace Aeneas.Std
open Result

@[expose, rust_fun "core::hint::must_use"]
def core.hint.must_use {T : Type _} (x : T) : Result T := ok x

@[expose, rust_fun "core::num::{u64}::wrapping_neg"]
def core.num.U64.wrapping_neg (x : U64) : Result U64 :=
  ok (UScalar.wrapping_sub 0#u64 x)

@[expose, rust_fun "core::num::{i64}::wrapping_neg"]
def core.num.I64.wrapping_neg (x : I64) : Result I64 :=
  ok (IScalar.wrapping_sub 0#i64 x)

@[expose, rust_const
  "core::num::nonzero::{core::num::nonzero::NonZero<u64, core::num::niche_types::NonZeroU64Inner>}::MIN"]
def core.num.nonzero.NonZeroU64.MIN : core.num.nonzero.NonZero U64 core.num.niche_types.NonZeroU64Inner :=
  ⟨⟨1#u64, by decide⟩⟩

@[expose, rust_fun
  "core::num::nonzero::{core::num::nonzero::NonZero<u64, core::num::niche_types::NonZeroU64Inner>}::is_power_of_two"]
def core.num.nonzero.NonZeroU64.is_power_of_two
    (x : core.num.nonzero.NonZero U64 core.num.niche_types.NonZeroU64Inner) : Result Bool :=
  UScalar.is_power_of_two x.inner.val

@[expose, rust_fun
  "core::num::nonzero::{core::ops::arith::Rem<u64, core::num::nonzero::NonZero<u64, core::num::niche_types::NonZeroU64Inner>, u64>}::rem"]
def core.num.nonzero.RemU64NonZeroU64.rem (x : U64)
    (y : core.num.nonzero.NonZero U64 core.num.niche_types.NonZeroU64Inner) : Result U64 :=
  x % y.inner.val

end Aeneas.Std
