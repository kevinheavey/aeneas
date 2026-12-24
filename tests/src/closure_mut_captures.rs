//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! A closure that changes what it captured, passed as `&mut impl FnMut`. The
//! region of the captured borrow is not in the signature of the function that
//! gets the closure, so its caller defines the backward function.

fn each(bytes: &[u8], found: &mut impl FnMut(u8)) -> Result<(), ()> {
    let mut at = 0;
    while at < bytes.len() {
        if bytes[at] == 0 {
            return Err(());
        }
        found(bytes[at]);
        at += 1;
    }
    Ok(())
}
pub fn count(sections: &[&[u8]], total: &mut u64) -> Result<(), ()> {
    for bytes in sections {
        each(bytes, &mut |byte| *total ^= u64::from(byte))?;
    }
    Ok(())
}

fn twice(byte: u8, found: &mut impl FnMut(u8)) {
    found(byte);
    found(byte);
}
pub fn shared_too(byte: u8, factor: &u64, total: &mut u64) {
    twice(byte, &mut |byte| *total ^= u64::from(byte) & *factor);
}
pub fn two(byte: u8, count: &mut u32, total: &mut u64) {
    twice(byte, &mut |byte| {
        *total ^= u64::from(byte);
        *count = 1;
    });
}
pub fn local(byte: u8) -> u64 {
    let mut total = 0;
    twice(byte, &mut |byte| total ^= u64::from(byte));
    total
}
pub struct Out<'a> {
    rows: &'a mut [u32],
    next: usize,
}
pub fn fields(byte: u8, out: &mut Out<'_>) {
    twice(byte, &mut |byte| {
        out.rows[0] = u32::from(byte);
        out.next = 1;
    });
}

fn all<T>(rows: &[T], found: &mut impl FnMut(&T) -> bool) -> bool {
    for row in rows {
        if !found(row) {
            return false;
        }
    }
    true
}
fn all_twice(rows: &[u64], found: &mut impl FnMut(&u64) -> bool) -> bool {
    all(rows, found) && all(rows, found)
}
pub fn nested(rows: &[u64], total: &mut u64) -> bool {
    all_twice(rows, &mut |row| {
        *total ^= *row;
        true
    })
}
