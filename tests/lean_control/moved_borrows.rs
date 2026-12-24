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
