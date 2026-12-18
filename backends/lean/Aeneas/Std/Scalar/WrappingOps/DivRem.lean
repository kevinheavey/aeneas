module
public import Aeneas.Std.Scalar.Core
public import Aeneas.Std.Scalar.Elab
public section

namespace Aeneas.Std

open Result Error ScalarElab

/-!
# Wrapping division and remainder

A zero divisor panics for both operations. On signed MIN and -1 the
quotient wraps to MIN and the remainder is zero. BitVec.sdiv and
BitVec.srem implement precisely these fixed-width signed operations.
-/

@[expose] def UScalar.wrapping_div {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  if y.bv != 0 then ok ⟨ BitVec.udiv x.bv y.bv ⟩ else fail divisionByZero

uscalar @[expose]
def core.num.«%S».wrapping_div (x y : «%S») : Result «%S» :=
  UScalar.wrapping_div x y

uscalar @[step]
theorem core.num.«%S».wrapping_div.spec (x y : «%S») (hy : y.bv ≠ 0) :
    core.num.«%S».wrapping_div x y ⦃ (z : «%S») => z.bv = BitVec.udiv x.bv y.bv ⦄ := by
  simp only [core.num.«%S».wrapping_div, UScalar.wrapping_div, ite_eq_left (bne_iff_ne.mpr hy), WP.spec_ok]

@[expose] def IScalar.wrapping_div {ty} (x y : IScalar ty) : Result (IScalar ty) :=
  if y.bv != 0 then ok ⟨ BitVec.sdiv x.bv y.bv ⟩ else fail divisionByZero

iscalar @[expose]
def core.num.«%S».wrapping_div (x y : «%S») : Result «%S» :=
  IScalar.wrapping_div x y

iscalar @[step]
theorem core.num.«%S».wrapping_div.spec (x y : «%S») (hy : y.bv ≠ 0) :
    core.num.«%S».wrapping_div x y ⦃ (z : «%S») => z.bv = BitVec.sdiv x.bv y.bv ⦄ := by
  simp only [core.num.«%S».wrapping_div, IScalar.wrapping_div, ite_eq_left (bne_iff_ne.mpr hy), WP.spec_ok]

attribute [rust_fun "core::num::{u8}::wrapping_div"] core.num.U8.wrapping_div
attribute [rust_fun "core::num::{u16}::wrapping_div"] core.num.U16.wrapping_div
attribute [rust_fun "core::num::{u32}::wrapping_div"] core.num.U32.wrapping_div
attribute [rust_fun "core::num::{u64}::wrapping_div"] core.num.U64.wrapping_div
attribute [rust_fun "core::num::{u128}::wrapping_div"] core.num.U128.wrapping_div
attribute [rust_fun "core::num::{usize}::wrapping_div"] core.num.Usize.wrapping_div
attribute [rust_fun "core::num::{i8}::wrapping_div"] core.num.I8.wrapping_div
attribute [rust_fun "core::num::{i16}::wrapping_div"] core.num.I16.wrapping_div
attribute [rust_fun "core::num::{i32}::wrapping_div"] core.num.I32.wrapping_div
attribute [rust_fun "core::num::{i64}::wrapping_div"] core.num.I64.wrapping_div
attribute [rust_fun "core::num::{i128}::wrapping_div"] core.num.I128.wrapping_div
attribute [rust_fun "core::num::{isize}::wrapping_div"] core.num.Isize.wrapping_div

@[expose] def UScalar.wrapping_rem {ty} (x y : UScalar ty) : Result (UScalar ty) :=
  if y.bv != 0 then ok ⟨ BitVec.umod x.bv y.bv ⟩ else fail divisionByZero

uscalar @[expose]
def core.num.«%S».wrapping_rem (x y : «%S») : Result «%S» :=
  UScalar.wrapping_rem x y

uscalar @[step]
theorem core.num.«%S».wrapping_rem.spec (x y : «%S») (hy : y.bv ≠ 0) :
    core.num.«%S».wrapping_rem x y ⦃ (z : «%S») => z.bv = BitVec.umod x.bv y.bv ⦄ := by
  simp only [core.num.«%S».wrapping_rem, UScalar.wrapping_rem, ite_eq_left (bne_iff_ne.mpr hy), WP.spec_ok]

@[expose] def IScalar.wrapping_rem {ty} (x y : IScalar ty) : Result (IScalar ty) :=
  if y.bv != 0 then ok ⟨ BitVec.srem x.bv y.bv ⟩ else fail divisionByZero

iscalar @[expose]
def core.num.«%S».wrapping_rem (x y : «%S») : Result «%S» :=
  IScalar.wrapping_rem x y

iscalar @[step]
theorem core.num.«%S».wrapping_rem.spec (x y : «%S») (hy : y.bv ≠ 0) :
    core.num.«%S».wrapping_rem x y ⦃ (z : «%S») => z.bv = BitVec.srem x.bv y.bv ⦄ := by
  simp only [core.num.«%S».wrapping_rem, IScalar.wrapping_rem, ite_eq_left (bne_iff_ne.mpr hy), WP.spec_ok]

attribute [rust_fun "core::num::{u8}::wrapping_rem"] core.num.U8.wrapping_rem
attribute [rust_fun "core::num::{u16}::wrapping_rem"] core.num.U16.wrapping_rem
attribute [rust_fun "core::num::{u32}::wrapping_rem"] core.num.U32.wrapping_rem
attribute [rust_fun "core::num::{u64}::wrapping_rem"] core.num.U64.wrapping_rem
attribute [rust_fun "core::num::{u128}::wrapping_rem"] core.num.U128.wrapping_rem
attribute [rust_fun "core::num::{usize}::wrapping_rem"] core.num.Usize.wrapping_rem
attribute [rust_fun "core::num::{i8}::wrapping_rem"] core.num.I8.wrapping_rem
attribute [rust_fun "core::num::{i16}::wrapping_rem"] core.num.I16.wrapping_rem
attribute [rust_fun "core::num::{i32}::wrapping_rem"] core.num.I32.wrapping_rem
attribute [rust_fun "core::num::{i64}::wrapping_rem"] core.num.I64.wrapping_rem
attribute [rust_fun "core::num::{i128}::wrapping_rem"] core.num.I128.wrapping_rem
attribute [rust_fun "core::num::{isize}::wrapping_rem"] core.num.Isize.wrapping_rem

end Aeneas.Std
