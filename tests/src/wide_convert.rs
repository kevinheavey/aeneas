//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::num::TryFromIntError;

pub fn coordinate(start: u32, adjust: i64) -> Option<u64> {
    u64::try_from(i128::from(start) + i128::from(adjust)).ok()
}

pub fn narrow<T: TryFrom<i128, Error = TryFromIntError>>(x: i128) -> Option<T> {
    T::try_from(x).ok()
}

pub fn widen<T: From<u32>>(x: u32) -> T {
    x.into()
}

pub fn checked(x: i128) -> Option<u64> {
    narrow(x)
}

#[verify::test]
pub fn endpoints() {
    assert!(coordinate(0, -1).is_none());
    assert!(coordinate(u32::MAX, 1) == Some(4_294_967_296));
    assert!(widen::<i128>(u32::MAX) == 4_294_967_295);
    assert!(checked(-1).is_none());
    assert!(checked(0) == Some(0));
    assert!(checked(18_446_744_073_709_551_615) == Some(u64::MAX));
    assert!(checked(18_446_744_073_709_551_616).is_none());
}

#[test]
fn native_endpoints() {
    endpoints();
}
