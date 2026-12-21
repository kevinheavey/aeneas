module
public import Aeneas.Std.ParseInt
public section

namespace Aeneas.Std

open Result

@[rust_trait "core::str::traits::FromStr"]
structure core.str.traits.FromStr (Self Err : Type _) where
  from_str : Str → Result (core.result.Result Self Err)

@[expose, rust_fun "core::str::{str}::parse"]
def core.str.Str.parse {F E : Type _} (inst : core.str.traits.FromStr F E)
    (s : Str) : Result (core.result.Result F E) :=
  inst.from_str s

namespace core.num.decimal

open core.num.error

/-- The byte itself is checked before reporting overflow at that
position. A later invalid byte cannot mask an earlier overflow. -/
@[expose]
def scan (limit : Nat) (overflow : IntErrorKind) (acc : Nat) :
    List Nat → core.result.Result Nat ParseIntError
  | [] => .Ok acc
  | b :: bs =>
    if radix.digit b < 10 then
      let next := acc * 10 + radix.digit b
      if limit < next then .Err ⟨overflow⟩
      else scan limit overflow next bs
    else .Err ⟨.InvalidDigit⟩

/-- Decimal integer syntax for Rust's `FromStr`, including the
distinction between empty input and a sign without digits. -/
@[expose]
def split (signed : Bool) : List Nat → core.result.Result (Bool × List Nat) ParseIntError
  | [] => .Err ⟨.Empty⟩
  | b :: bs =>
    if b = 43 ∨ (signed ∧ b = 45) then
      if bs.isEmpty then .Err ⟨.InvalidDigit⟩ else .Ok (b == 45, bs)
    else .Ok (false, b :: bs)

/-- Recognise a signed decimal and check both endpoints of the
asymmetric signed interval. Accumulate the magnitude of a negative
input directly so that the most negative integer can be parsed. -/
@[expose]
def signed (ty : IScalarTy) (s : Str) :
    core.result.Result (IScalar ty) ParseIntError :=
  match split true (s.val.map UScalar.val) with
  | .Err e => .Err e
  | .Ok (neg, bs) =>
    let edge := 2 ^ (ty.numBits - 1)
    let limit := if neg then edge else edge - 1
    let err : IntErrorKind := if neg then .NegOverflow else .PosOverflow
    match scan limit err 0 bs with
    | .Err e => .Err e
    | .Ok n => .Ok ⟨BitVec.ofInt _ (if neg then -(n : Int) else n)⟩

@[expose]
def unsigned (ty : UScalarTy) (s : Str) :
    core.result.Result (UScalar ty) ParseIntError :=
  match split false (s.val.map UScalar.val) with
  | .Err e => .Err e
  | .Ok (_, bs) =>
    match scan (2^ty.numBits - 1) .PosOverflow 0 bs with
    | .Err e => .Err e
    | .Ok n => .Ok ⟨BitVec.ofNat _ n⟩

end core.num.decimal

open core.num.error core.str.traits

@[expose, rust_fun "core::num::{core::str::traits::FromStr<i8, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrI8.from_str (s : Str) : Result (core.result.Result I8 ParseIntError) :=
  ok (core.num.decimal.signed .I8 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<i8, core::num::error::ParseIntError>"]
def core.num.FromStrI8 : FromStr I8 ParseIntError := ⟨core.num.FromStrI8.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<i16, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrI16.from_str (s : Str) : Result (core.result.Result I16 ParseIntError) :=
  ok (core.num.decimal.signed .I16 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<i16, core::num::error::ParseIntError>"]
def core.num.FromStrI16 : FromStr I16 ParseIntError := ⟨core.num.FromStrI16.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<i32, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrI32.from_str (s : Str) : Result (core.result.Result I32 ParseIntError) :=
  ok (core.num.decimal.signed .I32 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<i32, core::num::error::ParseIntError>"]
def core.num.FromStrI32 : FromStr I32 ParseIntError := ⟨core.num.FromStrI32.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<i64, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrI64.from_str (s : Str) : Result (core.result.Result I64 ParseIntError) :=
  ok (core.num.decimal.signed .I64 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<i64, core::num::error::ParseIntError>"]
def core.num.FromStrI64 : FromStr I64 ParseIntError := ⟨core.num.FromStrI64.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<i128, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrI128.from_str (s : Str) : Result (core.result.Result I128 ParseIntError) :=
  ok (core.num.decimal.signed .I128 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<i128, core::num::error::ParseIntError>"]
def core.num.FromStrI128 : FromStr I128 ParseIntError := ⟨core.num.FromStrI128.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<isize, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrIsize.from_str (s : Str) : Result (core.result.Result Isize ParseIntError) :=
  ok (core.num.decimal.signed .Isize s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<isize, core::num::error::ParseIntError>"]
def core.num.FromStrIsize : FromStr Isize ParseIntError := ⟨core.num.FromStrIsize.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<u8, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrU8.from_str (s : Str) : Result (core.result.Result U8 ParseIntError) :=
  ok (core.num.decimal.unsigned .U8 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<u8, core::num::error::ParseIntError>"]
def core.num.FromStrU8 : FromStr U8 ParseIntError := ⟨core.num.FromStrU8.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<u16, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrU16.from_str (s : Str) : Result (core.result.Result U16 ParseIntError) :=
  ok (core.num.decimal.unsigned .U16 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<u16, core::num::error::ParseIntError>"]
def core.num.FromStrU16 : FromStr U16 ParseIntError := ⟨core.num.FromStrU16.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<u32, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrU32.from_str (s : Str) : Result (core.result.Result U32 ParseIntError) :=
  ok (core.num.decimal.unsigned .U32 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<u32, core::num::error::ParseIntError>"]
def core.num.FromStrU32 : FromStr U32 ParseIntError := ⟨core.num.FromStrU32.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<u64, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrU64.from_str (s : Str) : Result (core.result.Result U64 ParseIntError) :=
  ok (core.num.decimal.unsigned .U64 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<u64, core::num::error::ParseIntError>"]
def core.num.FromStrU64 : FromStr U64 ParseIntError := ⟨core.num.FromStrU64.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<u128, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrU128.from_str (s : Str) : Result (core.result.Result U128 ParseIntError) :=
  ok (core.num.decimal.unsigned .U128 s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<u128, core::num::error::ParseIntError>"]
def core.num.FromStrU128 : FromStr U128 ParseIntError := ⟨core.num.FromStrU128.from_str⟩

@[expose, rust_fun "core::num::{core::str::traits::FromStr<usize, core::num::error::ParseIntError>}::from_str"]
def core.num.FromStrUsize.from_str (s : Str) : Result (core.result.Result Usize ParseIntError) :=
  ok (core.num.decimal.unsigned .Usize s)

@[expose, reducible, rust_trait_impl "core::str::traits::FromStr<usize, core::num::error::ParseIntError>"]
def core.num.FromStrUsize : FromStr Usize ParseIntError := ⟨core.num.FromStrUsize.from_str⟩

end Aeneas.Std
