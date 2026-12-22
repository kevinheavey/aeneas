//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]
//! Branches which leave a shared loan on one side and a mutable loan on the
//! other side for the same value.

fn set(x: &mut u8, v: u8) {
    *x = v;
}

/// The read before the branch still has a shared loan when there is no write.
pub fn write_in_one_branch(bytes: &mut [u8], at: usize, write: bool) {
    let value = bytes[at];
    if write {
        bytes[0] = 1;
    }
    bytes[1] = value;
}

pub fn write_in_other_branch(bytes: &mut [u8], at: usize, a: bool, b: bool) {
    let value = bytes[at];
    if a {
        bytes[0] = bytes[1];
    } else if b {
        set(&mut bytes[0], 2);
    } else {
        let _ = bytes[1];
    }
    bytes[1] = value;
}

/// The shared borrow is used after the branch.
pub fn keep_shared(x: &mut u8, y: &mut u8, left: bool) -> u8 {
    let r: &u8 = if left {
        &*x
    } else {
        set(x, 7);
        &*y
    };
    let value = *r;
    set(x, 9);
    value
}

/// The mutable borrow is used after the branch.
pub fn keep_mut(x: &mut u8, y: &mut u8, left: bool) -> u8 {
    let mut value = 0;
    let r: &mut u8 = if left {
        let s = &*x;
        value = *s;
        &mut *y
    } else {
        &mut *x
    };
    *r = 5;
    value
}

#[verify::test]
pub fn check_branches() {
    let mut a = [10, 11, 12];
    write_in_one_branch(&mut a, 2, true);
    assert!(a[0] == 1 && a[1] == 12);
    write_in_one_branch(&mut a, 0, false);
    assert!(a[0] == 1 && a[1] == 1);
    let mut b = [10, 11, 12];
    write_in_other_branch(&mut b, 2, true, false);
    assert!(b[0] == 11 && b[1] == 12);
    write_in_other_branch(&mut b, 2, false, true);
    assert!(b[0] == 2 && b[1] == 12);
    write_in_other_branch(&mut b, 0, false, false);
    assert!(b[0] == 2 && b[1] == 2);
}

#[verify::test]
pub fn check_live_borrows() {
    let (mut x, mut y) = (3, 4);
    assert!(keep_shared(&mut x, &mut y, true) == 3);
    assert!(x == 9 && y == 4);
    assert!(keep_shared(&mut x, &mut y, false) == 4);
    assert!(x == 9 && y == 4);
    let (mut x, mut y) = (3, 4);
    assert!(keep_mut(&mut x, &mut y, true) == 3);
    assert!(x == 3 && y == 5);
    assert!(keep_mut(&mut x, &mut y, false) == 0);
    assert!(x == 5 && y == 5);
}
