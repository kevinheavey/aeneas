//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

use std::num::{NonZeroI8, NonZeroU64};

pub fn read(x: Option<u64>) -> Option<u64> {
    let n = x.as_ref().copied()?;
    Some(NonZeroU64::new(n)?.get())
}

pub fn index(x: u64) -> Option<usize> {
    Some(usize::try_from(x).ok()?)
}

fn once(f: impl FnOnce(u64) -> u64, x: u64) -> u64 {
    f(x)
}

pub fn twice(f: impl Fn(u64) -> u64, x: u64) -> u64 {
    once(&f, once(&f, x))
}

pub fn sort(xs: &mut [u64]) {
    xs.sort_unstable();
}

// Keep the generic call opaque, since distinct records can compare equal.
pub fn sort_generic<T: Ord>(xs: &mut [T]) {
    xs.sort_unstable();
}

#[verify::test]
pub fn sort_numbers() {
    let mut xs = [7_u64, 1, 7, 0];
    sort(&mut xs);
    assert!(xs[0] == 0 && xs[1] == 1 && xs[2] == 7 && xs[3] == 7);
}

#[verify::test]
pub fn adapters() {
    assert!(read(None) == None);
    assert!(read(Some(0)) == None);
    assert!(read(Some(7)) == Some(7));
    assert!(read(Some(7)) != None);
    assert!(NonZeroI8::new(-1).unwrap().get() == -1);
    assert!(0_u64.trailing_zeros() == 64);
    assert!(8_u64.trailing_zeros() == 3);
    assert!(1_i8.trailing_zeros() == 0);
    assert!(index(17) == Some(17));
    let err: Result<u64, u64> = Err(5);
    assert!(err.ok() == None);
    let offset = 4;
    assert!(twice(|x| x + offset, 2) == 10);
}

#[cfg(test)]
mod tests {
    #[test]
    fn check_adapters() {
        super::adapters();
        super::sort_numbers();
    }
}
