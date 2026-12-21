//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::iter::{empty, Empty};

pub fn fresh<T>() -> Empty<T> {
    empty::<T>().clone()
}

pub fn search<I: Iterator<Item = u8>>(mut items: I) -> (bool, Option<u8>) {
    let found = items.any(|v| v == 2);
    (found, items.next())
}

pub fn flags<I: Iterator<Item = u8>>(items: I) -> impl Iterator<Item = bool> {
    items.map(|v| v == 1)
}

pub fn joined<I: Iterator<Item = u8>>(items: I) -> impl Iterator<Item = u8> {
    items.chain(empty())
}

pub fn hint<I: Iterator>(items: &I) -> (usize, Option<usize>) {
    items.size_hint()
}

#[verify::test]
pub fn exhausted() {
    let mut xs = fresh::<u8>();
    assert!(hint(&xs) == (0, Some(0)));
    assert!(xs.next().is_none());
    assert!(xs.next().is_none());
    assert!(search(xs) == (false, None));
    assert!(flags(fresh()).next().is_none());
}

#[verify::test]
pub fn defaults() {
    assert!(search(joined(0..5)) == (true, Some(3)));
    assert!(search(0..2) == (false, None));
    let mut values = flags(0..2);
    assert!(values.next() == Some(false));
    assert!(values.next() == Some(true));
    assert!(values.next().is_none());
}

#[verify::test]
pub fn bounds() {
    let mut items = (0..1usize).chain(7..9);
    assert!(hint(&items) == (3, Some(3)));
    assert!(items.next() == Some(0));
    assert!(items.next() == Some(7));
    assert!(hint(&items) == (1, Some(1)));
    let huge = (0..usize::MAX).chain(0..1);
    assert!(hint(&huge) == (usize::MAX, None));
}

#[test]
fn rust_defaults() {
    bounds();
    exhausted();
    defaults();
}
