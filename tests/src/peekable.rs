//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]
//! `Iterator::peekable`, and `&u32 & u32`.

#[verify::test]
pub fn peek_then_next() {
    let xs = [1_u32, 2];
    let mut it = xs.iter().peekable();
    // Peeking twice doesn't advance the iterator
    assert!(it.peek().copied().copied() == Some(1));
    assert!(it.peek().copied().copied() == Some(1));
    assert!(it.next().copied() == Some(1));
    assert!(it.next().copied() == Some(2));
    assert!(it.peek().is_none());
    assert!(it.next().is_none());
}

/// Not a fused iterator: yields 0, stops, then yields 1.
struct Gap(u32);

impl Iterator for Gap {
    type Item = u32;
    fn next(&mut self) -> Option<u32> {
        self.0 += 1;
        match self.0 {
            1 => Some(0),
            2 => None,
            _ => Some(1),
        }
    }
}

#[verify::test]
pub fn peeked_end() {
    let mut it = Gap(0).peekable();
    assert!(it.next() == Some(0));
    // The end is remembered until the next call to `next`
    assert!(it.peek().is_none());
    assert!(it.peek().is_none());
    assert!(it.next().is_none());
    assert!(it.next() == Some(1));
}

#[verify::test]
pub fn hints() {
    let mut it = [1_u32, 2].into_iter().peekable();
    assert!(it.size_hint() == (2, Some(2)));
    let _ = it.peek();
    assert!(it.size_hint() == (2, Some(2)));
    let _ = it.next();
    let _ = it.next();
    let _ = it.peek();
    assert!(it.size_hint() == (0, Some(0)));
}

/// Merge adjacent runs of flags.
pub fn runs(xs: &[u32], mask: u32) -> u32 {
    let mut it = xs.iter().peekable();
    let mut n = 0;
    while let Some(x) = it.next() {
        let flag = x & mask;
        match it.peek() {
            Some(y) if (*y & mask) == flag => {}
            _ => n += 1,
        }
    }
    n
}

#[verify::test]
pub fn count_runs() {
    assert!(runs(&[0, 2, 1, 3, 4], 1) == 3);
    assert!(runs(&[], 1) == 0);
}
