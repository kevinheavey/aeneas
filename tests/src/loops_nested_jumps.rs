//@ [!lean] skip
//! Jumps which leave several loops at once: we lower them to a single exit per
//! loop, followed by a branching.
#![feature(register_tool)]
#![register_tool(verify)]

/// Continue an outer loop
pub fn outer_continue(xs: &[u32], ys: &[u32]) -> u32 {
    let mut n = 0u32;
    let mut i = 0usize;
    'outer: while i < xs.len() {
        let mut j = 0usize;
        while j < ys.len() {
            if ys[j] == xs[i] {
                i += 1;
                continue 'outer;
            }
            j += 1;
        }
        n = n.wrapping_add(1);
        i += 1;
    }
    n
}

/// Break to an outer loop
pub fn outer_break(m: u32, n: u32, limit: u32) -> u32 {
    let mut s = 0u32;
    let mut i = 0;
    'outer: while i < m {
        let mut j = 0;
        while j < n {
            if s == limit {
                break 'outer;
            }
            s += 1;
            j += 1;
        }
        i += 1;
    }
    s
}

/// A return, a break to and a continue of the outer loop, and a regular exit.
pub fn all_jumps(xs: &[u32], ys: &[u32]) -> u32 {
    let mut s = 0u32;
    let mut i = 0usize;
    'outer: while i < xs.len() {
        let mut j = 0usize;
        while j < ys.len() {
            let y = ys[j];
            if y == 0 {
                return 7;
            } else if y == 1 {
                break 'outer;
            } else if y == 2 {
                i += 1;
                continue 'outer;
            } else if y == 3 {
                break;
            }
            j += 1;
        }
        s = s.wrapping_add(1);
        i += 1;
    }
    s
}

/// Return a constant: we do not need to save the return value
pub fn return_none(xs: &[u32], ys: &[u32]) -> Option<usize> {
    let mut next = 0usize;
    let mut i = 0usize;
    while i < xs.len() {
        while next < ys.len() {
            if ys[next] >= xs[i] {
                break;
            }
            if ys[next] == 0 {
                return None;
            }
            next += 1;
        }
        i += 1;
    }
    Some(next)
}

/// Return a value computed in the inner loop
pub fn return_value(xs: &[u32], ys: &[u32]) -> Option<u32> {
    let mut i = 0usize;
    while i < xs.len() {
        let mut j = 0usize;
        while j < ys.len() {
            let sum = xs[i].checked_add(ys[j])?;
            if sum == 10 {
                return Some(sum);
            }
            j += 1;
        }
        i += 1;
    }
    None
}

/// Return a vector that we otherwise keep updating
pub fn return_vec(xs: &[u32], ys: &[u32]) -> Vec<u32> {
    let mut out = Vec::new();
    let mut i = 0usize;
    while i < xs.len() {
        let mut j = 0usize;
        while j < ys.len() {
            if xs[i] == ys[j] {
                return out;
            }
            j += 1;
        }
        out.push(xs[i]);
        i += 1;
    }
    out
}

fn push(out: &mut Vec<u32>, x: u32) {
    out.push(x);
}

/// Return the (unit) result of a call
pub fn return_unit(xs: &[u32], ys: &[u32], out: &mut Vec<u32>) {
    let mut i = 0usize;
    while i < xs.len() {
        let mut j = 0usize;
        while j < ys.len() {
            let y = ys[j];
            if xs[i] == y {
                return push(out, y);
            }
            j += 1;
        }
        i += 1;
    }
    out.push(0);
}

/// Three levels of loops
pub fn three_levels(m: u32, n: u32, k: u32) -> bool {
    let mut a = 0;
    'a: while a < m {
        let mut b = 0;
        while b < n {
            let mut c = 0;
            while c < k {
                if c == a && c == b {
                    return true;
                }
                if c > b {
                    a += 1;
                    continue 'a;
                }
                c += 1;
            }
            b += 1;
        }
        a += 1;
    }
    false
}

/// With iterators, and an early return with [?]
pub fn gaps(windows: &[(u32, u32)], cuts: &[(u32, u32)], len: u32) -> Option<Vec<u32>> {
    let mut out = Vec::with_capacity(windows.len());
    let mut next = 0usize;
    'windows: for window in windows.iter() {
        if window.1 > len {
            return None;
        }
        let mut previous = window.0;
        while let Some(&(start, count)) = cuts.get(next) {
            if start >= window.1 && window.1 < len {
                out.push(previous);
                continue 'windows;
            }
            let end = start.checked_add(count)?;
            if start < previous {
                return None;
            }
            previous = end;
            next += 1;
        }
        out.push(previous);
    }
    Some(out)
}

#[verify::test]
pub fn check() {
    assert!(outer_continue(&[1, 2, 3], &[2, 5]) == 2);
    assert!(outer_continue(&[], &[2]) == 0);
    assert!(outer_break(3, 4, 5) == 5);
    assert!(outer_break(3, 4, 50) == 12);
    assert!(all_jumps(&[1, 1], &[4, 0]) == 7);
    assert!(all_jumps(&[1, 1], &[4, 1]) == 0);
    assert!(all_jumps(&[1, 1], &[4, 2]) == 0);
    assert!(all_jumps(&[1, 1], &[4, 3, 0]) == 2);
    assert!(all_jumps(&[1, 1], &[4, 5]) == 2);
    assert!(return_none(&[5, 7], &[1, 6, 9]) == Some(2));
    assert!(return_none(&[5, 7], &[1, 0, 9]).is_none());
    assert!(return_value(&[1, 2], &[3, 8]) == Some(10));
    assert!(return_value(&[1, 2], &[3, 4]).is_none());
    assert!(return_value(&[1, 2], &[u32::MAX, 8]).is_none());
    let v = return_vec(&[4, 5, 6], &[6, 7]);
    assert!(v.len() == 2 && v[0] == 4 && v[1] == 5);
    assert!(return_vec(&[4, 5, 6], &[7]).len() == 3);
    let mut v = Vec::new();
    return_unit(&[4, 5], &[6, 5], &mut v);
    assert!(v.len() == 1 && v[0] == 5);
    return_unit(&[4, 5], &[6], &mut v);
    assert!(v.len() == 2 && v[1] == 0);
    assert!(three_levels(2, 2, 2));
    assert!(!three_levels(2, 0, 2));
    assert!(!three_levels(1, 1, 0));
    let v = gaps(&[(0, 4), (4, 9)], &[(1, 2), (6, 1)], 9).unwrap();
    assert!(v.len() == 2 && v[0] == 3 && v[1] == 7);
    assert!(gaps(&[(0, 4)], &[(1, u32::MAX)], 9).is_none());
    assert!(gaps(&[(0, 4)], &[(2, 1), (1, 1)], 9).is_none());
    assert!(gaps(&[(0, 10)], &[], 9).is_none());
}
