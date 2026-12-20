//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn branch(pc: u64, offset: i32) -> Option<u64> {
    pc.checked_add_signed(offset.into())
}

#[verify::test]
pub fn check() {
    assert!(branch(0, -1).is_none());
    assert!(branch(u64::MAX, 1).is_none());
    assert!(matches!(branch(1 << 31, i32::MIN), Some(0)));
    assert!(matches!(branch(1, -1), Some(0)));
    assert!(matches!(branch(17, 25), Some(42)));
    assert!(matches!(128_u8.checked_add_signed(i8::MIN), Some(0)));
    assert!(127_u8.checked_add_signed(i8::MIN).is_none());
    assert!(matches!(0_u16.checked_add_signed(0), Some(0)));
    assert!(matches!(
        u32::MAX.checked_add_signed(-5),
        Some(4_294_967_290)
    ));
    assert!(u128::MAX.checked_add_signed(1).is_none());
    assert!(matches!(3_usize.checked_add_signed(-2), Some(1)));
}

#[test]
fn native() {
    check();
}
