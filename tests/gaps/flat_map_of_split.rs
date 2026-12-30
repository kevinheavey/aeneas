pub fn flat(ts: &[Vec<u8>]) -> usize { let mut n = 0; for x in ts.iter().flat_map(|t| t.split(|&b| b == 58)) { n = x.len(); } n }
