//@ [!lean] skip
//! Tests for nested borrows appearing *below a shared borrow*.
//!
//! Regression tests for:
//! - https://github.com/AeneasVerif/aeneas/issues/1099
//! - https://github.com/AeneasVerif/aeneas/issues/1170
//! - https://github.com/AeneasVerif/aeneas/issues/1393
#![feature(register_tool)]
#![register_tool(verify)]

// ============================================================
// Issue #1099: `&&u8` (shared borrow of a shared borrow) + `?`
// ============================================================

fn do_option() -> Option<()> {
    Some(())
}

/// A shared borrow of a shared borrow (`&&u8`) with an intermediate `?`.
pub fn double_ref_option(_arg: &&u8) -> Option<()> {
    do_option()?;
    Some(())
}

fn do_result() -> Result<(), ()> {
    Ok(())
}

/// Same as above, but with `Result` instead of `Option`.
pub fn double_ref_result(_arg: &&u8) -> Result<(), ()> {
    do_result()?;
    Ok(())
}

// ============================================================
// Issue #1170: `&self` on a struct storing a reference + `?`
// ============================================================

pub struct S<'a> {
    pub r: &'a u8,
}

fn f(x: u8) -> Result<u8, ()> {
    Ok(x)
}

impl<'a> S<'a> {
    /// `&self` borrows a value (`S<'a>`) whose type contains a reference, and
    /// the intermediate call `f(x)?` binds a result used afterwards.
    pub fn method_try(&self, x: u8) -> Result<u8, ()> {
        let y = f(x)?;
        Ok(y)
    }
}

#[verify::test]
pub fn shared_reborrow_same_tuple() {
    let y = (0, 0);
    let mut x = ((1, 2), &y);
    x.1 = &x.0;
    let xr = &x;
    let x11r = &(*(*xr).1).1;
    assert!(*x11r == 2);
    assert!(xr.0 .0 == 1);
    assert!(xr.1 .0 == 1);
}

#[verify::test]
pub fn shared_reborrow_same_box() {
    let y = (0, 0);
    let mut x = Box::new(((1, 2), &y));
    x.1 = &x.0;
    let xr = &x;
    let x11r = &(*(*xr).1).1;
    assert!(*x11r == 2);
    assert!(xr.0 .0 == 1);
}

#[verify::test]
pub fn shared_reborrow_inside_mut_borrow() {
    let y = (0, 0);
    let mut x = ((1, 2), &y);
    let xm = &mut x;
    xm.1 = &xm.0;
    let xr = &xm;
    let x11r = &(*(**xr).1).1;
    assert!(*x11r == 2);
    assert!(xr.0 .0 == 1);
    // Break the self-reference before ending the enclosing mutable borrow.
    xm.1 = &y;
}

pub fn shared_reborrow_from_input<'a>(x: &'a ((u32, u32), &'a (u32, u32))) -> &'a u32 {
    &(*x.1).1
}

#[verify::test]
pub fn shared_reborrow_from_input_test() {
    let y = (0, 0);
    let mut x = ((1, 2), &y);
    x.1 = &x.0;
    let r = shared_reborrow_from_input(&x);
    assert!(*r == 2);
}

// Joining the two Option variants would project an outer borrow of
// S and the inner reference it carries. Interpret the arms separately.
pub fn optional_shared(flag: bool, s: &S<'_>) -> u8 {
    let selected = if flag { Some(s) } else { None };
    match selected {
        Some(header) => *header.r,
        None => 9,
    }
}

#[verify::test]
pub fn optional_shared_test() {
    let s = S { r: &3 };
    assert!(optional_shared(true, &s) == 3);
    assert!(optional_shared(false, &s) == 9);
}

pub struct Names<'a> {
    pub names: Vec<&'a [u32]>,
    pub active: bool,
}

fn enabled(t: &Names<'_>) -> bool {
    t.active
}

// The field is on loan when the whole struct is borrowed again.
pub fn count_names(t: &Names<'_>) -> usize {
    let names = &t.names;
    if enabled(t) {
        names.len()
    } else {
        0
    }
}

// The same lifetime occurs on a reference and inside its referent.
// Joining an unexpanded Option with None must not split that region.
pub fn select_optional<'a>(flag: bool, input: Option<&'a S<'a>>) -> u8 {
    let selected = if flag { input } else { None };
    match selected {
        Some(s) => *s.r,
        None => 9,
    }
}

#[verify::test]
pub fn select_optional_test() {
    let s = S { r: &3 };
    assert!(select_optional(true, Some(&s)) == 3);
    assert!(select_optional(false, Some(&s)) == 9);
    assert!(select_optional(true, None) == 9);
    assert!(select_optional(false, None) == 9);
}
