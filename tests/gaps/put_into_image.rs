pub struct Image<'a> { bytes: &'a mut [u8] }
impl Image<'_> { pub fn put(&mut self, at: usize, w: u8) { self.bytes[at] = w; } }
pub fn f(out: &mut Image<'_>, base: usize) {
    let mut put = |at: usize| out.put(base + at, 1);
    put(0);
    put(8);
}
