//@ [!lean] skip
//@ charon-args=--mir=optimized
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! Writes through nested mutable borrows in optimized MIR, as in dependencies

#[derive(Clone, Copy)]
pub struct Cell {
    pub a: u32,
    pub b: u32,
}

pub struct Bits<'a> {
    pub words: &'a mut [u32],
}

pub struct Table {
    pub rows: Vec<Vec<u32>>,
    pub n: usize,
}

pub fn set(rows: &mut [&mut [Cell]], i: usize, j: usize, v: u32) {
    rows[i][j].b = v;
}

pub fn xor(rows: &mut [&mut [u32]], i: usize, j: usize, v: u32) {
    rows[i][j] ^= v;
}

pub fn cube(rows: &mut [&mut [&mut [u32]]], i: usize, j: usize, v: u32) {
    rows[i][j][0] = v;
}

pub fn array(rows: &mut [[u32; 4]; 3], i: usize, j: usize, v: u32) {
    rows[i][j] = v;
}

pub fn copy(rows: &mut [&mut [u32]], i: usize, j: usize) {
    rows[i][0] = rows[j][1];
}

/// Both indices of the write depend on the table
pub fn deep(rows: &mut [&mut [u32]], i: usize, j: usize) {
    let k = rows[i][j] as usize;
    rows[k][rows[j][i] as usize] |= 4;
}

pub fn branch(rows: &mut [&mut [u32]], i: usize, j: usize) {
    if rows[i][j] > 3 {
        rows[i][j] = 0;
    } else {
        rows[j][i] ^= 1;
    }
}

impl Bits<'_> {
    pub fn or(&mut self, i: usize, v: u32) {
        self.words[i] |= v;
    }
}

impl Table {
    pub fn xor(&mut self, i: usize, j: usize, v: u32) {
        self.rows[i][j] ^= v;
        self.n = i;
    }
}

/// Checked operations, of which Charon only recognizes the simplest
impl Bits<'_> {
    pub fn add(&mut self, i: usize, v: u32) {
        self.words[i] += v * 3;
    }

    pub fn sub_mul(&mut self, i: usize, j: usize) {
        self.words[i] -= self.words[j];
        self.words[j] *= self.words[i];
    }
}

pub fn add_through(rows: &mut [&mut [u32]], i: usize, j: usize, v: u32) {
    rows[i][j] += rows[j][i] - v;
}

/// The body of the condition is duplicated
pub fn either(rows: &mut [&mut [u32]], i: usize, j: usize, n: &mut u32) {
    if i == j || *n > 3 {
        rows[i][j] += 1;
        *n += 2;
    }
    *n ^= 1;
    rows[j][i] ^= *n;
}

pub fn in_loop(rows: &mut [&mut [u32]], ks: &[u32]) {
    for k in ks {
        rows[*k as usize][1] += *k;
    }
}

/// Closures that write to what they capture
pub fn searches(xs: &[u32], n: &mut u32, v: &mut Vec<u32>) -> (bool, Option<usize>, u32) {
    let any = xs.iter().any(|x| {
        *n += *x;
        *x > 5
    });
    let position = xs.iter().position(|x| {
        if *x == 3 || *n > 9 {
            *n += 1;
            v.push(*x);
        }
        *n == 7
    });
    xs.iter().for_each(|x| v.push(*x ^ *n));
    let sum = xs.iter().fold(1, |a, x| {
        *n -= 1;
        a + *x
    });
    (any, position, sum)
}

pub fn increment(n: &mut u32) {
    *n += 1;
}

pub fn calls(n: &mut u32, xs: &[u32]) -> bool {
    increment(n);
    let r = xs.iter().all(|x| {
        *n += 1;
        *x < 5
    });
    increment(n);
    r
}

pub enum List {
    Cons(u32, Box<List>),
    Nil,
}

/// This moves a value out of a box and frees it
pub fn pop(xs: List) -> (u32, List) {
    match xs {
        List::Cons(x, tail) => (x, *tail),
        List::Nil => (0, List::Nil),
    }
}

pub fn unbox(x: Box<u32>, y: Box<Vec<u32>>, keep: bool) -> Vec<u32> {
    let mut v = if keep { *y } else { Vec::new() };
    v.push(*x);
    v
}
