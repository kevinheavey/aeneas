//@ [!lean] skip
//@ [lean] known-failure
//! The value inside the loan borrows from a named lifetime: it is not copied.
pub enum Bytes<'d> {
    Fixed(&'d [u8]),
    Owned(Vec<u8>),
}
impl<'d> Bytes<'d> {
    #[inline(never)]
    pub fn get(&self) -> &[u8] {
        match self {
            Bytes::Fixed(b) => b,
            Bytes::Owned(b) => b,
        }
    }
}
pub struct File<'d> {
    pub data: Bytes<'d>,
    pub outputs: Vec<u32>,
}
#[inline(never)]
fn section<'a>(data: &'a [u8], at: &'a u32, ops: &mut Vec<&'a [u8]>) -> Result<(), u32> {
    if *at > 3 {
        return Err(*at);
    }
    ops.push(data);
    Ok(())
}
pub fn files<'a>(files: &'a [File<'a>], ops: &mut Vec<&'a [u8]>) -> Result<(), u32> {
    for file in files {
        for s in &file.outputs {
            section(file.data.get(), s, ops)?;
        }
    }
    Ok(())
}
