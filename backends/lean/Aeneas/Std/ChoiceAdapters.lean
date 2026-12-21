module
public import Aeneas.Std.Core.Convert
public import Aeneas.Std.String
public section

namespace Aeneas.Std

open Result

@[expose, rust_fun "core::option::{core::option::Option<@T>}::or"]
def core.option.Option.or {T : Type _} (a b : Option T) : Result (Option T) :=
  ok (a.or b)

@[step]
theorem core.option.Option.or.spec {T : Type _} (a b : Option T) :
    core.option.Option.or a b ⦃ x => x = if a.isSome then a else b ⦄ := by
  cases a <;> simp [core.option.Option.or]

@[expose, rust_fun "core::result::{core::result::Result<@T, @E>}::err"]
def core.result.Result.err {T E : Type _} (r : core.result.Result T E) : Aeneas.Std.Result (Option E) :=
  ok (match r with | .Ok _ => none | .Err e => some e)

@[step]
theorem core.result.Result.err.spec {T E : Type _} (r : core.result.Result T E) :
    core.result.Result.err r ⦃ e => ∀ x, e = some x ↔ r = .Err x ⦄ := by
  cases r <;> simp [core.result.Result.err]

/-- An absent option does not call the inner clone. Failure or changed
contents of a user-defined clone are preserved for a present value. -/
@[expose, rust_fun "core::option::{core::clone::Clone<core::option::Option<@T>>}::clone"]
def core.option.CloneOption.clone {T : Type _} (c : core.clone.Clone T) (v : Option T) :
    Result (Option T) :=
  match v with
  | none => ok none
  | some x => do
    let y ← c.clone x
    ok (some y)

@[expose, rust_fun "core::option::{core::clone::Clone<core::option::Option<@T>>}::clone_from"]
def core.option.CloneOption.clone_from {T : Type _} (c : core.clone.Clone T)
    (dst src : Option T) : Result (Option T) :=
  match dst, src with
  | some x, some y => do
    let z ← c.clone_from x y
    ok (some z)
  | _, _ => core.option.CloneOption.clone c src

@[expose, reducible, rust_trait_impl "core::clone::Clone<core::option::Option<@T>>"]
def core.clone.CloneOption {T : Type _} (c : core.clone.Clone T) : core.clone.Clone (Option T) :=
  ⟨core.option.CloneOption.clone c, core.option.CloneOption.clone_from c⟩

@[step]
theorem core.option.CloneOption.clone.spec {T : Type _} (c : core.clone.Clone T) (v : Option T)
    (h : ∀ x, v = some x → c.clone x = ok x) :
    core.option.CloneOption.clone c v ⦃ w => w = v ⦄ := by
  cases v with
  | none => simp [core.option.CloneOption.clone]
  | some x => simp [core.option.CloneOption.clone,h x rfl]

@[expose, rust_fun "core::convert::{core::convert::AsRef<str, str>}::as_ref"]
def core.convert.AsRefStr.as_ref (s : Str) : Result Str := ok s

@[expose, reducible, rust_trait_impl "core::convert::AsRef<str, str>"]
def core.convert.AsRefStr : core.convert.AsRef Str Str := ⟨AsRefStr.as_ref⟩

@[expose, rust_fun "alloc::boxed::{core::convert::AsRef<Box<@T>, @T>}::as_ref"
  (keepParams := [true, false])]
def alloc.boxed.AsRefBox.as_ref {T : Type _} (t : T) : Result T := ok t

@[expose, reducible, rust_trait_impl "core::convert::AsRef<Box<@T>, @T>"
  (keepParams := [true, false])]
def core.convert.AsRefBox (T : Type _) : core.convert.AsRef T T := ⟨alloc.boxed.AsRefBox.as_ref⟩

end Aeneas.Std
