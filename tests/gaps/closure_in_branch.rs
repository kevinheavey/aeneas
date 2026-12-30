pub fn m3<'a>(x: u32, ids: &'a [u32], a: &'a [u8], group: &mut Vec<(&'a [u8], u32)>) {
    let mut ids = ids;
    let mut next = |x: u32| { ids = &ids[1..]; Some(x) };
    let mut one = |x: u32| { let mut n = None; if let Some(id) = next(x) { n = Some(id); } group.push((a, n.unwrap_or(0))); };
    one(x)
}
