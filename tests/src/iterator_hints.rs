//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn range_hint(start: usize, end: usize) -> (usize, Option<usize>) {
    (start..end).size_hint()
}

pub fn generic_hint<I: Iterator>(xs: &I) -> (usize, Option<usize>) {
    xs.size_hint()
}

pub fn capped<I: Iterator>(xs: I, bound: usize) -> impl Iterator<Item = usize> {
    xs.enumerate().take(bound).map(|(i, _)| i)
}

pub fn prefix(length: usize, bound: usize) -> (usize, Option<usize>) {
    generic_hint(&capped(0..length, bound))
}

pub fn vector(xs: Vec<u8>) -> (usize, Option<usize>) {
    xs.into_iter().size_hint()
}

pub struct Unknown;

impl Iterator for Unknown {
    type Item = u8;

    fn next(&mut self) -> Option<Self::Item> {
        None
    }
}

#[verify::test]
pub fn limits() {
    assert!(range_hint(9, 3) == (0, Some(0)));
    assert!(range_hint(0, usize::MAX) == (usize::MAX, Some(usize::MAX)));
    assert!(prefix(usize::MAX, 3) == (3, Some(3)));
    assert!(prefix(0, usize::MAX) == (0, Some(0)));
    assert!(prefix(3, 5) == (3, Some(3)));
    let mut values = Vec::new();
    values.push(5);
    values.push(8);
    values.push(2);
    assert!(vector(values) == (3, Some(3)));
    assert!(generic_hint(&Unknown) == (0, None));
    assert!(generic_hint(&capped(Unknown, 4)) == (0, Some(4)));
}

#[verify::test]
pub fn rest() {
    let mut iter = capped(3..8usize, 2);
    assert!(iter.size_hint() == (2, Some(2)));
    assert!(iter.next() == Some(0));
    assert!(iter.size_hint() == (1, Some(1)));
    assert!(iter.next() == Some(1));
    assert!(iter.size_hint() == (0, Some(0)));
    assert!(iter.next().is_none());
}

#[test]
fn rust_hints() {
    limits();
    rest();
}
