pub fn d1(v: &mut Vec<(u32, u64)>) { v.dedup_by_key(|&mut (index, _)| index); }
