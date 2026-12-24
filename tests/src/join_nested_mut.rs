//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! A generic function returns a mutable borrow of values which are themselves
//! borrows. The two lifetimes then belong to different region abstractions,
//! and one of them only has an ignored loan for the mutable borrow.

pub fn allocate<T>(_arena: &u32, len: usize) -> &mut [T] {
    let _ = len;
    panic!()
}

pub fn condition<'l>(arena: &'l u32, value: &'l u32, a: bool, n: usize) -> bool {
    let slots: &'l mut [&'l u32] = allocate(arena, n);
    let both = !a && n >= 1024;
    slots[0] = value;
    both
}

pub struct Tables<'l> {
    pub tables: &'l [&'l u32],
}

pub fn keep<'l>(arena: &'l u32, value: &'l u32, n: usize) -> (Tables<'l>, u32) {
    let slots = allocate(arena, n);
    let count = if n > 4 { 4 } else { 1 };
    slots[0] = value;
    (Tables { tables: &slots[..1] }, count)
}

pub fn in_a_loop<'l>(arena: &'l u32, values: &'l [u32]) -> usize {
    let slots = allocate(arena, values.len());
    let mut count = 0;
    for value in values {
        if *value != 0 {
            count += 1;
        }
    }
    if let Some(value) = values.first() {
        slots[0] = value;
    }
    count
}
