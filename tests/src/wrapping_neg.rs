//@ [!lean] skip
//@ charon-args=--rustc-arg=-Coverflow-checks=no
#![feature(register_tool)]
#![register_tool(verify)]
//! Without overflow checks, negating the minimum gives the minimum.

pub fn neg(x: i64) -> i64 {
    -x
}

/// The shape of a sign bit applied to a magnitude.
pub fn signed(negative: bool, magnitude: u32) -> i64 {
    if negative {
        -i64::from(magnitude)
    } else {
        i64::from(magnitude)
    }
}

#[verify::test]
pub fn check_neg() {
    assert!(neg(5) == -5);
    assert!(neg(-5) == 5);
    assert!(neg(0) == 0);
    assert!(neg(i64::MIN) == i64::MIN);
    assert!(neg(i64::MAX) == i64::MIN + 1);
    assert!(signed(true, u32::MAX) == -4294967295);
}
