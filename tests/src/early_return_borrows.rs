//@ [!lean] skip
//! A path leaves a loop over a vector whose elements hold shared borrows, and
//! drops the vector.
pub struct Shard<'l> {
    pub sizes: Vec<u64>,
    pub writes: Option<Vec<&'l [u8]>>,
}
pub fn check<'l>(long: bool, shards: Vec<Shard<'l>>) -> Option<Vec<Shard<'l>>> {
    if long {
        for shard in &shards {
            if shard.sizes.len() > 7 {
                return None;
            }
        }
    }
    Some(shards)
}
pub fn count<'l>(shards: Vec<Shard<'l>>, n: usize) -> Result<(usize, Vec<Shard<'l>>), usize> {
    let mut sum = 0;
    for shard in &shards {
        if shard.sizes.is_empty() {
            return Err(sum);
        }
        sum += n;
    }
    Ok((sum, shards))
}
