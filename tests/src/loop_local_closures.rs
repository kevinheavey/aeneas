//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Loops which call a closure that changes captured variables. We inline such
//! closures.
#![feature(register_tool)]
#![register_tool(verify)]

pub fn only_one(xs: &[u32]) -> Option<u32> {
    let mut first = None;
    let mut put = |x: u32| {
        if first.is_some() {
            return false;
        }
        first = Some(x);
        true
    };
    for x in xs {
        if !put(*x) {
            return None;
        }
    }
    first
}
/// The closure captures variables which hold borrows.
pub fn first_long<'l>(xs: &[&'l [u8]], len: usize) -> Option<&'l [u8]> {
    let mut first: Option<&'l [u8]> = None;
    let mut put = |x: &'l [u8]| {
        if first.is_none() && x.len() > len {
            first = Some(x);
        }
    };
    for x in xs {
        put(x);
    }
    first
}
pub fn copy_positive(xs: &[u32]) -> Result<Vec<u32>, u32> {
    let mut out = Vec::new();
    let mut add = |x: u32| -> Result<(), u32> {
        if x == 0 {
            return Err(1);
        }
        out.push(x);
        Ok(())
    };
    for x in xs {
        add(*x)?;
    }
    Ok(out)
}
/// Several captures and several calls.
pub fn increasing(v: &mut Vec<u32>, xs: &[u32]) -> u32 {
    let mut last = 0;
    let mut seen = 0u32;
    let mut put = |x: u32| {
        let mut i = 0;
        while i < v.len() && v[i] != x {
            i += 1;
        }
        if i < v.len() {
            return false;
        }
        if x > last {
            last = x;
            v.push(x);
            seen += 1;
        }
        true
    };
    put(3);
    for x in xs {
        if !put(*x) {
            break;
        }
    }
    put(1000);
    last ^ seen
}
/// The closure also owns a variable, which keeps its value between the calls.
pub fn owns(xs: &[u32], total: &mut u32) -> u32 {
    let start = 5u32;
    let mut k = start;
    let mut add = {
        let mut count = start;
        move |x: u32| {
            count += 1;
            *total += x;
            count
        }
    };
    for x in xs {
        k = add(*x);
    }
    k
}
/// Here we must not inline the closure: it changes what [r] pointed to when we
/// created it, not what [r] points to when we call it.
pub fn reassigned<'a>(a: &'a mut u32, b: &'a mut u32, n: usize) {
    let mut r: &'a mut u32 = a;
    let p = &mut *r;
    let mut add = |x: u32| *p += x;
    r = b;
    for _ in 0..n {
        add(1);
    }
    *r = 9;
}

#[verify::test]
pub fn results() {
    assert!(only_one(&[]).is_none());
    assert!(only_one(&[7]).unwrap() == 7);
    assert!(only_one(&[7, 8]).is_none());
    assert!(first_long(&[&[1], &[2, 3], &[4, 5, 6]], 1).unwrap()[0] == 2);
    assert!(first_long(&[&[1], &[2, 3]], 2).is_none());
    assert!(copy_positive(&[1, 0, 2]).is_err());
    let v = copy_positive(&[1, 4, 2]).unwrap();
    assert!(v.len() == 3 && v[0] == 1 && v[1] == 4 && v[2] == 2);
    let mut v = Vec::new();
    assert!(increasing(&mut v, &[4, 2, 9, 4, 11]) == 1004);
    assert!(v.len() == 4 && v[0] == 3 && v[1] == 4 && v[2] == 9 && v[3] == 1000);
    let mut total = 1;
    assert!(owns(&[10, 20], &mut total) == 7 && total == 31);
    assert!(owns(&[], &mut total) == 5 && total == 31);
    let mut a = 1;
    let mut b = 2;
    reassigned(&mut a, &mut b, 3);
    assert!(a == 4 && b == 9);
}

#[test]
fn native() {
    results();
}
