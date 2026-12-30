pub struct Custom<'a> { pub name: String, pub bytes: &'a [u8] }
pub struct Object<'a> { pub custom: Vec<Custom<'a>> }
pub fn c2<'p,'a>(objects: &'p [Object<'a>]) -> Vec<(usize, &'p Custom<'a>)> {
    let mut rows = Vec::new();
    for (owner, object) in objects.iter().enumerate() { for custom in &object.custom { rows.push((owner, custom)); } }
    rows }
