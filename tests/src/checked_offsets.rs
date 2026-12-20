//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn reserve(start: u64, power: u32) -> Option<u64> {
    let align = 1_u64.checked_shl(power)?;
    start.checked_next_multiple_of(align)
}

#[verify::test]
pub fn check() {
    assert!(reserve(17, 4) == Some(32));
    assert!(reserve(u64::MAX, 0) == Some(u64::MAX));
    assert!(reserve(u64::MAX, 1).is_none());
    assert!(reserve(1, 63) == Some(0x8000_0000_0000_0000));
    assert!(reserve(0, 64).is_none());
    assert!(255_u8.checked_shl(1) == Some(254));
    assert!(1_u16.checked_shl(16).is_none());
    assert!(u32::MAX.checked_shl(31) == Some(2_147_483_648));
    assert!(u128::MAX.checked_shl(127) == Some(0x8000_0000_0000_0000_0000_0000_0000_0000));
    assert!(8_usize.checked_shl(2) == Some(32));
    assert!(1_i8.checked_shl(7) == Some(i8::MIN));
    assert!((-1_i16).checked_shl(2) == Some(-4));
    assert!(i32::MIN.checked_shl(1) == Some(0));
    assert!(i64::MIN.checked_shl(u32::MAX).is_none());
    assert!((-1_i128).checked_shl(127) == Some(i128::MIN));
    assert!((-4_isize).checked_shl(1) == Some(-8));
    assert!(0_u8.checked_next_multiple_of(0).is_none());
    assert!(255_u8.checked_next_multiple_of(3) == Some(255));
    assert!(251_u8.checked_next_multiple_of(6) == Some(252));
    assert!(255_u8.checked_next_multiple_of(2).is_none());
    assert!(0_u16.checked_next_multiple_of(9) == Some(0));
    assert!(1_u32.checked_next_multiple_of(u32::MAX) == Some(u32::MAX));
    assert!(u128::MAX.checked_next_multiple_of(2).is_none());
    assert!(11_usize.checked_next_multiple_of(5) == Some(15));
}

#[test]
fn native() {
    check();
}
