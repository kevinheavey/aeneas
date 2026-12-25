//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Library functions which take an option or a result holding a mutable borrow
//! by value: they pass the borrow on, or let a closure write through it. What
//! the caller writes must reach the place that was borrowed.

pub fn last(v: &mut Vec<u32>) {
    *v.last_mut().unwrap() = 1;
}

pub fn slot(slots: &mut [Option<u32>], i: usize) {
    *slots[i].as_mut().unwrap() += 1;
}

pub fn expect(slots: &mut [Option<u32>], i: usize) {
    *slots[i].as_mut().expect("some") += 1;
}

pub fn unwrap_or(o: Option<&mut u32>, other: &mut u32) {
    *o.unwrap_or(other) += 10;
}

pub fn or(a: Option<&mut u32>, b: Option<&mut u32>) {
    if let Some(x) = a.or(b) {
        *x += 10;
    }
}

pub fn is_some_and(o: Option<&mut u32>, least: u32) -> bool {
    o.is_some_and(|x| {
        *x += 1;
        *x > least
    })
}

pub fn is_none_or(o: Option<&mut u32>) -> bool {
    o.is_none_or(|x| {
        *x += 1;
        *x > 3
    })
}

pub fn map_or(o: Option<&mut u32>) -> u32 {
    o.map_or(7, |x| {
        *x += 1;
        *x * 2
    })
}

/// Nothing is borrowed mutably here: the result is itself a pair.
pub fn map_or_pair(o: Option<u32>) -> (bool, Option<u32>) {
    o.map_or((false, None), |x| (x > 3, Some(x)))
}

pub fn is_ok_and(r: Result<&mut u32, u8>) -> bool {
    r.is_ok_and(|x| {
        *x += 1;
        *x > 3
    })
}

pub fn result_expect(r: Result<&mut u32, u8>) {
    *r.expect("ok") += 1;
}

pub fn result_ok(r: Result<&mut u32, u8>) {
    if let Some(x) = r.ok() {
        *x += 1;
    }
}
