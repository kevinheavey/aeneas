module
public import Aeneas.Std.Core.Adapters
public import Aeneas.Std.Core.Convert
public section

/-! `Try` for `Option` and `Result`, as Charon names it once the associated
types of `Try` are parameters (`--exclude=core::ops::try_trait::Residual`). -/
namespace Aeneas.Std

@[expose, simp, rust_fun
  "core::option::{core::ops::try_trait::Try<core::option::Option<@T>, @T, core::option::Option<!>>}::branch"]
def core.option.TryOption.branch {T : Type _} (x : Option T) :
    Result (core.ops.control_flow.ControlFlow (Option Never) T) :=
  core.option.Try.branch x

@[expose, simp, rust_fun
  "core::option::{core::ops::try_trait::Try<core::option::Option<@T>, @T, core::option::Option<!>>}::from_output"]
def core.option.TryOption.from_output {T : Type _} (x : T) : Result (Option T) := .ok (some x)

@[expose, simp, rust_fun
  "core::result::{core::ops::try_trait::Try<core::result::Result<@T, @E>, @T, core::result::Result<!, @E>>}::branch"]
def core.result.TryResult.branch {T E : Type _} (x : core.result.Result T E) :
    Std.Result (core.ops.control_flow.ControlFlow (core.result.Result Never E) T) :=
  core.result.Result.Insts.CoreOpsTry.branch x

@[expose, simp, rust_fun
  "core::result::{core::ops::try_trait::Try<core::result::Result<@T, @E>, @T, core::result::Result<!, @E>>}::from_output"]
def core.result.TryResult.from_output {T : Type _} (E : Type _) (x : T) :
    Std.Result (core.result.Result T E) := .ok (.Ok x)

@[expose, reducible, rust_trait_impl
  "core::ops::try_trait::FromResidual<core::option::Option<@T>, core::option::Option<!>>"]
def core.ops.try_trait.FromResidualOption (T : Type _) :
    core.ops.try_trait.FromResidual (Option T) (Option Never) where
  from_residual := core.option.FromResidual.from_residual T

@[expose, reducible, rust_trait_impl
  "core::ops::try_trait::Try<core::option::Option<@T>, @T, core::option::Option<!>>"]
def core.ops.try_trait.TryOption (T : Type _) :
    core.ops.try_trait.Try (Option T) T (Option Never) where
  FromResidualInst := core.ops.try_trait.FromResidualOption T
  from_output := core.option.TryOption.from_output
  branch := core.option.TryOption.branch

@[expose, reducible, rust_trait_impl
  "core::ops::try_trait::FromResidual<core::result::Result<@T, @F>, core::result::Result<!, @E>>"]
def core.ops.try_trait.FromResidualResult (T : Type) {E F : Type} (convert : core.convert.From F E) :
    core.ops.try_trait.FromResidual (core.result.Result T F) (core.result.Result Never E) where
  from_residual := core.result.Result.Insts.CoreOpsTry_traitFromResidualResult.from_residual T convert

@[expose, reducible, rust_trait_impl
  "core::ops::try_trait::Try<core::result::Result<@T, @E>, @T, core::result::Result<!, @E>>"]
def core.ops.try_trait.TryResult (T E : Type) :
    core.ops.try_trait.Try (core.result.Result T E) T (core.result.Result Never E) where
  FromResidualInst := core.ops.try_trait.FromResidualResult T (core.convert.FromSame E)
  from_output := core.result.TryResult.from_output E
  branch := core.result.TryResult.branch

/-- Only payloads of the same variant are compared. -/
@[expose, rust_fun
  "core::result::{core::cmp::PartialEq<core::result::Result<@T, @E>, core::result::Result<@T, @E>>}::eq"]
def core.result.PartialEqResult.eq {T E : Type _} (value : core.cmp.PartialEq T T)
    (error : core.cmp.PartialEq E E) (x y : core.result.Result T E) : Std.Result Bool :=
  match x, y with
  | .Ok a, .Ok b => value.eq a b
  | .Err a, .Err b => error.eq a b
  | _, _ => .ok false

end Aeneas.Std
