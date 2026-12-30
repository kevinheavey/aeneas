#[derive(Clone, Copy)]
pub enum Recs<'a> { A(&'a [u32]), B(&'a [u64]) }
#[derive(Clone, Copy)]
pub struct Rel<'a>(pub Recs<'a>);
pub struct Chunk<'a> { pub bytes: &'a [u8], pub start: usize }
pub struct Obj<'a> { pub code: Vec<Chunk<'a>>, pub all: Vec<u32> }
impl<'a> Obj<'a> { pub fn rel(&self, c: &Chunk<'_>) -> Rel<'_> { Rel(Recs::A(&self.all[c.start..])) } }
pub fn f(objects: &[Obj<'_>], items: &[usize]) -> usize {
    let mut n = 0;
    for &oi in items { let c = objects[oi].rel(&objects[0].code[0]); let _d = c; n |= 1; }
    n
}
