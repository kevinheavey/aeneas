//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! The type of a function that is an argument of another function needs
//! brackets, as in `(T -> Result U) -> T -> Result U`.

pub fn wrap(x: Option<u32>) -> Option<Option<u32>> {
    x.map(Some)
}

pub fn keep<T>(rows: &[T], key: impl Fn(&T) -> usize + Copy) -> usize {
    let size = |row: &T| key(row);
    match rows.first() {
        Some(row) => size(row),
        None => 0,
    }
}
