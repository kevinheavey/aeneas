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

pub fn magnitude<T: TryFrom<u64, Error = TryFromIntError>>(x: u64) -> Option<T> {
    T::try_from(x).ok()
}

pub fn positive(x: u64) -> Option<i64> {
    magnitude(x)
}

pub fn displacement(to: u64, from: u64) -> Option<i32> {
    i32::try_from(i128::from(to) - i128::from(from)).ok()
}

#[verify::test]
pub fn endpoints() {
    assert!(positive(0) == Some(0));
    assert!(i64::try_from(9_223_372_036_854_775_807u64).ok() == Some(i64::MAX));
    assert!(positive(9_223_372_036_854_775_808).is_none());
    assert!(positive(u64::MAX).is_none());
    assert!(coordinate(0, -1).is_none());
    assert!(coordinate(u32::MAX, 1) == Some(4_294_967_296));
    assert!(displacement(0, 2_147_483_648) == Some(i32::MIN));
    assert!(displacement(0, 2_147_483_649).is_none());
    assert!(displacement(u64::MAX, 18_446_744_071_562_067_968) == Some(i32::MAX));
    assert!(displacement(2_147_483_648, 0).is_none());
    assert!(displacement(0, u64::MAX).is_none());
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
