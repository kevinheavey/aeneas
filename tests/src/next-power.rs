//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn round(n: u64) -> u64 {
    n.next_power_of_two()
}

pub fn safe_round(n: u8) -> Option<u8> {
    n.checked_next_power_of_two()
}

#[verify::test]
pub fn checks() {
    assert!(round(0) == 1);
    assert!(round(1) == 1);
    assert!(round(2) == 2);
    assert!(round(513) == 1024);
    assert!(round(1 << 63) == 1 << 63);
    assert!(31u16.next_power_of_two() == 32);
    assert!(65537u32.checked_next_power_of_two().unwrap() == 131072);
    assert!(u128::MAX.checked_next_power_of_two().is_none());
    assert!(1023usize.next_power_of_two() == 1024);
    assert!(safe_round(0).unwrap() == 1);
    assert!(safe_round(127).unwrap() == 128);
    assert!(safe_round(128).unwrap() == 128);
    assert!(safe_round(129).is_none());
}
