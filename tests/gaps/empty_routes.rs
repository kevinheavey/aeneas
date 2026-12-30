#[derive(Clone, Copy)] pub enum Sym<'l> { Def(&'l [u8]), Undef(&'l [u8]) }
pub struct Src<'l> { pub m: &'l [u32], pub r: &'l [Sym<'l>] }
#[derive(Clone, Copy)] pub enum Rows<'l> { Ready(&'l [Sym<'l>]), Deferred(&'l Src<'l>) }
pub struct O<'l>(pub &'l [u32]);
pub struct R<'l>(pub &'l [u32]);
impl<'l> R<'l> { pub const EMPTY: Self = Self(&[]); }
pub fn w2() -> usize { R::EMPTY.0.len() }
