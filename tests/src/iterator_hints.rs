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

pub fn slice(xs: &[u8]) -> (usize, Option<usize>) {
    generic_hint(&xs.iter())
}

pub fn chunks(xs: &[u8], width: usize) -> (usize, Option<usize>) {
    generic_hint(&xs.chunks(width))
}

pub fn windows(xs: &[u8], width: usize) -> (usize, Option<usize>) {
    generic_hint(&xs.windows(width))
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

#[verify::test]
pub fn slices() {
    let xs = [1u8, 2, 3, 4, 5];
    assert!(slice(&xs) == (5, Some(5)));
    assert!(slice(&[]) == (0, Some(0)));
    let mut iter = xs.iter();
    iter.next();
    iter.next_back();
    assert!(iter.size_hint() == (3, Some(3)));
    assert!(chunks(&xs, 2) == (3, Some(3)));
    assert!(chunks(&xs, 5) == (1, Some(1)));
    assert!(chunks(&xs, 9) == (1, Some(1)));
    assert!(chunks(&[], 2) == (0, Some(0)));
    assert!(windows(&xs, 2) == (4, Some(4)));
    assert!(windows(&xs, 5) == (1, Some(1)));
    assert!(windows(&xs, 6) == (0, Some(0)));
    let mut windows = xs.windows(4);
    windows.next();
    windows.next();
    assert!(windows.next().is_none());
    assert!(windows.size_hint() == (0, Some(0)));
}

#[verify::test]
pub fn exact_chunks_and_bytes() {
    let xs = [1u8, 2, 3, 4, 5];
    let mut chunks = xs.chunks_exact(2);
    assert!(chunks.size_hint() == (2, Some(2)));
    chunks.next();
    assert!(chunks.size_hint() == (1, Some(1)));
    assert!(xs.chunks_exact(6).size_hint() == (0, Some(0)));
    let mut bytes = "abc".bytes();
    assert!(bytes.size_hint() == (3, Some(3)));
    bytes.next();
    assert!(bytes.size_hint() == (2, Some(2)));
}

#[verify::test]
pub fn adapters() {
    let xs = [1u8, 2, 3, 4, 5];
    assert!(generic_hint(&xs.iter().copied()) == (5, Some(5)));
    assert!(generic_hint(&xs.iter().rev()) == (5, Some(5)));
    assert!(generic_hint(&xs.iter().filter(|x| **x > 2)) == (0, Some(5)));
    assert!(generic_hint(&xs.iter().filter_map(|x| if *x > 2 { Some(*x) } else { None })) == (0, Some(5)));
    let mut start = xs.iter().take_while(|x| **x < 2);
    assert!(start.size_hint() == (0, Some(5)));
    start.next();
    assert!(start.size_hint() == (0, Some(4)));
    assert!(start.next().is_none());
    assert!(start.size_hint() == (0, Some(0)));
    let mut one = std::iter::once(7u8);
    assert!(one.size_hint() == (1, Some(1)));
    one.next();
    assert!(one.size_hint() == (0, Some(0)));
}

#[test]
fn rust_hints() {
    exact_chunks_and_bytes();
    adapters();
    limits();
    rest();
    slices();
}
