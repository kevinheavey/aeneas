//@ [!lean] skip
//@ [lean] known-failure
//! As `early_return_borrows.rs`, but the elements hold mutable borrows.
pub struct Shard<'l> { pub sizes: Vec<u64>, pub writes: Option<&'l mut [u8]> }

pub fn check<'l>(shards: Vec<Shard<'l>>) -> Option<Vec<Shard<'l>>> { for shard in &shards { if shard.sizes.len() > 7 { return None; } } Some(shards) }
