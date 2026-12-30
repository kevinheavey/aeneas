#[derive(Clone, Copy)] pub enum Sym<'l> { Def(&'l [u8]), Undef(&'l [u8]) }
pub struct Src<'l> { pub m: &'l [u32], pub r: &'l [Sym<'l>] }
#[derive(Clone, Copy)] pub enum Rows<'l> { Ready(&'l [Sym<'l>]), Deferred(&'l Src<'l>) }
pub struct O<'l>(pub &'l [u32]);
pub enum V<'a, 'l> { Object(&'a O<'l>), Summary { name: &'l str, syms: Rows<'l>, lazy: bool } }
pub trait Input<'l> { fn view(&self) -> V<'_, 'l>; }
pub fn z5<'l, T: Input<'l>>(f: &T) -> usize {
    let syms = match f.view() { V::Summary { syms, lazy: true, .. } => syms, V::Object(_) | V::Summary { .. } => Rows::Ready(&[]) };
    match syms { Rows::Ready(r) => r.len(), Rows::Deferred(s) => s.m.len() }
}
