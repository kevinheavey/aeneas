//@ [!lean] skip
//! A loop over `&mut [Hit<'_>]` which advances an iterator over a borrowed
//! field. At the end of an iteration, the calls to `iter` and `next` still keep
//! the field, although nobody uses the iterator anymore.

pub struct Hit<'a> {
    pub name: &'a [u8],
    pub key: Option<(u64, u32)>,
}

pub fn first(hits: &mut [Hit<'_>]) {
    for hit in hits {
        let mut it = hit.name.iter();
        it.next();
        if let Some(&x) = it.next() {
            hit.key = Some((x as u64, 2));
        }
    }
}

pub fn after_dot(hits: &mut [Hit<'_>], n: usize) {
    for hit in hits {
        let rest = &hit.name[n..];
        if let Some(dot) = rest.iter().position(|&b| b == b'.') {
            let name = &rest[dot + 1..];
            hit.key = Some((name[0] as u64, name.len() as u32));
        }
    }
}

/// The new value of the field borrows from the old one
pub fn shorten(hits: &mut [Hit<'_>]) {
    for hit in hits {
        if let Some(dot) = hit.name.iter().position(|&b| b == b'.') {
            hit.name = &hit.name[dot..];
        }
    }
}
