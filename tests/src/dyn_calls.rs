//@ [!lean] skip
//! Calls through dynamic traits
pub trait Show {
    fn show(&self, x: u32) -> u32;
}
pub struct A(u32);
impl Show for A {
    fn show(&self, x: u32) -> u32 {
        self.0 ^ x
    }
}
pub fn call(d: &dyn Show) -> u32 {
    d.show(1)
}
pub fn mk(n: u32) -> u32 {
    call(&A(n))
}
pub fn cb(f: &dyn Fn(u32) -> u32) -> u32 {
    f(1)
}
pub fn cb2(y: u32) -> u32 {
    cb(&|x| x ^ y)
}
pub struct St {
    pub f: Option<Box<dyn Show>>,
    pub n: u32,
}
pub fn st(s: &St) -> u32 {
    match &s.f {
        Some(f) => f.show(s.n),
        None => 0,
    }
}
pub fn cs(f: &(dyn Fn(&[u8]) -> bool + Sync), xs: &[u8]) -> bool {
    f(xs)
}
pub fn cs2(ys: &[u8], xs: &[u8]) -> bool {
    cs(&|x| x.len() == ys.len(), xs)
}
pub fn cm(f: &mut dyn FnMut(u32), n: u32) {
    let mut i = 0;
    while i < n {
        f(i);
        i += 1;
    }
}
pub fn gn<F: Fn(u32) -> u32 + ?Sized>(f: &F) -> u32 {
    f(4)
}
pub fn cg(f: &dyn Fn(u32) -> u32) -> u32 {
    gn(f)
}
pub struct Cy<'a> {
    a: &'a [u32],
    n: u32,
}
pub fn cx(c: &Cy<'_>, k: &[u8]) -> bool {
    cs(&|x| x.len() == c.a.len() + c.n as usize, k)
}
pub fn reborrow(f: &(dyn Fn(&[u8]) -> bool + Sync), xs: &[u8]) -> bool {
    let f: &dyn Fn(&[u8]) -> bool = f;
    f(xs)
}
