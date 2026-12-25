//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! `map` followed by `collect`, with a closure which writes to what it
//! captured: we replace the two calls by a loop.

/// The final value of `at` is used
pub fn starts(sizes: Vec<usize>) -> (Vec<usize>, usize) {
    let mut at = 0;
    let starts: Vec<usize> = sizes
        .into_iter()
        .map(|size| {
            let start = at;
            at += size;
            start
        })
        .collect();
    (starts, at)
}

/// The closure returns mutable borrows
pub fn cut<'a>(mut rest: &'a mut [u32], sizes: &[usize]) -> Vec<&'a mut [u32]> {
    (0..sizes.len())
        .map(|i| {
            let (piece, tail) = std::mem::take(&mut rest).split_at_mut(sizes[i]);
            rest = tail;
            piece
        })
        .collect()
}

pub struct Shard {
    pub errors: Vec<u32>,
    pub names: u64,
}

/// The closure moves a part of its argument to a captured vector
pub fn gather(shards: Vec<Shard>, mut errors: Vec<u32>) -> (Vec<u64>, Vec<u32>) {
    let names = shards
        .into_iter()
        .map(|mut shard| {
            errors.append(&mut shard.errors);
            shard.names
        })
        .collect();
    (names, errors)
}

pub struct Places {
    pub at: usize,
}

/// The caller sees the final value of `at`
pub fn behind_borrow(places: &mut Places, sizes: Vec<usize>) -> Vec<usize> {
    sizes
        .into_iter()
        .map(|size| {
            let start = places.at;
            places.at += size;
            start
        })
        .collect()
}

/// The next row starts where the last one ended
pub fn rows(rows: Vec<Vec<usize>>) -> Vec<Vec<usize>> {
    let mut at = 0;
    let mut out = Vec::new();
    for row in rows {
        let starts: Vec<usize> = row
            .into_iter()
            .map(|size| {
                let start = at;
                at += size;
                start
            })
            .collect();
        out.push(starts);
    }
    out
}

/// We leave this one as it is: nobody uses the final value of `last`
pub fn changed(rows: &[u32]) -> Vec<bool> {
    let mut last = 0;
    rows.iter()
        .map(|&row| {
            let changed = row != last;
            last = row;
            changed
        })
        .collect()
}
