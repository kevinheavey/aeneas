module
public meta import Aeneas.Extract.Extract
public import Aeneas.Std.Core.Fmt
public section

namespace Aeneas.Std

-- TODO
@[rust_type "core::panic::panic_info::PanicInfo"]
axiom core.panic.panic_info.PanicInfo : Type

/-! The functions that rustc calls to panic. Charon references them from panics, failed assertions
    and aborted unwinds; they all simply fail. -/

@[expose, rust_fun "core::panicking::panic"]
def core.panicking.panic (_ : Str) : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_fmt"]
def core.panicking.panic_fmt (_ : core.fmt.Arguments) : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_in_cleanup"]
def core.panicking.panic_in_cleanup : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_no_unwind"]
def core.panicking.panic_no_unwind : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::assert_failed"]
def core.panicking.assert_failed {T U : Type _} (_ : core.fmt.Debug T) (_ : core.fmt.Debug U)
  (_ : core.panicking.AssertKind) (_ : T) (_ : U) (_ : Option core.fmt.Arguments) :
  Result Never := .fail .panic

/-! What `panic!()`, `unreachable!()`, `unimplemented!()` and `todo!()` without arguments call. -/

@[expose, rust_fun "core::panicking::panic_default_msg"]
def core.panicking.panic_default_msg : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::unreachable_default_msg"]
def core.panicking.unreachable_default_msg : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::unimplemented_default_msg"]
def core.panicking.unimplemented_default_msg : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::todo_default_msg"]
def core.panicking.todo_default_msg : Result Never := .fail .panic

/-! What rustc calls when a checked arithmetic operation fails. The checks
themselves are translated as assertions, so these are only declared. -/

@[expose, rust_fun "core::panicking::panic_const::panic_const_add_overflow"]
def core.panicking.panic_const.panic_const_add_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_sub_overflow"]
def core.panicking.panic_const.panic_const_sub_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_mul_overflow"]
def core.panicking.panic_const.panic_const_mul_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_div_overflow"]
def core.panicking.panic_const.panic_const_div_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_rem_overflow"]
def core.panicking.panic_const.panic_const_rem_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_neg_overflow"]
def core.panicking.panic_const.panic_const_neg_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_shl_overflow"]
def core.panicking.panic_const.panic_const_shl_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_shr_overflow"]
def core.panicking.panic_const.panic_const_shr_overflow : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_div_by_zero"]
def core.panicking.panic_const.panic_const_div_by_zero : Result Never := .fail .panic

@[expose, rust_fun "core::panicking::panic_const::panic_const_rem_by_zero"]
def core.panicking.panic_const.panic_const_rem_by_zero : Result Never := .fail .panic

end Aeneas.Std
