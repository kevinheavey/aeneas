#[derive(Clone, Copy)]
pub struct Places<'a> { pub names: &'a [u32] }
pub struct Rows<'a, 'link> { pub rows: &'a [&'link mut [u8]], pub places: Option<Places<'a>>, pub pie: bool }
pub fn mutable(layout: &Rows<'_, '_>) -> bool {
    let filled = layout.places.map(|_| layout.pie);
    filled.is_some()
}
