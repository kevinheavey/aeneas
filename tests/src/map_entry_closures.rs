//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! `Entry::or_insert_with` with a closure that changes what it captures, and `match` on an entry
use std::collections::HashMap;
use std::collections::hash_map::Entry;

pub fn intern(m: &mut HashMap<u32, usize>, names: &mut Vec<u32>, k: u32) -> usize {
    *m.entry(k).or_insert_with(|| {
        names.push(k);
        names.len() - 1
    })
}

/// In a loop, and we change the value in the map
pub fn count(m: &mut HashMap<u32, u32>, new: &mut u32, keys: &[u32]) -> u32 {
    let mut last = 0;
    for &k in keys {
        let n = m.entry(k).or_insert_with(|| {
            *new += 1;
            10
        });
        *n += 1;
        last = *n;
    }
    last
}

pub fn matched(m: &mut HashMap<u32, u32>, log: &mut Vec<u32>, k: u32) -> bool {
    match m.entry(k) {
        Entry::Occupied(e) => {
            *e.into_mut() += 1;
            true
        }
        Entry::Vacant(e) => {
            log.push(k);
            e.insert(k ^ 1);
            false
        }
    }
}
