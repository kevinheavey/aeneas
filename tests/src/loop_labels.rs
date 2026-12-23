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
