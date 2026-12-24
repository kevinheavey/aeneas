//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Zip an iterator over mutable borrows with one over shared borrows.

pub struct Stage {
    pub hash: u64,
    pub len: u32,
}

pub fn fill(order: &mut [u16], stages: &[Stage]) -> u32 {
    let mut total = 0;
    for (entry, stage) in order.iter_mut().zip(stages) {
        *entry = (stage.hash >> 48) as u16;
        total ^= stage.len;
    }
    total
}
