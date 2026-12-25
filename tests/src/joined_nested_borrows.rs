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

pub struct Names<'l> {
    pub list: Option<Vec<&'l [u8]>>,
    pub map: Vec<(&'l [u8], u32)>,
}
impl<'l> Names<'l> {
    /// The same with two lifetimes, and with closures
    pub fn keys(&self) -> impl Iterator<Item = &&'l [u8]> + '_ {
        let listed = self.list.as_ref().map(|list| list.iter());
        let walked = self
            .list
            .is_none()
            .then(|| self.map.iter().map(|(key, _)| key));
        listed
            .into_iter()
            .flatten()
            .chain(walked.into_iter().flatten())
    }
}
pub fn key_lengths(names: &Names<'_>) -> usize {
    let mut n = 0;
    for key in names.keys() {
        n = n * 10 + key.len();
    }
    n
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
    let mut list: Vec<&[u8]> = Vec::new();
    list.push(&[1]);
    list.push(&[1, 2, 3]);
    let mut map: Vec<(&[u8], u32)> = Vec::new();
    map.push((&[4, 5], 9));
    let mut names = Names {
        list: Some(list),
        map,
    };
    assert!(key_lengths(&names) == 13);
    names.list = None;
    assert!(key_lengths(&names) == 2);
    let mut v = Vec::new();
    v.push(Part { size: None });
    v.push(Part { size: Some(6) });
    assert!(total(Some(&v)) == 7);
}

#[test]
fn native() {
    results();
}
