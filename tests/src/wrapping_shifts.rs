//@ [!lean] skip
//@ charon-args=--rustc-arg=-Coverflow-checks=no
#![feature(register_tool)]
#![register_tool(verify)]

pub fn left(x: u64, count: u64) -> u64 {
    x << count
}

pub fn right(x: i64, count: i8) -> i64 {
    x >> count
}

#[verify::test]
pub fn check_shifts() {
    // Both counts have the same low six bits as 1.
    assert!(left(1, 0x1_0000_0041) == 2);
    assert!(right(-8, -63) == -4);
}
