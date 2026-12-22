//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! Remainders by a nonzero integer, and powers of two.
use std::num::{NonZeroU16, NonZeroU32, NonZeroUsize};

pub fn residue(page: u32, size: NonZeroU32) -> u32 {
    if size.is_power_of_two() { page & (size.get() - 1) } else { page % size }
}

pub fn slot(hash: usize, count: NonZeroUsize) -> usize {
    hash % count
}

#[verify::test]
pub fn check_residues() {
    assert!(residue(1030, NonZeroU32::new(512).unwrap()) == 6);
    assert!(residue(1030, NonZeroU32::new(500).unwrap()) == 30);
    assert!(slot(17, NonZeroUsize::new(5).unwrap()) == 2);
    assert!(NonZeroU16::new(64).unwrap().is_power_of_two());
}
