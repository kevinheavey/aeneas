use std::collections::HashMap;
pub struct Lib<'l> { pub name: Vec<u8>, pub sections: &'l [u8] }
pub fn ranks(libs: &[Lib], order: &[usize]) -> usize {
    let mut ranks = HashMap::new();
    for id in order.iter() { ranks.entry(libs[*id].name.as_slice()).or_insert(0); }
    ranks.len()
}
