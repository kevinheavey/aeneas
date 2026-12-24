//@ [!lean] skip
//@ [lean] known-failure
//! The type behind the `impl Fn` stays unknown here: another impl can choose its own.
pub trait Make {
    fn make<T: Copy>(&self, x: T) -> impl Fn(u32) -> T;
}
pub fn call<M: Make>(m: &M) -> u8 {
    let f = m.make(3u8);
    f(1)
}
