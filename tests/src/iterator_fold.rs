//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn accumulate<T: Iterator<Item = u8>>(it: T, start: u32) -> u32 {
    it.fold(start, |acc, digit| {
        acc.wrapping_mul(10).wrapping_add(u32::from(digit))
    })
}

pub fn suffix(xs: &[u8]) -> u32 {
    let mut it = xs.iter();
    it.next();
    it.fold(0_u32, |acc, &byte| {
        acc.wrapping_mul(10).wrapping_add(u32::from(byte))
    })
}

pub fn weighted(xs: &[u8]) -> u32 {
    let mut index = 0_u32;
    xs.iter().fold(0_u32, move |acc, &byte| {
        index = index.wrapping_add(1);
        acc.wrapping_add(index.wrapping_mul(u32::from(byte)))
    })
}

#[verify::test]
pub fn check() {
    assert!(suffix(&[]) == 0);
    assert!(suffix(&[5]) == 0);
    assert!(suffix(&[5, 1, 2, 3]) == 123);
    assert!(weighted(&[]) == 0);
    assert!(weighted(&[3, 7, 5]) == 32);
    assert!(accumulate(0..0, 9) == 9);
    assert!(accumulate(1..4, 9) == 9123);
}

#[test]
fn native() {
    check();
}
