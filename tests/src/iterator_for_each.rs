//@ [!lean] skip
//! We inline the calls to [Iterator::for_each] with a closure
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Log {
    pub rows: Vec<(u64, u64)>,
}

impl Log {
    pub fn put(&mut self, at: u64, x: u64) {
        self.rows.push((at, x));
    }
}

/// Update a local variable
pub fn xor(xs: &[u64]) -> u64 {
    let mut n = 0u64;
    xs.iter().for_each(|x| n ^= *x);
    n
}

/// Update the content of a mutable reference
pub fn extend(out: &mut Vec<u64>, xs: &[u64], mask: u64) {
    xs.iter().for_each(|x| out.push(*x ^ mask));
}

/// The closure borrows another closure, which already contains a mutable borrow
pub fn nested(log: &mut Log, base: u64, xs: &[u64], ys: &[u64]) {
    let mut put = |at: u64, x: &u64| log.put(base ^ at, *x);
    xs.iter().for_each(|x| put(0, x));
    ys.iter().for_each(|x| put(1, x));
}

/// The same with loops
pub fn nested_loop(log: &mut Log, base: u64, xs: &[u64], ys: &[u64]) {
    let mut put = |at: u64, x: &u64| log.put(base ^ at, *x);
    for x in xs.iter() {
        put(0, x);
    }
    for x in ys.iter() {
        put(1, x);
    }
}

/// With iterator adapters, and patterns in the parameters of the closure
pub fn adapters(log: &mut Log, xs: &[u64], ys: &[u64]) {
    let mut put = |at: usize, x: u64| log.put(at as u64, x);
    xs.iter().enumerate().for_each(|(i, x)| put(i, *x));
    xs.iter().zip(ys.iter()).for_each(|(&x, &y)| put(9, x ^ y));
}

/// Early returns inside of the closure
pub fn early_return(out: &mut Vec<u64>, xs: &[u64]) {
    xs.iter().for_each(|&x| {
        if x == 0 {
            return;
        }
        let mut i = 0;
        while i < x {
            if i == 3 {
                return;
            }
            i += 1;
        }
        out.push(i);
    });
}

/// Nested calls to [for_each]
pub fn twice(out: &mut Vec<u64>, xs: &[u64], ys: &[u64]) {
    xs.iter()
        .for_each(|x| ys.iter().for_each(|y| out.push(*x ^ *y)));
}

/// The closure owns its state
pub fn owned(xs: &[u64], mut n: u64) -> u64 {
    let mut last = 0;
    xs.iter().for_each(|x| {
        n ^= *x;
        last = n;
    });
    let mut m = n;
    xs.iter().for_each(move |x| m ^= *x);
    last ^ m
}

/// Write to a slice
pub fn fill(out: &mut [u64], xs: &[u64]) {
    xs.iter().enumerate().for_each(|(i, x)| out[i] = *x);
}

/// A generic function, over a range
pub fn repeat<T: Copy>(out: &mut Vec<T>, x: T, n: usize) {
    (0..n).for_each(|_| out.push(x));
}

#[verify::test]
pub fn check() {
    assert!(xor(&[1, 2, 7]) == 4);
    let mut v = Vec::new();
    extend(&mut v, &[1, 2], 1);
    assert!(v.len() == 2 && v[0] == 0 && v[1] == 3);
    let mut log = Log { rows: Vec::new() };
    nested(&mut log, 4, &[10, 11], &[12]);
    assert!(log.rows.len() == 3);
    assert!(log.rows[1].0 == 4 && log.rows[1].1 == 11);
    assert!(log.rows[2].0 == 5 && log.rows[2].1 == 12);
    let mut log = Log { rows: Vec::new() };
    nested_loop(&mut log, 4, &[10, 11], &[12]);
    assert!(log.rows.len() == 3 && log.rows[2].0 == 5);
    let mut log = Log { rows: Vec::new() };
    adapters(&mut log, &[5, 6], &[7]);
    assert!(log.rows.len() == 3);
    assert!(log.rows[1].0 == 1 && log.rows[1].1 == 6);
    assert!(log.rows[2].0 == 9 && log.rows[2].1 == 2);
    let mut v = Vec::new();
    early_return(&mut v, &[2, 0, 9, 1]);
    assert!(v.len() == 2 && v[0] == 2 && v[1] == 1);
    let mut v = Vec::new();
    twice(&mut v, &[1, 2], &[4, 8]);
    assert!(v.len() == 4 && v[1] == 9 && v[2] == 6);
    assert!(owned(&[1, 2], 4) == 0);
    let mut a = [0u64; 3];
    fill(&mut a, &[7, 8]);
    assert!(a[0] == 7 && a[1] == 8 && a[2] == 0);
    let mut v = Vec::new();
    repeat(&mut v, 5u8, 3);
    assert!(v.len() == 3 && v[2] == 5);
}
