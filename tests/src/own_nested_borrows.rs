//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Functions which get a table of mutable borrows and only write through them.
//! We translate them as if the table owned the values: see
//! `src/OwnNestedBorrows.ml`.

pub struct Placement {
    pub section: u32,
    pub offset: u64,
}

pub fn put(rows: &mut [&mut [u32]], i: usize, j: usize, value: u32) {
    rows[i][j] = value;
}

pub fn put_vec(rows: &mut Vec<&mut [u32]>, i: usize, j: usize, value: u32) {
    rows[i][j] = value;
}

pub fn put_all(rows: &mut [&mut [u32]], n: usize) {
    for i in 0..n {
        put(rows, i, 0, 1);
    }
}

pub fn store(
    placements: &mut [&mut [Placement]],
    inputs: &[(u32, u32)],
    geometry: &[(u64, u64)],
) {
    for (index, &(file, section)) in inputs.iter().enumerate() {
        placements[file as usize][section as usize].offset = geometry[index].0;
    }
}

pub fn clear(rows: &mut [&mut [u32]]) {
    for row in rows.iter_mut() {
        for value in row.iter_mut() {
            *value = 0;
        }
    }
}

pub fn row<'a>(rows: &'a mut [&mut [u32]], i: usize) -> &'a mut [u32] {
    rows[i]
}

pub fn use_row(rows: &mut [&mut [u32]]) {
    row(rows, 2)[1] = 3;
}

pub fn checked(rows: &mut [&mut [(u32, u32)]], i: usize, j: usize) -> Option<()> {
    rows.get_mut(i)?.get_mut(j)?.0 = 1;
    Some(())
}

pub fn first(rows: &[&mut [u32]], i: usize) -> u32 {
    rows[i][0]
}

/// Lend the table to a function which only reads it
pub fn copy_first(rows: &mut [&mut [u32]]) {
    let value = first(rows, 1);
    rows[0][0] = value;
}

pub fn in_a_tuple((rows, row): (&mut [&mut [u32]], &mut [u32]), i: usize) {
    rows[i][0] = row[0];
    row[1] = 2;
}

pub fn element(rows: &mut [(&mut [u32], usize)], i: usize) {
    let row = &mut rows[i];
    row.0[0] = 1;
    row.1 = 2;
}

pub struct Table {
    pub width: usize,
}

impl Table {
    pub fn store(&self, rows: &mut [&mut [u32]], i: usize, x: u32) {
        rows[i / self.width][i % self.width] = x;
    }
}

/// The table is the [Self] type of a trait
pub trait Rows {
    fn set(&mut self, i: usize, j: usize, x: u32);
}

impl Rows for [&mut [u32]] {
    fn set(&mut self, i: usize, j: usize, x: u32) {
        self[i][j] = x;
    }
}

/// Another implementation, which has no table
impl Rows for Vec<u32> {
    fn set(&mut self, i: usize, _j: usize, x: u32) {
        self[i] = x;
    }
}

pub fn fill<R: Rows + ?Sized>(rows: &mut R, cells: &[(usize, usize)]) {
    for &(i, j) in cells {
        rows.set(i, j, 1);
    }
}

pub fn fill_table(rows: &mut [&mut [u32]], cells: &[(usize, usize)]) {
    fill(rows, cells);
    rows.set(0, 1, 2);
}

pub fn fill_vec(rows: &mut Vec<u32>, cells: &[(usize, usize)]) {
    fill(rows, cells);
}

/// The type arguments of [zip] and [enumerate] contain the lifetime of the table
pub fn add_each(rows: &mut [&mut [u32]], by: &[u32]) {
    for (row, by) in rows.iter_mut().zip(by) {
        for x in row.iter_mut() {
            *x += *by;
        }
    }
}

pub fn number_rows(rows: &mut [&mut [usize]]) {
    for (i, row) in rows.iter_mut().enumerate() {
        row[0] = i;
    }
}
