//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//@ charon-args=--include=core::iter::adapters::filter_map::FilterMap
//@ charon-args=--include=core::iter::adapters::filter_map::*::fold
//@ charon-args=--include=core::iter::adapters::filter_map::filter_map_fold
#![feature(register_tool)]
#![register_tool(verify)]

pub fn last<I: Iterator>(items: I) -> Option<I::Item> {
    items.last()
}

pub fn rightmost(xs: &[u8]) -> Option<&u8> {
    xs.iter().filter_map(|x| (*x < 5).then_some(x)).last()
}

// Rust's default last calls the adapter's specialized fold.
pub fn folded(xs: &[u8]) -> Option<u8> {
    xs.iter()
        .filter_map(|x| (*x < 5).then_some(*x))
        .fold(None, |_, x| Some(x))
}

#[verify::test]
pub fn filtered() {
    let xs = [2u8, 7, 3, 6];
    assert!(rightmost(&xs).copied() == Some(3));
    assert!(rightmost(&[9, 5]).is_none());
    assert!(rightmost(&[]).is_none());
    assert!(folded(&xs) == rightmost(&xs).copied());
    assert!(folded(&[9, 5]).is_none());
    let mut it = xs.iter();
    assert!(it.next().copied() == Some(2));
    assert!(last(it).copied() == Some(6));
}

#[verify::test]
pub fn remaining_slice() {
    let xs = [2u8, 7, 3, 6];
    let mut it = xs.iter();
    assert!(it.next().copied() == Some(2));
    assert!(it.rposition(|x| *x == 3) == Some(1));
    assert!(it.last().copied() == Some(7));

    let one = [4u8];
    let mut it = one.iter();
    assert!(it.next().is_some());
    assert!(it.last().is_none());
}

// A user iterator with a default fold can resume after its first None.
pub struct Gap(u8);

impl Iterator for Gap {
    type Item = u8;

    fn next(&mut self) -> Option<u8> {
        match self.0 {
            0 => {
                self.0 = 1;
                Some(2)
            }
            1 => {
                self.0 = 2;
                None
            }
            2 => {
                self.0 = 3;
                Some(7)
            }
            _ => None,
        }
    }
}

#[verify::test]
pub fn first_none() {
    assert!(last(Gap(0)) == Some(2));
    assert!(last(Gap(1)).is_none());
}

#[cfg(test)]
#[test]
fn native() {
    filtered();
    remaining_slice();
    first_none();
}
