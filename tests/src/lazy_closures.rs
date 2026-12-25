//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! `filter`, `filter_map` and `map` with closures that change what they capture

pub fn filter(xs: &[u32], seen: &mut u32) -> Vec<u32> {
    let mut out = Vec::new();
    for x in xs.iter().copied().filter(|x| {
        *seen += 1;
        *x > 5
    }) {
        out.push(x);
    }
    out
}

pub fn filter_map(xs: &[Option<u32>], count: &mut u32) -> u32 {
    let mut last = 0;
    for (i, x) in xs.iter().filter_map(|x| {
        *count += 1;
        let y = (*x)?;
        if y == 3 {
            return None;
        }
        Some((*count, y))
    }) {
        if x == 7 {
            break;
        }
        last = i ^ x;
    }
    last
}

pub fn map(xs: &[u32], sum: &mut u32) -> Vec<u32> {
    let mut out = Vec::new();
    for s in xs.iter().map(|&x| {
        *sum ^= x;
        *sum
    }) {
        if s == 0 {
            continue;
        }
        out.push(s);
    }
    out
}

pub struct State {
    pub seen: u32,
    pub kept: Vec<u32>,
}

/// The loop changes another field than the closure
pub fn fields(state: &mut State, xs: &[u32]) {
    let seen = &mut state.seen;
    for &x in xs.iter().filter(|&&x| {
        *seen += 1;
        x & 1 == 1
    }) {
        state.kept.push(x);
    }
}

/// An adapter on an adapter
pub fn chain(xs: &[u32], a: &mut u32, b: &mut u32) -> u32 {
    let mut last = 0;
    for x in xs
        .iter()
        .filter(|&&x| {
            *a += 1;
            x > 2
        })
        .map(|&x| {
            *b += 1;
            x + 1
        })
    {
        last ^= x;
    }
    last
}

/// With a method that uses the whole iterator
pub fn for_each(xs: &mut [u32], a: &mut u32, b: &mut u32) {
    xs.iter_mut()
        .filter(|x| {
            *a += 1;
            **x > 2
        })
        .for_each(|x| {
            *b += *x;
            *x = 0;
        });
}

pub fn any(xs: &[u32], a: &mut u32) -> bool {
    xs.iter()
        .map(|&x| {
            *a += 1;
            x / 2
        })
        .any(|x| x == 3)
}

pub fn collect(xs: &[u32], seen: &mut u32) -> Vec<u32> {
    xs.iter()
        .filter_map(|&x| {
            *seen += 1;
            if x > 2 { Some(x / 2) } else { None }
        })
        .collect()
}

/// Two adapters, and a closure which leaves one of its own loops
pub fn collect_chain(rows: &[Vec<u32>], key: u32, steps: &mut u32, len: &mut usize) -> Vec<usize> {
    rows.iter()
        .filter(|row| {
            for &x in row.iter() {
                *steps += 1;
                if x == key {
                    return true;
                }
            }
            false
        })
        .map(|row| {
            *len += row.len();
            *len
        })
        .collect()
}
