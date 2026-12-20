//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn advance(base: u64, displacement: i32) -> u64 {
    base.wrapping_add_signed(i64::from(displacement))
}

#[verify::test]
pub fn check() {
    assert!(advance(0, -1) == u64::MAX);
    assert!(advance(u64::MAX, 1) == 0);
    assert!(advance(2_147_483_648, i32::MIN) == 0);
    assert!(1u8.wrapping_add_signed(-2) == 255);
    assert!(0u16.wrapping_add_signed(i16::MIN) == 32_768);
    assert!(u32::MAX.wrapping_add_signed(1) == 0);
    assert!(0u64.wrapping_add_signed(i64::MIN) == 9_223_372_036_854_775_808);
    assert!(0u128.wrapping_add_signed(-1) == u128::MAX);
    assert!(4usize.wrapping_add_signed(-4) == 0);
}

#[test]
fn native() {
    check();
}
