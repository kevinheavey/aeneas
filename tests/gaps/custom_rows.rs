pub struct Chunk { pub discarded: bool }
pub struct Custom<'a> { pub name: String, pub bytes: &'a [u8], pub chunk: Chunk }
pub struct Object<'a> { pub custom: Vec<Custom<'a>> }
pub struct Options { pub keep: bool }
impl Options { pub fn keep_custom(&self, name: &str) -> bool { self.keep && name.len() > 3 } }
pub fn rows<'o,'a>(objects: &'o [Object<'a>], active: &[bool], opts: &Options) -> Vec<(usize, &'o Custom<'a>)> {
    let mut rows = Vec::new();
    for (owner, object) in objects.iter().enumerate() { if active[owner] {
        for custom in &object.custom { if !custom.chunk.discarded && opts.keep_custom(&custom.name) { rows.push((owner, custom)); } } } }
    rows
}
