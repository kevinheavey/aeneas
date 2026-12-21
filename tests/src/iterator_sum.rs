//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::iter::Sum;

pub fn total<I: Iterator, T: Sum<I::Item>>(input: I) -> T {
    input.sum()
}

pub fn population(words: &[u64]) -> usize {
    total(words.iter().map(|w| w.count_ones() as usize))
}

pub fn borrowed(bytes: &[u8]) -> u8 {
    bytes.iter().sum()
}

pub fn direct(bytes: &[u8]) -> u8 {
    u8::sum(bytes.iter())
}

pub fn signed(a: i8, b: i8, c: i8) -> i8 {
    [a, b, c].into_iter().sum()
}

#[verify::test]
pub fn reductions() {
    assert!(population(&[]) == 0);
    assert!(population(&[u64::MAX, 1, 0, 3]) == 67);
    assert!(borrowed(&[254, 0, 1]) == 255);
    assert!(direct(&[0, 127, 128]) == 255);
    assert!(signed(-100, -28, 127) == -1);
    let count: u16 = (2..5u16).sum();
    assert!(count == 9);
}

#[test]
fn rust_reductions() {
    reductions();
}
