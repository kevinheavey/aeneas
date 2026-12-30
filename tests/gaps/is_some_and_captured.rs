fn put(out: &mut Vec<u32>, x: u32) -> bool { out.push(x); x > 3 }
pub fn listed(o: Option<u32>, out: &mut Vec<u32>) -> bool { o.is_some_and(|x| put(out, x)) }
