//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Closures which change captured variables, passed to generic functions. If the
//! function only calls the closure it gives its state back. We inline the other
//! calls (`inline_closure_users` in `src/PrePasses.ml`).

fn each(xs: &[u32], mut f: impl FnMut(u32)) {
    for &x in xs {
        f(x);
    }
}

pub fn sum(xs: &[u32]) -> u32 {
    let mut n = 0u32;
    each(xs, |x| n = n.wrapping_add(x));
    n
}

fn visit(xs: &[u32], start: usize, f: &mut impl FnMut(usize, u32)) {
    let mut i = start;
    while i < xs.len() {
        f(i, xs[i]);
        i += 1;
    }
}

fn scan(xs: &[u32], mut f: impl FnMut(usize, u32)) {
    visit(xs, 0, &mut f);
    visit(xs, 1, &mut f);
}

/// The first function passes a borrow of the closure on
pub fn nested(xs: &[u32]) -> (usize, u32) {
    let mut last = 0;
    let mut max = 0;
    scan(xs, |i, x| {
        last = i;
        if x > max {
            max = x;
        }
    });
    (last, max)
}

fn until(xs: &[u32], mut f: impl FnMut(u32) -> Result<(), u32>) -> Result<usize, u32> {
    let mut n = 0;
    for &x in xs {
        f(x)?;
        n += 1;
    }
    Ok(n)
}

/// Both the closure and the function can return early
pub fn collect(xs: &[u32], out: &mut Vec<u32>) -> Result<usize, u32> {
    let n = until(xs, |x| {
        if x == 0 {
            return Err(7);
        }
        out.push(x);
        Ok(())
    })?;
    Ok(n + 1)
}

/// The parameter `f` of `until` has the type of a borrow of the closure
pub fn two_calls(a: &[u32], b: &[u32]) -> Option<u32> {
    let mut n = 0u32;
    let mut add = |x: u32| {
        if x == 9 {
            return Err(0);
        }
        n = n.wrapping_add(x);
        Ok(())
    };
    if until(a, &mut add).is_ok() && until(b, &mut add).is_ok() {
        Some(n)
    } else {
        None
    }
}

/// The same with a type parameter instead of a closure
pub fn generic(xs: &[u32], mut f: impl FnMut(u32) -> Result<(), u32>) -> bool {
    until(xs, &mut f).is_ok() && until(xs, |x| f(x)).is_ok()
}

fn once(f: impl FnOnce(u32)) {
    f(3)
}

pub fn called_once() -> u32 {
    let mut n = 0;
    once(|x| n = x);
    n
}

fn slot(rows: &mut [u32], mut f: impl FnMut(&u32) -> bool) -> Option<&mut u32> {
    for r in rows {
        if f(r) {
            return Some(r);
        }
    }
    None
}

/// The function returns a mutable borrow from a loop
pub fn mutable(rows: &mut [u32]) -> u32 {
    let mut n = 0u32;
    if let Some(r) = slot(rows, |x| {
        n = n.wrapping_add(1);
        *x > 3
    }) {
        *r = 0;
    }
    n
}

fn walk(n: u32, f: &mut impl FnMut(u32)) {
    if n > 0 {
        f(n);
        walk(n - 1, f);
    }
}

/// We don't inline recursive functions. This one gives the state of the closure
/// back.
pub fn recursive(n: u32) -> u32 {
    let mut s = 0u32;
    walk(n, &mut |x| s = s.wrapping_add(x));
    s
}

fn ask(x: u32, f: &mut dyn FnMut(u32) -> bool) -> bool {
    f(x) && f(1)
}

fn count(xs: &[u32], f: &mut dyn FnMut(u32) -> bool) -> usize {
    let mut n = 0;
    for &x in xs {
        if f(x) || ask(x, f) {
            n += 1;
        }
    }
    n
}

/// We use the type of the closure instead of the dynamic one
pub fn dynamic(xs: &[u32]) -> (usize, u32) {
    let mut sum = 0u32;
    let n = count(xs, &mut |x| {
        sum = sum.wrapping_add(x);
        x > 3
    });
    (n, sum)
}

/// A closure which captures another one, which we also use later
pub fn captured(xs: &[u32]) -> u32 {
    let mut sum = 0u32;
    let mut add = |x: u32| {
        sum = sum.wrapping_add(x);
        Ok(())
    };
    let _ = until(xs, |x| add(x | 1));
    let _ = add(4);
    sum
}

fn change(rows: &mut [u32], mut f: impl FnMut(&mut u32)) {
    for r in rows {
        f(r);
    }
}

/// The closure gets a mutable borrow, but captures nothing that it changes
pub fn set_all(rows: &mut [u32], x: u32) {
    change(rows, |r| *r = x);
    change(rows, |r| *r ^= 1);
}

/// The index is computed between the checks of the remainder and the remainder
pub fn last_of_chunks(rows: &mut [u32], x: u32, y: u32) {
    for c in rows.chunks_mut(2) {
        c[c.len() - 1] = (x & 7) % y;
    }
}
