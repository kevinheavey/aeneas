//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! The elements of a slice or an array hold borrows. Their region outlives the
//! one of a borrow of the slice, so that the caller gets the elements back.

#[derive(Clone, Copy)]
pub struct Row<'a>(u32, &'a [u8]);

fn touch<T>(_rows: &mut [T]) {}
pub fn slice(rows: &mut [Row<'_>]) {
    touch(rows)
}
pub fn array(mut rows: [Row<'_>; 2]) -> [Row<'_>; 2] {
    touch(&mut rows);
    rows
}
pub fn vector(mut rows: Vec<Row<'_>>) -> Vec<Row<'_>> {
    touch(&mut rows);
    rows
}
