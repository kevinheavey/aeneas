//@ [!lean] skip
//! Vectors of mutable borrows: the caller gets the final contents of each
//! element back where it was borrowed from.
use std::mem;

pub fn pair<'a>(a: &'a mut [u8], b: &'a mut [u8]) -> Vec<&'a mut [u8]> {
    let mut out = Vec::new();
    out.push(a);
    out.push(b);
    out
}

pub fn first<'a>(a: &'a mut [u8], b: &'a mut [u8]) -> Vec<&'a mut [u8]> {
    let mut out = pair(a, b);
    let _ = out.pop();
    out
}

/// The slice left behind borrows from nothing.
pub fn keep<'a>(data: &'a mut [u8]) -> (&'a mut [u8], &'a mut [u8]) {
    let mut data = data;
    let old = mem::take(&mut data);
    (old, data)
}

pub struct Run<'b> {
    pub base: usize,
    pub bytes: &'b mut [u8],
}

/// Cut a buffer into pieces.
pub fn cut<'b>(mut rest: &'b mut [u8], sizes: &[usize]) -> Vec<Run<'b>> {
    let mut runs = Vec::new();
    let mut base = 0;
    for &size in sizes {
        let (bytes, tail) = mem::take(&mut rest).split_at_mut(size);
        runs.push(Run { base, bytes });
        rest = tail;
        base += size;
    }
    runs
}

#[inline(never)]
pub fn fill(run: Run<'_>) -> usize {
    if !run.bytes.is_empty() {
        run.bytes[0] = run.base as u8;
    }
    run.base
}

pub fn write(out: &mut [u8], sizes: &[usize]) -> usize {
    let mut sum = 0;
    for run in cut(out, sizes) {
        sum ^= fill(run);
    }
    sum
}
