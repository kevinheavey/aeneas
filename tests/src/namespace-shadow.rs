//@ [!lean] skip
//! Test: a variable shadowed by a namespace with the same name.
//!
//! A Rust module `cshadow` becomes the Lean namespace `cshadow`. If a function
//! binds a variable also called `cshadow`, then `cshadow.f` is parsed as a
//! projection out of the variable instead of a reference to the qualified
//! constant, and elaboration fails. The variable must hence be renamed.

pub mod cshadow {
    pub fn f(x: usize) -> usize {
        x
    }

    pub fn g(cshadow: usize) -> usize {
        f(cshadow)
    }
}

// Both a builtin namespace (Std.Usize) and a module path (cshadow.f)
// must remain visible, even when the first suffix is also taken.
pub fn qualified<Std>(value: Std, cshadow1: usize, cshadow: usize) -> (Std, usize, usize) {
    (value, cshadow1, cshadow::f(cshadow))
}
