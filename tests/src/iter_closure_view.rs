//@ [!lean] skip
//! Loops over an iterator which contains a closure capturing a borrowed
//! structure. The type of the closure has two regions: they are equal when we
//! create the iterator, but not when we get it back from [next].
#![feature(register_tool)]
#![register_tool(verify)]

#[derive(Clone, Copy)]
pub struct Span {
    pub start: usize,
    pub end: usize,
}

#[derive(Clone, Copy)]
pub struct View<'a> {
    pub starts: &'a [usize],
    pub ends: &'a [usize],
}

impl<'a> View<'a> {
    pub fn iter(self) -> impl Iterator<Item = Span> + 'a {
        (0..self.starts.len()).map(move |i| Span {
            start: self.starts[i],
            end: self.ends[i],
        })
    }
}

pub fn sum(view: View<'_>) -> usize {
    let mut total = 0usize;
    for span in view.iter() {
        total = total.wrapping_add(span.end);
    }
    total
}

/// With an early return
pub fn sorted(view: View<'_>) -> bool {
    let mut at = 0usize;
    for span in view.iter() {
        if span.start < at || span.end < span.start {
            return false;
        }
        at = span.end;
    }
    true
}

/// Update a mutable slice in the loop
pub fn copy(view: View<'_>, input: &[u8], output: &mut [u8]) {
    for span in view.iter() {
        output[span.start..span.end].copy_from_slice(&input[span.start..span.end]);
    }
}

#[verify::test]
pub fn check() {
    let view = View {
        starts: &[0, 3],
        ends: &[2, 4],
    };
    assert!(sum(view) == 6);
    assert!(sorted(view));
    assert!(!sorted(View {
        starts: &[0, 1],
        ends: &[2, 4],
    }));
    let mut output = [0u8; 5];
    copy(view, &[1, 2, 3, 4, 5], &mut output);
    assert!(output[0] == 1 && output[1] == 2 && output[2] == 0);
    assert!(output[3] == 4 && output[4] == 0);
}
