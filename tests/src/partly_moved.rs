//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Structures of which only one branch moves a field out

pub struct Written {
    pub rows: Vec<u64>,
    pub slots: Vec<(usize, u64)>,
}

pub fn collect(results: Vec<Result<Written, u32>>, header: bool) -> Result<(Vec<u64>, u64), u32> {
    let mut table = Vec::new();
    let mut sum = 0u64;
    for result in results {
        let written = result?;
        if header {
            table.extend(written.rows);
        }
        for (_, slot) in written.slots {
            sum ^= slot;
        }
    }
    Ok((table, sum))
}

/// The same for a tuple, and for a field inside of a field
pub fn tuple(pair: (Written, Vec<u64>), first: bool) -> (Vec<u64>, Vec<u64>) {
    let (a, b);
    let value = (pair.0, pair.1);
    if first {
        a = value.0.rows;
    } else {
        a = Vec::new();
    }
    b = value.1;
    (a, b)
}

/// A borrow of the whole value: we can't split it
pub fn borrowed(written: Written, header: bool) -> usize {
    let written = written;
    let n = len(&written);
    if header {
        let rows = written.rows;
        return n + rows.len();
    }
    n + written.slots.len()
}

fn len(w: &Written) -> usize {
    w.rows.len()
}
