//@ [!lean] skip
//! `vec!` turns a boxed array into a boxed slice, here with borrows inside.
pub struct Part<'l> {
    pub keys: Vec<&'l [u8]>,
}

pub fn scan<'l>(rows: &'l [u8], i: usize) -> Result<Part<'l>, u32> {
    Ok(Part {
        keys: vec![&rows[i..]],
    })
}

pub fn two<'a, 'b>(a: &'a [u8], b: &'b str) -> Vec<(&'a [u8], &'b str)> {
    vec![(a, b), (&a[1..], b)]
}

pub fn fixed() -> Vec<&'static str> {
    vec!["a", "b"]
}

pub fn count(a: &[u8]) -> usize {
    let v = vec![a];
    v[0].len()
}
