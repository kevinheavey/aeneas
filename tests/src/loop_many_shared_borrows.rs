//@ [!lean] skip
//! A loop passes on more than three shared borrows with one lifetime.

#[derive(Clone, Copy)]
pub struct Source<'a>(&'a [u8], &'a [u8], &'a [u8], &'a [u8]);

fn push<'a>(source: Source<'a>, i: usize, out: &mut Vec<&'a [u8]>) {
    out.push(if i == 0 { source.0 } else { source.3 });
}

fn push_all<'a>(a: &'a u8, b: &'a u8, c: &'a u8, d: &'a u8, out: &mut Vec<&'a u8>) {
    out.push(a);
    out.push(b);
    out.push(c);
    out.push(d);
}

pub fn in_struct<'a>(source: Source<'a>, out: &mut Vec<&'a [u8]>) {
    for i in 0..source.0.len() {
        push(source, i, out);
    }
}

pub fn apart<'a>(a: &'a u8, b: &'a u8, c: &'a u8, d: &'a u8, n: usize, out: &mut Vec<&'a u8>) {
    for _ in 0..n {
        push_all(a, b, c, d, out);
    }
}
