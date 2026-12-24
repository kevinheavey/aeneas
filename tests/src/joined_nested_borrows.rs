//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Paths which leave an enumeration in different variants, one of which holds
//! nested shared borrows, and an iterator over such an enumeration.
#![feature(register_tool)]
#![register_tool(verify)]

pub fn lengths(out: &mut Vec<usize>, m: Option<(&[&[u8]], &[Option<&u8>])>) {
    if let Some((s, e)) = m {
        out.push(s.len() + e.len());
    }
    out.push(1);
}
/// The value is used again after the paths join.
pub fn twice<'l>(out: &mut Vec<usize>, m: Option<&'l [&'l [u8]]>) -> usize {
    if let Some(s) = m {
        out.push(s.len());
    }
    out.push(1);
    match m {
        Some(x) => x[0].len(),
        None => 0,
    }
}
pub struct Part {
    pub size: Option<u32>,
}
/// Charon doesn't name all the lifetimes of the output type.
fn sizes<'a>(v: Option<&'a Vec<Part>>) -> impl Iterator<Item = u32> + 'a {
    v.into_iter().flatten().map(|p| match p.size {
        Some(x) => x,
        None => 1,
    })
}
pub fn total(v: Option<&Vec<Part>>) -> u32 {
    let mut sum = 0;
    for x in sizes(v) {
        sum += x;
    }
    sum
}

#[verify::test]
pub fn results() {
    let mut out = Vec::new();
    lengths(&mut out, None);
    lengths(&mut out, Some((&[&[1], &[2]], &[None])));
    assert!(out.len() == 3 && out[0] == 1 && out[1] == 3 && out[2] == 1);
    assert!(twice(&mut out, None) == 0);
    assert!(twice(&mut out, Some(&[&[1, 2], &[2]])) == 2);
    assert!(out.len() == 6 && out[4] == 2);
    assert!(total(None) == 0);
    let mut v = Vec::new();
    v.push(Part { size: None });
    v.push(Part { size: Some(6) });
    assert!(total(Some(&v)) == 7);
}

#[test]
fn native() {
    results();
}
