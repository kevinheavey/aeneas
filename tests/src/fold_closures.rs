//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! [Iterator::fold] and [Iterator::position] with closures that change something

pub struct State {
    pub seen: u32,
    pub last: usize,
}

pub fn fold_count(xs: &[u32], n: &mut u32) -> u32 {
    xs.iter().fold(7, |a, x| {
        *n ^= 1;
        a ^ *x
    })
}

/// The closure writes to the elements
pub fn fold_writes(xs: &mut [u32]) -> u32 {
    xs.iter_mut().fold(0, |a, x| {
        let old = *x;
        *x ^= a;
        old
    })
}

pub fn fold_pair(xs: &[u32], s: &mut State) -> (u32, usize) {
    xs.iter().enumerate().fold((1, 0), |(a, k), (i, x)| {
        if *x > 3 {
            s.last = i;
            return (a ^ *x, i);
        }
        s.seen ^= *x;
        (a, k)
    })
}

pub fn fold_vec(xs: &[u32], n: &mut u32) -> Vec<u32> {
    xs.iter().fold(Vec::new(), |mut v, x| {
        *n ^= *x;
        v.push(*n);
        v
    })
}

pub fn position(xs: &[u32], n: &mut u32) -> Option<usize> {
    xs.iter().position(|x| {
        *n ^= 1;
        *x > 3
    })
}

/// Several ways out of the closure
pub fn position_returns(xs: &[u32], s: &mut State) -> Option<usize> {
    let found = xs.iter().position(|x| {
        if *x == 2 {
            s.seen ^= 8;
            return true;
        }
        if *x == 1 {
            return false;
        }
        s.last = *x as usize;
        s.seen & 1 == 1 && *x > 4
    });
    s.seen ^= 16;
    found
}

/// The search goes on after the first item
pub fn position_twice(xs: &[u32], n: &mut u32) -> (Option<usize>, Option<usize>) {
    let mut it = xs.iter();
    let a = it.position(|x| {
        *n ^= 1;
        *x > 3
    });
    let b = it.position(|x| {
        *n ^= 2;
        *x < 3
    });
    (a, b)
}

pub fn position_writes(xs: &mut [u32], v: u32) -> Option<usize> {
    xs.iter_mut().position(|x| {
        let old = *x;
        *x = v;
        old == v
    })
}
