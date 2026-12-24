//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! `?` returns early from a function whose result holds a mutable borrow. The
//! error case has the type of that result but it borrows nothing.

pub struct Rows<'l>(&'l mut [u32]);
impl<'l> Rows<'l> {
    pub fn scan<E>(slots: &'l mut [u32], mut entries: impl Iterator<Item = Result<u32, E>>) -> Result<Self, E> {
        for slot in &mut *slots {
            let value = entries.next().expect("missing")?;
            *slot = value;
        }
        assert!(entries.next().is_none());
        Ok(Self(slots))
    }
}
