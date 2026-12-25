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
