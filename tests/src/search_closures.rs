//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! `any`, `all`, `find` and `find_map` with closures that change what they capture

pub fn any(xs: &[u32], seen: &mut u32) -> bool {
    xs.iter().any(|&x| {
        *seen += 1;
        x > 5
    })
}

pub fn all(xs: &[u32], small: &mut Vec<u32>) -> bool {
    xs.iter().all(|&x| {
        if x > 5 {
            return false;
        }
        small.push(x);
        true
    })
}

pub fn find(xs: &[u32], seen: &mut u32) -> Option<u32> {
    xs.iter().copied().find(|x| {
        *seen += *x;
        *x > 5
    })
}

pub fn find_map(xs: &[Option<u32>], seen: &mut u32) -> Option<(u32, u32)> {
    xs.iter().find_map(|x| {
        *seen += 1;
        let y = (*x)?;
        if y > 5 { Some((y, *seen)) } else { None }
    })
}

/// The iterator goes on after the item found
pub fn two(xs: &[u32], seen: &mut u32) -> (bool, Option<u32>) {
    let mut it = xs.iter();
    let first = it.any(|&x| {
        *seen += 1;
        x > 5
    });
    (first, it.next().copied())
}

/// Returns in a loop in the closure
pub fn nested(rows: &[Vec<u32>], key: u32, steps: &mut u32) -> bool {
    rows.iter().any(|row| {
        for &x in row.iter() {
            *steps += 1;
            if x == key {
                return true;
            }
        }
        false
    })
}

/// The closure changes the items
pub fn halve(xs: &mut [u32]) -> bool {
    xs.iter_mut().all(|x| {
        *x /= 2;
        *x > 1
    })
}

/// This closure changes nothing, so we keep the call
pub fn plain(xs: &[u32], key: u32) -> bool {
    xs.iter().any(|&x| x == key)
}
