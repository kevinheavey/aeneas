//@ [!lean] skip
//! Closures which keep mutable borrows, and are called in a loop, by another
//! closure, or by a function which receives them by value.

/// The type of the closure has a parameter for the lifetime of [sizes], which
/// is not the one of its field
pub fn early_return(sizes: &mut Vec<u64>, n: usize) -> Result<(), u8> {
    let mut assign = |i: usize| -> Result<(), u8> {
        if i > 9 {
            return Err(1);
        }
        sizes[0] = 1;
        Ok(())
    };
    let mut i = 0;
    while i < n {
        assign(i)?;
        i += 1;
    }
    Ok(())
}

pub fn each<F: FnMut(usize)>(n: usize, mut sink: F) {
    for i in 0..n {
        sink(i);
    }
}

pub fn push_all(out: &mut Vec<usize>, n: usize) {
    each(n, |i| out.push(i));
    out.push(7);
}

pub fn sum(n: usize) -> usize {
    let mut sum = 0;
    each(n, |i| sum += i);
    each(n, |_| ());
    sum
}

pub fn try_each<F: FnMut(usize) -> Result<(), u8>>(n: usize, mut sink: F) -> Result<(), u8> {
    let mut i = 0;
    while i < n {
        sink(i)?;
        i += 1;
    }
    Ok(())
}

/// A closure which keeps a borrow of another one
pub fn nested(out: &mut Vec<u64>, n: usize) -> Result<(), u8> {
    let mut assign = |i: usize| -> Result<(), u8> {
        out.push(i as u64);
        Ok(())
    };
    try_each(n, |i| assign(i))?;
    assign(3)
}

/// Three levels, slices, and captured values which aren't borrows
pub fn deep(out: &mut [usize], count: &mut usize, n: usize, by: &usize) {
    let mut store = |i: usize| {
        out[i] = *by;
        *count += 1;
    };
    let mut twice = |i: usize| {
        store(i);
        store(i + 1);
    };
    each(n, |i| twice(i + n));
}
