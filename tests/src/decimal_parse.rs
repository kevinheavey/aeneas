//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::num::{IntErrorKind, ParseIntError};
use std::str::FromStr;

pub fn decimal(s: &str) -> Result<i64, ParseIntError> {
    s.parse()
}

pub fn via_trait<T: FromStr<Err = ParseIntError>>(s: &str) -> Result<T, ParseIntError> {
    T::from_str(s)
}

pub fn kind(s: &str) -> u8 {
    match decimal(s) {
        Ok(_) => 0,
        Err(e) => match e.kind() {
            IntErrorKind::Empty => 1,
            IntErrorKind::InvalidDigit => 2,
            IntErrorKind::PosOverflow => 3,
            IntErrorKind::NegOverflow => 4,
            _ => 5,
        },
    }
}

#[verify::test]
pub fn signs() {
    assert!(matches!(decimal("-9223372036854775808"), Ok(i64::MIN)));
    assert!(matches!(decimal("+9223372036854775807"), Ok(i64::MAX)));
    assert!(matches!(decimal("-000"), Ok(0)));
    assert!(matches!(decimal("000000000000000000000001"), Ok(1)));
    assert!(kind("") == 1);
    assert!(kind("-") == 2);
    assert!(kind("+") == 2);
    assert!(kind("+-1") == 2);
    assert!(kind(" 0") == 2);
    assert!(kind("１") == 2);
    assert!(kind("9223372036854775808") == 3);
    assert!(kind("-9223372036854775809") == 4);
    assert!(kind("-9223372036854775809x") == 4);
    assert!(kind("-922337203685477581x") == 2);
}

#[verify::test]
pub fn widths() {
    assert!(matches!(via_trait::<i8>("-128"), Ok(i8::MIN)));
    assert!(matches!(i16::from_str("-32769"), Err(_)));
    assert!(matches!("-2147483648".parse::<i32>(), Ok(i32::MIN)));
    assert!(matches!("+12".parse::<i128>(), Ok(12)));
    assert!(matches!("-123".parse::<isize>(), Ok(-123)));
    assert!(matches!("+255".parse::<u8>(), Ok(u8::MAX)));
    assert!(matches!(via_trait::<u16>("65536"), Err(_)));
    assert!(matches!("-0".parse::<u32>(), Err(_)));
    assert!(matches!(
        "18446744073709551615".parse::<u64>(),
        Ok(u64::MAX)
    ));
    assert!(matches!(u128::from_str("0100"), Ok(100)));
    assert!(matches!("+042".parse::<usize>(), Ok(42)));
}

#[test]
fn native() {
    signs();
    widths();
}
