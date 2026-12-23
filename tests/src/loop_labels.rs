//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins
//! With `--no-code-duplication`, Charon uses `loop`s as labels. They can be
//! inside an actual loop, or around it.
pub fn label_in_loop(xs: &[u32], ys: &[u32]) -> u32 {
    let mut s = 0u32;
    let mut i = 0;
    while i < xs.len() {
        let x = xs[i];
        i += 1;
        if matches!(ys.get(x as usize), Some(y) if *y > 3 && *y != x) {
            s = s.wrapping_add(1);
        } else {
            s ^= x;
        }
        s = s.wrapping_mul(3);
    }
    s
}

pub fn continue_from_label(xs: &[u32], a: bool, b: bool) -> Option<u32> {
    let mut s = 0u32;
    let mut i = 0;
    while i < xs.len() {
        let x = xs[i];
        i += 1;
        if (a && x == 1) || (b && x == 2) {
            continue;
        }
        if x == 7 && (a || b) {
            return None;
        }
        s = s.wrapping_add(x);
    }
    Some(s)
}

pub fn loop_in_label(xs: &[u32], a: Option<u32>, b: Option<u32>) -> u32 {
    let mut r = 0u32;
    if matches!((a, b), (Some(a), Some(b)) if a < b) {
        let mut i = 0;
        while i < xs.len() {
            if xs[i] == 9 {
                r = 3;
                break;
            }
            i += 1;
        }
    } else {
        r = 5;
    }
    r.wrapping_add(1)
}

pub fn nested(xs: &[u32], n: usize) -> Option<usize> {
    let mut i = 0;
    while i < n {
        let mut j = 0;
        while j < xs.len() {
            if xs[j] == 0 || (xs[j] == 1 && i == 3) {
                return Some(j);
            }
            j += 1;
        }
        i += 1;
    }
    None
}

/// The loop jumps to a label which is not otherwise needed
pub fn sum_checked(xs: Vec<Result<u32, u8>>, n: usize, h: Option<u32>) -> Result<u32, u8> {
    if n != xs.len() {
        return Err(1);
    }
    if n != if h.is_some() { 3 } else { 0 } {
        return Err(2);
    }
    let mut s = 0u32;
    for x in xs {
        let x = x?;
        s ^= x;
    }
    Ok(s)
}

/// Same, in another loop: the inner loop must not leave the outer one
pub fn count_blocks(xs: &[u32], n: u32) -> u32 {
    let mut count = 0;
    let mut i = 0;
    while i < n {
        i += 1;
        'block: {
            let Some(m) = xs.get(i as usize) else {
                break 'block;
            };
            for x in xs {
                if *x == *m {
                    break 'block;
                }
                if *x > 7 {
                    count |= 1;
                }
            }
            count ^= 2;
        }
        count ^= 4;
    }
    count
}

/// Indexing introduces temporaries, whose borrows must end in the iteration
pub fn total_len<'a, 'l>(files: &'a [&'l [u32]], n: usize) -> usize {
    let mut total = 0;
    let mut i = 0;
    while i < n {
        total ^= files[i].len();
        i += 1;
    }
    total
}

pub fn is_zero_one(x: u32) -> (bool, bool) {
    (x == 0, x == 1)
}

/// One of the branches evaluates to a variable, while we match on a pair
pub fn select_pair(known: Option<(bool, bool)>, xs: &[u32], i: usize) -> bool {
    let (zero, one) = match known {
        Some(pair) => pair,
        None => is_zero_one(xs[i]),
    };
    zero && !one
}

pub struct Table<'l> {
    pub values: &'l [u64],
}

/// Without a loop, those borrows must not end in only one of the branches
pub fn same_value(files: &[&Table<'_>], file: usize, i: usize, value: u64, strict: bool) -> bool {
    let previous = &files[file].values[i];
    *previous != 1 && *previous == value && !(strict && value == 0)
}
