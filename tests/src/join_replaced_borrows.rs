//@ [!lean] skip
//! A branch replaces a value which holds shared borrows, and the code after it
//! uses the value.
pub fn assign<'a>(mut a: Vec<&'a [u8]>, b: Vec<&'a [u8]>) -> Vec<&'a [u8]> {
    if a.is_empty() {
        a = b;
    }
    a.push(&[]);
    a
}
pub struct Names<'a> {
    pub list: Vec<&'a [u8]>,
    pub count: usize,
}
pub fn field<'a>(names: &mut Names<'a>, other: Vec<&'a [u8]>, swap: bool) {
    if swap {
        names.list = other;
        names.count += 1;
    }
    names.list.push(&[]);
}
pub fn pick<'a>(a: &'a [u8], b: &'a [u8], n: usize) -> &'a [u8] {
    let mut x = a;
    if n > 3 {
        x = b;
    }
    if n > 5 {
        x = &x[1..];
    }
    x
}
pub fn either<'a>(a: Vec<&'a [u8]>, b: Vec<&'a [u8]>, first: bool) -> usize {
    let v = if first { a } else { b };
    v.len()
}
pub fn fold<'a>(rows: &[Vec<&'a [u8]>], n: usize) -> Vec<&'a [u8]> {
    let mut best: Vec<&'a [u8]> = Vec::new();
    let mut i = 0;
    while i < n {
        if rows[i].len() > best.len() {
            best = rows[i].clone();
        }
        i += 1;
    }
    best
}
/// Mutable borrows still go back to the right place.
pub fn swap<'a>(a: &'a mut [u8], b: &'a mut [u8], c: bool) -> &'a mut [u8] {
    let mut x = a;
    if c {
        x = b;
    }
    x
}
