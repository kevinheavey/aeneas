//@ [!lean] skip
//@ [lean] known-failure
//! As `borrows_inside_borrows.rs`, but the elements hold mutable borrows.
pub struct Data<'a> {
    pub value: &'a mut [u8],
}
pub fn collect<'l, 'a>(rows: &'l [Data<'a>]) -> Vec<&'l Data<'a>> {
    let mut all = Vec::new();
    for i in 0..rows.len() {
        all.push(&rows[i]);
    }
    all
}
