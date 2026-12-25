//@ [!lean] skip
//@ [lean] known-failure
//! As in loop_static_borrows.rs, but the borrow in the value is mutable, and
//! [clear] writes through it.
pub enum Bytes {
    Fixed(&'static mut [u8]),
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

    pub fn clear(&mut self) {
        if let Bytes::Fixed(b) = self {
            b[0] = 0;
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
