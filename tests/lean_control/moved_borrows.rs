//! Functions which change the places of the borrows in a table. We must not
//! translate them as if the table owned the values (`src/OwnNestedBorrows.ml`):
//! the caller would get the wrong values back. There has to be an error for
//! every public function below.

pub fn swap(rows: &mut [&mut [u32]]) {
    rows.swap(0, 1);
}

pub fn reverse(rows: &mut [&mut [u32]]) {
    rows.reverse();
}

pub fn assign<'b>(rows: &mut [&'b mut [u32]], row: &'b mut [u32]) {
    rows[0] = row;
    rows[0][0] = 1;
}

pub fn take<'b>(rows: &mut [&'b mut [u32]]) {
    let row = std::mem::take(&mut rows[0]);
    row[0] = 1;
}

pub fn replace<'b>(rows: &mut [&'b mut [u32]], row: &'b mut [u32]) -> &'b mut [u32] {
    std::mem::replace(&mut rows[0], row)
}

pub fn swap_tables<'b>(rows0: &mut [&'b mut [u32]], rows1: &mut [&'b mut [u32]]) {
    std::mem::swap(&mut rows0[0], &mut rows1[0]);
}

pub fn push<'b>(rows: &mut Vec<&'b mut [u32]>, row: &'b mut [u32]) {
    rows.push(row);
}

pub fn pop<'b>(rows: &mut Vec<&'b mut [u32]>) -> Option<&'b mut [u32]> {
    rows.pop()
}

pub fn assign_table<'a, 'b>(
    rows: &mut &'a mut [&'b mut [u32]],
    rows1: &'a mut [&'b mut [u32]],
) {
    *rows = rows1;
    rows[0][0] = 1;
}

fn generic_swap<T>(rows: &mut [T]) {
    rows.swap(0, 1);
}

pub fn call_generic_swap(rows: &mut [&mut [u32]]) {
    generic_swap(rows);
    rows[0][0] = 1;
}


pub fn assign_struct<'b>(rows: &mut [Option<&'b mut [u32]>], row: &'b mut [u32]) {
    rows[0] = Some(row);
}

pub fn put(rows: &mut [&mut [u32]], i: usize) {
    rows[i][0] = 1;
}

/// The caller created the table: it needs the values of the borrows back, so we
/// can't consider that [put] owns them.
pub fn create(row0: &mut [u32], row1: &mut [u32]) {
    let mut rows = [row0, row1];
    put(&mut rows, 0);
}

/// A trait whose methods may move the borrows
pub trait Swap {
    fn exchange(&mut self);
}

impl Swap for [&mut [u32]] {
    fn exchange(&mut self) {
        self.swap(0, 1);
    }
}

fn generic_exchange<R: Swap + ?Sized>(rows: &mut R) {
    rows.exchange();
}

pub fn call_generic_exchange(rows: &mut [&mut [u32]]) {
    generic_exchange(rows);
    rows[0][0] = 1;
}

/// The methods of this trait only write through the borrows, but one of the
/// functions which use it created its table.
pub trait Store {
    fn store(&mut self);
}

impl Store for [&mut [u64]] {
    fn store(&mut self) {
        self[0][0] = 1;
    }
}

fn generic_store<R: Store + ?Sized>(rows: &mut R) {
    rows.store();
}

pub fn create_and_store(row0: &mut [u64], row1: &mut [u64]) {
    let mut rows = [row0, row1];
    generic_store(rows.as_mut_slice());
}

/// The function which gets the table also gets a closure for it
fn generic_apply<R: ?Sized, F: FnMut(&mut R)>(rows: &mut R, mut f: F) {
    f(rows);
}

pub fn call_generic_apply(rows: &mut [&mut [u8]]) {
    generic_apply(rows, |rows| rows.swap(0, 1));
    rows[0][0] = 1;
}

/// Closures which move the borrows
pub fn replace_all(rows: &mut [&mut [u32]]) {
    rows.iter_mut().for_each(|row| *row = &mut []);
}

pub fn take_all<'b>(rows: &mut [&'b mut [u32]]) -> Vec<&'b mut [u32]> {
    rows.iter_mut().map(|row| std::mem::take(row)).collect()
}

pub fn any_replaced(rows: &mut [&mut [u32]]) -> bool {
    rows.iter_mut().any(|row| {
        *row = &mut [];
        true
    })
}
