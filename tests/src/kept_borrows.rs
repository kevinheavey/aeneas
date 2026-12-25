//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! A structure with mutable borrows implements a trait, and we give it to a
//! function which is generic over the trait (`src/KeptBorrows.ml`).

pub trait Sink {
    fn put(&mut self, x: u32);
    fn count(&self) -> usize;
    fn full(&mut self, limit: usize) -> bool;
}

pub struct Rows<'a> {
    rows: &'a mut [u32],
    next: usize,
}

impl Rows<'_> {
    fn push(&mut self, x: u32) {
        self.rows[self.next] = x;
        self.next += 1;
    }
}

pub struct Writer<'a> {
    pub out: &'a mut Vec<u32>,
    pub rows: Rows<'a>,
    pub seen: Vec<u32>,
    pub last: Option<&'a mut u32>,
}

impl Sink for Writer<'_> {
    fn put(&mut self, x: u32) {
        self.out.push(x);
        self.rows.push(x ^ 1);
        self.seen.push(x);
        if let Some(last) = &mut self.last {
            **last = x;
        }
    }
    fn count(&self) -> usize {
        self.out.len()
    }
    fn full(&mut self, limit: usize) -> bool {
        self.seen.clear();
        self.out.len() >= limit
    }
}

pub fn fill<S: Sink>(sink: &mut S, xs: &[u32]) -> bool {
    for &x in xs {
        if sink.full(5) {
            return false;
        }
        sink.put(x);
    }
    true
}

pub fn run(v: &mut Vec<u32>, rows: &mut [u32], last: &mut u32, xs: &[u32]) -> (bool, usize) {
    let mut writer =
        Writer { out: v, rows: Rows { rows, next: 0 }, seen: Vec::new(), last: Some(last) };
    let a = fill(&mut writer, xs);
    let n = writer.count();
    let b = fill(&mut writer, &xs[1..]);
    (a && b, n + writer.rows.next)
}
