//@ [!lean] skip
//! Loops and branches which replace shared borrows inside other values.
pub fn fill<'l>(f: &'l [u8], data: &mut [&'l [u8]]) {
    for k in 0..data.len() {
        data[k] = f;
    }
}
/// The replaced element is read afterwards.
pub fn fill_and_read<'l>(f: &'l [u8], data: &mut [&'l [u8]]) -> usize {
    let mut n = 0;
    for k in 0..data.len() {
        if k % 2 == 0 {
            data[k] = f;
        }
        n = data[k].len();
    }
    n
}
pub enum Owner<'a> {
    First(&'a u32),
    Second(&'a u32),
}
/// One branch borrows the same place as the other.
pub fn name(owner: Owner<'_>) -> (u32, usize) {
    let (value, text) = match owner {
        Owner::First(v) => (v, "first"),
        Owner::Second(v) => (v, "second"),
    };
    (*value, text.len())
}
