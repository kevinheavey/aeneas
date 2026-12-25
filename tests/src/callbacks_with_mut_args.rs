//@ [!lean] skip
//! Callbacks which write to their arguments: closures and named functions. The
//! structures [Fn] and [FnMut] of the Lean library don't give back what the
//! callback wrote, so we inline the functions which receive it.

pub fn copy(to: &mut [u8], from: &[u8]) {
    if to.len() > 0 && from.len() > 0 {
        to[0] = from[0];
    }
}

pub fn flip(x: &mut u32) -> u32 {
    *x ^= 1;
    *x
}

pub fn swap(x: &mut u32, y: &mut u32) {
    core::mem::swap(x, y);
}

fn on_rows(rows: &mut [u8], from: &[u8], copy: impl Fn(&mut [u8], &[u8])) {
    copy(rows, from);
    copy(rows, from);
}

fn twice(x: &mut u32, mut f: impl FnMut(&mut u32) -> u32) -> u32 {
    f(x) ^ f(x)
}

fn once(x: &mut u32, f: impl FnOnce(&mut u32) -> u32) -> u32 {
    f(x)
}

fn both(x: &mut u32, y: &mut u32, f: impl Fn(&mut u32, &mut u32)) {
    f(x, y);
}

/// The result has the type of a result with an updated argument
fn pair(x: &mut u32, f: impl Fn(&mut u32) -> (u32, u32)) {
    f(x);
}

pub fn named_copy(rows: &mut [u8], from: &[u8]) {
    on_rows(rows, from, copy);
}

pub fn closure_copy(rows: &mut [u8], from: &[u8]) {
    on_rows(rows, from, |to, from| copy(to, from));
}

pub fn named_flip(x: &mut u32) -> u32 {
    twice(x, flip) ^ once(x, flip)
}

pub fn named_swap(x: &mut u32, y: &mut u32) {
    both(x, y, swap);
}

pub fn closure_swap(x: &mut u32, y: &mut u32) {
    both(x, y, |a, b| {
        *a ^= 2;
        core::mem::swap(a, b)
    });
}

pub fn unused_pair(x: &mut u32) {
    pair(x, |y| {
        *y = 1;
        (2, 3)
    });
}

/// The borrow is in a structure, which the callback turns into another one
pub struct Region<'a, T> {
    pub rows: &'a mut [T],
    pub start: usize,
}

pub struct Filled<'a, T> {
    pub rows: &'a mut [T],
    pub count: usize,
}

fn fill<'a, T>(
    region: Region<'a, T>,
    f: impl FnOnce(Region<'a, T>) -> Filled<'a, T>,
) -> usize {
    let filled = f(region);
    filled.count + filled.rows.len()
}

pub fn fill_first(rows: &mut [u32], x: u32) -> usize {
    fill(Region { rows, start: 0 }, |region| {
        region.rows[region.start] = x;
        Filled { rows: region.rows, count: 1 }
    })
}

/// Two functions with the same signature: the names of their implementations
/// of [Fn] contain the name of the function
fn set_first_bit(x: &mut u32) {
    *x |= 1;
}

fn set_second_bit(x: &mut u32) {
    *x |= 2;
}

fn apply(x: &mut u32, f: impl Fn(&mut u32)) {
    f(x);
}

pub fn set_bits(x: &mut u32) {
    apply(x, set_first_bit);
    apply(x, set_second_bit);
}
