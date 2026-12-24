//@ [!lean] skip
//@ [lean] known-failure
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins
//! Loops and conditions which keep a value borrowed from inside a shared
//! borrow. Only [by_value] translates today.
#[derive(Clone, Copy)]
pub enum Rows<'a> { Full(&'a [u32]), Compact(&'a [u16]) }
impl<'a> Rows<'a> {
    pub fn len(self) -> usize { match self { Rows::Full(r) => r.len(), Rows::Compact(r) => r.len() } }
    pub fn at(self, i: usize) -> u32 { match self { Rows::Full(r) => r[i], Rows::Compact(r) => r[i] as u32 } }
}
pub struct Eh<'a> { pub names: &'a [u8] }
pub struct Common<'a> { pub flags: &'a [u8], pub eh: Option<&'a Eh<'a>> }
pub struct Cx<'a> { pub common: &'a Common<'a>, pub globals: &'a [u32], pub sizes: &'a [u64] }
/// The loop keeps a reference to a value that holds borrows.
pub fn by_reference(rows: &Rows<'_>, out: &mut Vec<u32>) {
    let mut i = 0;
    while i < rows.len() {
        out.push(rows.at(i));
        i += 1;
    }
}
/// Passing the value itself works.
pub fn by_value(rows: Rows<'_>, out: &mut Vec<u32>) {
    let mut i = 0;
    while i < rows.len() {
        out.push(rows.at(i));
        i += 1;
    }
}
fn find<'a>(cx: &Cx<'a>, i: usize) -> Result<&'a u64, u32> { if i < cx.sizes.len() { Ok(&cx.sizes[i]) } else { Err(1) } }
/// A condition where only one side borrows from the context.
pub fn condition(cx: &Cx<'_>, i: usize, out: &mut Vec<u32>) -> Result<(), u32> {
    let size = find(cx, i)?;
    let before = out.len();
    out.push(*size as u32);
    let fine = cx.common.flags[i] != 0 || out.len() == before;
    if !fine { return Err(2); }
    Ok(())
}
pub fn scratch(rows: Rows<'_>, out: &mut Vec<u32>) {
    let mut last: Option<&Rows<'_>> = None;
    let mut i = 0;
    while i < rows.len() {
        if last.is_none() { last = Some(&rows); }
        out.push(rows.at(i));
        i += 1;
    }
}
pub fn sections(cx: &Cx<'_>, n: usize, out: &mut Vec<u32>) -> Result<(), u32> {
    for i in 0..n {
        if cx.globals[i] == 0 { continue; }
        if cx.globals[i] == 1 { condition(cx, i, out)?; continue; }
        let size = find(cx, i)?;
        out.push(*size as u32);
        if !((*size != 0) | (out.len() == 0)) { return Err(3); }
    }
    Ok(())
}
