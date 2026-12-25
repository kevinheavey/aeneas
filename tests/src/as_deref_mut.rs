//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! `as_deref_mut` on an option which holds a mutable borrow

fn put(out: Option<&mut Vec<u32>>, x: u32) {
    if let Some(out) = out {
        out.push(x);
    }
}

pub fn twice(mut out: Option<&mut Vec<u32>>, x: u32) {
    put(out.as_deref_mut(), x);
    put(out.as_deref_mut(), 2);
}

pub fn all(mut out: Option<&mut Vec<u32>>, xs: &[u32]) -> u32 {
    let mut n = 0u32;
    for &x in xs {
        if let Some(out) = out.as_deref_mut() {
            out.push(x);
            n ^= x;
        }
    }
    n
}

/// The option may change afterwards
pub fn stop(rows: &mut [u32]) {
    let mut rest = Some(rows);
    if let Some(rows) = rest.as_deref_mut() {
        rows[0] = 1;
    }
    rest = None;
    if let Some(rows) = rest.as_deref_mut() {
        rows[0] = 2;
    }
}
