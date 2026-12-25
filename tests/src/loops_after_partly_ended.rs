//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//@ charon-args=--no-code-duplication
//! Loops around which some borrows ended only in part: the loop doesn't change
//! them, so they are the same before and after an iteration

pub struct Shard<'a> {
    pub sizes: Vec<u64>,
    pub writes: Option<Vec<Vec<&'a [u8]>>>,
}

/// The borrow in the outer iterator is alive during the inner loop
pub fn largest(shards: &[Shard<'_>]) -> Result<u64, usize> {
    let mut max = 0;
    for shard in shards {
        for (i, &size) in shard.sizes.iter().enumerate() {
            if size > 4294967295 {
                return Err(i);
            }
            if size > max {
                max = size;
            }
        }
    }
    Ok(max)
}

pub struct Tables<'a, const N: usize> {
    pub shards: Vec<Shard<'a>>,
    pub names: Vec<&'a [u8]>,
    pub bases: [u32; N],
}

/// The same with a structure that we take apart later
pub fn check<'a, const N: usize>(
    tables: Tables<'a, N>,
    limit: bool,
    out: &mut [&'a mut [u32]],
) -> Result<(Vec<Shard<'a>>, usize), usize> {
    if limit {
        for shard in &tables.shards {
            for (i, &size) in shard.sizes.iter().enumerate() {
                if size > 4294967295 {
                    return Err(tables.names[i].len());
                }
            }
        }
    }
    let Tables { shards, names, bases } = tables;
    for row in out.iter_mut() {
        if N > 0 && row.len() > 0 {
            row[0] = bases[0];
        }
    }
    Ok((shards, names.len()))
}

/// One branch writes through the borrow in `o`, the other only reads it
pub fn branches(a: &mut [u64], b: &mut [u64], s: u64) {
    for z in b.iter_mut() {
        let mut o = Some(&mut a[..]);
        if let Some(p) = o.as_deref_mut() {
            if s == 1 {
                p[1] = 5;
            } else {
                *z = p[1];
            }
        }
        a[1] = 5;
    }
}
