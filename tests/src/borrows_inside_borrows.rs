//@ [!lean] skip
//! Loops which keep shared borrows that come from inside other shared borrows.
#[derive(Clone, Copy)]
pub struct Data<'l> {
    pub value: Option<&'l [u8]>,
    pub weak: bool,
}
/// References to the elements themselves.
pub fn collect<'l>(rows: &'l [Data<'l>]) -> Vec<&'l Data<'l>> {
    let mut all = Vec::new();
    for i in 0..rows.len() {
        all.push(&rows[i]);
    }
    all
}
pub struct Rows<'l> {
    rows: &'l [u8],
    names: Option<&'l [u16]>,
}
impl<'l> Rows<'l> {
    fn at(&self, i: usize) -> &'l [u8] {
        &self.rows[i..]
    }
}
/// The method borrows from a field of its argument.
pub fn suffixes<'l>(r: &Rows<'l>, n: usize) -> Vec<&'l [u8]> {
    let mut out = Vec::new();
    for i in 0..n {
        let x = r.at(i);
        out.push(x);
    }
    out
}
pub struct Scan<'l> {
    pub parts: &'l [u64],
}
impl<'l> Scan<'l> {
    fn shard(&self, s: usize) -> &'l [u64] {
        let parts = self.parts;
        if s < 1 { parts } else { &parts[..0] }
    }
}
pub fn gather<'l>(tables: &[usize], scanned: &[Scan<'l>], shard: usize) -> Vec<u64> {
    let mut all: Vec<u64> = Vec::new();
    for &section in tables {
        for part in scanned[section].shard(shard) {
            all.push(*part);
        }
    }
    all
}
#[derive(Clone, Copy)]
pub struct Local<'l> {
    rows: &'l [u8],
    owners: Option<&'l [u16]>,
}
fn put<'l>(
    l: Local<'l>,
    i: usize,
    f: &impl Fn(usize) -> &'l Data<'l>,
    all: &mut Vec<&'l Data<'l>>,
) {
    if l.rows[i] == 0 {
        all.push(f(i));
    }
}
pub fn choose<'l>(l: Local<'l>, f: impl Fn(usize) -> &'l Data<'l>, n: usize) -> Vec<&'l Data<'l>> {
    let mut all = Vec::new();
    for i in 0..n {
        put(l, i, &f, &mut all);
    }
    all
}
