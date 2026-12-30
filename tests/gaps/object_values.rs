pub struct Object(pub Vec<u32>);
impl Object {
    pub fn values(&self, option: u32) -> impl Iterator<Item = &u32> { self.0.iter().filter(move |&&x| x == option) }
}
pub fn call<'i, T, V, I: Iterator<Item = V>>(inputs: &'i [T], items: impl Fn(&'i T) -> I) -> usize {
    let mut n = 0;
    for i in inputs { for _ in items(i) { n += 1; } }
    n
}
pub fn values<'a>(objects: &'a [Object], option: u32) -> usize {
    let of = |object: &'a Object| object.values(option).map(move |value| (object, value));
    call(objects, of)
}
