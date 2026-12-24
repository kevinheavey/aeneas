//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]
use std::cell::LazyCell;

/// The closure runs at the first read, if there is one.
pub fn count_large(xs: &[u32], limit: u32) -> usize {
    let len = LazyCell::new(|| xs.len() + 1);
    let mut total = 0;
    for x in xs {
        if *x > limit {
            total += *len;
        }
    }
    total
}
/// The closure would panic, but nothing reads the cell.
pub fn unread(x: u32) -> u32 {
    let first = LazyCell::new(|| 1 / x);
    if x == 0 { 7 } else { *first }
}

#[verify::test]
pub fn reads() {
    let xs = [1, 5, 9];
    assert!(count_large(&xs, 4) == 8);
    assert!(count_large(&xs, 9) == 0);
    assert!(unread(0) == 7 && unread(1) == 1);
}
