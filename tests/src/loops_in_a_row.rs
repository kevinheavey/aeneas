//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Loops in a row that write through several mutable borrows of a structure.

pub struct Off<'a> {
    offsets: &'a mut [u32],
    next: usize,
}
impl Off<'_> {
    fn begin(&mut self, n: usize) {
        self.offsets[self.next] = n as u32;
        self.next += 1;
    }
}
pub struct Edges<'a> {
    edges: &'a mut [u32],
    n: usize,
}
impl Edges<'_> {
    fn push(&mut self, e: u32) {
        self.edges[self.n] = e;
        self.n += 1;
    }
    fn len(&self) -> usize {
        self.n
    }
}
pub struct Bits<'a> {
    words: &'a mut [u64],
    count: usize,
}
impl Bits<'_> {
    fn mark(&mut self, bit: usize) {
        let word = &mut self.words[bit / 64];
        *word |= 1u64 << (bit % 64);
    }
}
pub struct W<'a> {
    offsets: Off<'a>,
    edges: Edges<'a>,
    referenced: Bits<'a>,
    collectable: Bits<'a>,
    pinned: Vec<u32>,
    fdes: Vec<u32>,
}
impl W<'_> {
    fn edge(&mut self, e: u32) {
        self.edges.push(e);
    }
    fn referenced(&mut self, e: usize) {
        self.referenced.mark(e);
    }
}
pub struct Chunk {
    a: Vec<u32>,
    b: Vec<u32>,
    c: Vec<u32>,
}
pub fn replay0(chunk: &Chunk, w: &mut W<'_>) {
    let base = w.edges.len();
    for &s in &chunk.a {
        w.offsets.begin(base + s as usize);
    }
}
pub fn replay1(chunk: &Chunk, w: &mut W<'_>) {
    for &e in &chunk.b {
        w.edge(e);
    }
}
pub fn replay2(chunk: &Chunk, w: &mut W<'_>) {
    let base = w.edges.len();
    for &s in &chunk.a {
        w.offsets.begin(base + s as usize);
    }
    for &e in &chunk.b {
        w.edge(e);
    }
}
