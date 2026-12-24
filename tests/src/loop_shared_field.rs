//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! A structure with a shared and a mutable borrow goes through a loop. When the
//! loop gives the structure back, the field with the shared borrow is ignored.

pub struct Scan<'a> {
    names: &'a [u8],
    lengths: &'a mut [u32],
    next: usize,
}
impl<'a> Scan<'a> {
    pub fn new(names: &'a [u8], lengths: &'a mut [u32]) -> Result<Self, ()> {
        if names.len() != lengths.len() {
            return Err(());
        }
        Ok(Scan { names, lengths, next: 0 })
    }
    pub fn step(&mut self) -> Result<(), ()> {
        if self.next >= self.names.len() {
            return Err(());
        }
        self.next += 1;
        Ok(())
    }
    pub fn finish(self) -> usize {
        self.next
    }
}
pub fn walk(names: &[u8], lengths: &mut [u32]) -> Result<usize, ()> {
    let mut scan = Scan::new(names, lengths)?;
    let mut i = 0;
    while i < names.len() {
        scan.step()?;
        i += 1;
    }
    Ok(scan.finish())
}
