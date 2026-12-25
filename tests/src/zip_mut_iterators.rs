//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! `chunks_mut` and `chunks_exact_mut`, and `zip` and `enumerate` over several
//! iterators which give mutable borrows: we split such an iterator into its
//! parts.

/// Every chunk but the last one has 8 elements
pub fn chunks(a: &mut [u32]) {
    for chunk in a.chunks_mut(8) {
        chunk[0] = chunk.len() as u32;
    }
}

/// The library has a model for this one
pub fn enumerated_chunks(a: &mut [u32], width: usize) {
    for (i, chunk) in a.chunks_mut(width).enumerate() {
        chunk[0] = i as u32;
    }
}

/// We don't write to the elements at the end which don't fill a chunk
pub fn exact_chunks(a: &mut [u32], b: &[u32]) {
    for (chunk, y) in a.chunks_exact_mut(2).zip(b) {
        chunk[1] = *y;
    }
}

pub fn both(a: &mut [u32], b: &mut [u32]) {
    for (x, y) in a.iter_mut().zip(b.iter_mut()) {
        *x = *y;
        *y = 0;
    }
}

/// `zip` calls `into_iter` on its argument
pub fn right(a: &[u32], b: &mut [u32]) {
    for (x, y) in a.iter().zip(b) {
        *y = *x;
    }
}

pub fn three(a: &mut [u32], b: &mut [u32], c: &mut [u8]) {
    for ((x, y), z) in a.iter_mut().zip(b.iter_mut()).zip(c) {
        *x = *y;
        *z = 1;
    }
}

pub fn numbered_chunks(jobs: &[u32], gaps: &mut [u64]) {
    for (index, (jobs, gaps)) in jobs.chunks(4).zip(gaps.chunks_mut(4)).enumerate() {
        if jobs.len() == gaps.len() {
            gaps[0] = index as u64;
        }
    }
}

pub fn range(a: &mut [usize]) {
    for (i, x) in (3..9).zip(a.iter_mut()) {
        *x = i;
    }
}

pub fn leaves(a: &mut [u32], b: &mut [u32]) -> Option<u32> {
    for (x, y) in a.iter_mut().zip(b) {
        if *x == 0 {
            return Some(*y);
        }
        *y = *x;
    }
    None
}

/// The iterator is a variable of the program
pub fn by_hand(a: &mut [u32], b: &mut [u32]) {
    let mut pairs = a.iter_mut().zip(b.iter_mut());
    while let Some((x, y)) = pairs.next() {
        *x = *y;
        *y = 1;
    }
}

pub fn each(a: &mut [u32], b: &mut [u32]) {
    a.iter_mut().zip(b).for_each(|(x, y)| {
        *x = *y;
        *y = 1;
    })
}
