//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! `unsigned_abs` never overflows, including for the minimum.

#[verify::test]
pub fn extremes() {
    assert!(i8::MIN.unsigned_abs() == 1 << 7);
    assert!(i16::MIN.unsigned_abs() == 1 << 15);
    assert!(i32::MIN.unsigned_abs() == 1 << 31);
    assert!(i64::MIN.unsigned_abs() == 1 << 63);
    assert!(i128::MIN.unsigned_abs() == 1 << 127);
    assert!(i32::MAX.unsigned_abs() == 0x7fff_ffff);
}

#[verify::test]
pub fn small() {
    assert!((-5_i32).unsigned_abs() == 5);
    assert!(5_i32.unsigned_abs() == 5);
    assert!(0_i32.unsigned_abs() == 0);
    assert!((-7_isize).unsigned_abs() == 7);
}
