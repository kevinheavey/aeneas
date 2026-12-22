//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! Fields whose width comes from `size_of` through a trait constant.

pub trait Int: Copy {
    const SIZE: usize;
    fn low(self) -> u8;
}

impl Int for u16 {
    const SIZE: usize = size_of::<u16>();
    fn low(self) -> u8 {
        self as u8
    }
}

impl Int for i64 {
    const SIZE: usize = size_of::<i64>();
    fn low(self) -> u8 {
        self as u8
    }
}

/// The end of the field, if there is room for it.
pub fn end<T: Int>(at: usize, len: usize) -> Option<usize> {
    let end = at.checked_add(T::SIZE)?;
    if end <= len { Some(end) } else { None }
}

pub fn bits() -> usize {
    size_of::<u32>() * 8
}

#[verify::test]
pub fn check_ends() {
    assert!(end::<u16>(3, 5) == Some(5));
    assert!(end::<i64>(3, 5).is_none());
    assert!(bits() == 32);
}
