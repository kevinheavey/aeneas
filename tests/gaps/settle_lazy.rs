use std::collections::HashMap;
pub struct Object<'o> { names: Vec<&'o [u8]> }
impl<'o> Object<'o> { pub fn name(&self, i: usize) -> &[u8] { self.names[i] } }
#[derive(Default)]
struct Lazy<'a> { map: Option<HashMap<&'a [u8], usize>> }
fn build<'a>(o: &'a Object<'_>) -> HashMap<&'a [u8], usize> { let mut map = HashMap::new(); map.insert(o.name(0), 0); map }
fn find<'a>(o: &'a Object<'_>, i: usize, lazy: &mut Lazy<'a>) -> Option<u32> {
    let map = lazy.map.get_or_insert_with(|| build(o));
    map.get(o.name(i)).map(|&at| at as u32)
}
fn settle<'a>(o: &'a Object<'_>, i: usize, role: &mut Option<u32>, lazy: &mut Lazy<'a>) -> bool {
    if role.is_none() && let Some(found) = find(o, i, lazy) { *role = Some(found); }
    role.is_some()
}
