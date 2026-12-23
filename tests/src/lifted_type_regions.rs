//@ [!lean] skip
//! The type argument which Charon adds for `<[Chunk<'l>; 8] as Arr>::Item` has an
//! erased lifetime
pub trait Arr {
    type Item;
}
impl<T, const N: usize> Arr for [T; N] {
    type Item = T;
}
pub struct Small<A: Arr> {
    v: Vec<A::Item>,
}
impl<A: Arr> Small<A> {
    pub fn len(&self) -> usize {
        self.v.len()
    }
    pub fn push(&mut self, x: A::Item) {
        self.v.push(x)
    }
}
#[derive(Clone, Copy)]
pub struct Chunk<'l> {
    pub name: &'l [u8],
    pub n: u64,
}
pub struct Chunks<'l>(Small<[Chunk<'l>; 8]>);
impl<'l> Chunks<'l> {
    pub fn push(&mut self, c: Chunk<'l>) -> usize {
        let i = self.0.len();
        self.0.push(c);
        i
    }
}
