//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! Operators of `core::num::Wrapping`, which wrap in every build.
use std::num::Wrapping;

pub struct Pc(Wrapping<u64>);

impl Pc {
    pub fn at(address: u64, bias: u64) -> Self {
        Self(Wrapping(address) + Wrapping(bias))
    }
    pub fn pages(self, target: u64) -> u64 {
        let mask = Wrapping(!0xfff);
        ((Wrapping(target) & mask) - (self.0 & mask)).0
    }
}

pub fn mix(x: u32, y: u32) -> u32 {
    ((Wrapping(x) * Wrapping(y)) ^ (Wrapping(x) | Wrapping(y))).0
}

#[verify::test]
pub fn check_wrapping() {
    assert!(Pc::at(u64::MAX, 2).pages(0x2001) == 0x2000);
    assert!(Pc::at(0x3000, 0).pages(0x1fff) == 0u64.wrapping_sub(0x2000));
    assert!(mix(u32::MAX, 2) == 1);
}
