pub struct Ordering { pub first: u32 }
pub fn root(o: &Ordering, rows: &[u32]) -> bool { rows[0].cmp(&o.first) == core::cmp::Ordering::Less }
