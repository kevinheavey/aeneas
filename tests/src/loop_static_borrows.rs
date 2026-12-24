//@ [!lean] skip
//! The files hold a value which borrows from the program itself. A nested loop
//! keeps borrows from inside this value.
pub enum Bytes {
    Fixed(&'static [u8]),
    Owned(Vec<u8>),
}
impl Bytes {
    #[inline(never)]
    pub fn get(&self) -> &[u8] {
        match self {
            Bytes::Fixed(b) => b,
            Bytes::Owned(b) => b,
        }
    }
}
pub struct File {
    pub data: Bytes,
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
pub fn files<'a>(files: &'a [File], ops: &mut Vec<&'a [u8]>) -> Result<(), u32> {
    for file in files {
        for s in &file.outputs {
            section(file.data.get(), s, ops)?;
        }
    }
    Ok(())
}
