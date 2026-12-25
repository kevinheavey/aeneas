//! Implementations of a trait which put another mutable borrow at a place of the
//! structure. We must not use the final state of the structure as if every borrow
//! was still at its place (`src/KeptBorrows.ml`): there has to be an error for
//! each of them.

pub trait Sink {
    fn put(&mut self, x: u32);
}

pub fn fill<S: Sink>(sink: &mut S) {
    sink.put(1);
    sink.put(2);
}

pub struct Swap<'a> {
    pub a: &'a mut u32,
    pub b: &'a mut u32,
}

impl Sink for Swap<'_> {
    fn put(&mut self, x: u32) {
        *self.a = x;
        std::mem::swap(&mut self.a, &mut self.b);
    }
}

pub fn swap(a: &mut u32, b: &mut u32) {
    fill(&mut Swap { a, b });
}

/// The structure keeps the rest of a slice
pub struct Rest<'a> {
    pub rest: &'a mut [u32],
}

impl Sink for Rest<'_> {
    fn put(&mut self, x: u32) {
        let (head, tail) = std::mem::take(&mut self.rest).split_at_mut(1);
        head[0] = x;
        self.rest = tail;
    }
}

pub fn rest(rows: &mut [u32]) {
    fill(&mut Rest { rest: rows });
}

pub struct Drops<'a> {
    pub to: Option<&'a mut u32>,
}

impl Sink for Drops<'_> {
    fn put(&mut self, x: u32) {
        if let Some(to) = &mut self.to {
            **to = x;
        }
        self.to = None;
    }
}

pub fn drops(a: &mut u32) {
    fill(&mut Drops { to: Some(a) });
}

/// A function does it
pub struct Helper<'a> {
    pub a: &'a mut u32,
    pub b: &'a mut u32,
}

fn exchange<'a>(h: &mut Helper<'a>) {
    let Helper { a, b } = h;
    std::mem::swap(a, b);
}

impl Sink for Helper<'_> {
    fn put(&mut self, x: u32) {
        *self.a = x;
        exchange(self);
    }
}

pub fn helper(a: &mut u32, b: &mut u32) {
    fill(&mut Helper { a, b });
}

/// Another function does it, which doesn't know that there is a borrow


fn rotate<T>(rows: &mut [T; 2]) {
    rows.swap(0, 1);
}

pub struct Rows<'a> {
    pub rows: [&'a mut u32; 2],
}

impl Sink for Rows<'_> {
    fn put(&mut self, x: u32) {
        *self.rows[0] = x;
        rotate(&mut self.rows);
    }
}

pub fn rows(a: &mut u32, b: &mut u32) {
    fill(&mut Rows { rows: [a, b] });
}

/// The method gets a borrow from the caller
pub trait Store<'a> {
    fn store(&mut self, x: &'a mut u32);
}

pub struct Last<'a> {
    pub last: &'a mut u32,
}

impl<'a> Store<'a> for Last<'a> {
    fn store(&mut self, x: &'a mut u32) {
        self.last = x;
        *self.last = 3;
    }
}

pub fn keep<'a, S: Store<'a>>(sink: &mut S, x: &'a mut u32) {
    sink.store(x);
}

pub fn last(a: &mut u32, b: &mut u32) {
    keep(&mut Last { last: a }, b);
}

