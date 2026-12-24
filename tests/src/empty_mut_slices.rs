//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! `&mut []` is a constant which holds a mutable reference. One can not copy
//! it out of the constant: every use is a new reference.

pub fn empty<'a>() -> &'a mut [u32] {
    &mut []
}

pub fn choose(some: bool, values: &mut [u32]) -> &mut [u32] {
    if some { values } else { &mut [] }
}

pub fn two(values: &mut [u32], some: bool) -> (&mut [u32], &mut [u32]) {
    if some { (values, &mut []) } else { (&mut [], values) }
}

pub struct Buffer<'a> {
    pub words: &'a mut [u32],
    pub len: usize,
}

pub fn buffer(words: &mut [u32], count: usize) -> Buffer<'_> {
    Buffer { words: if count != 0 { words } else { &mut [] }, len: 0 }
}

pub fn write_first(some: bool, values: &mut [u32]) {
    let target = choose(some, values);
    if let Some(first) = target.first_mut() {
        *first = 1;
    }
}
