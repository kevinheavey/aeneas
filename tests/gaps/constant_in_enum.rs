pub enum L<'a> { Listed(&'a [u64]), Other(u8) }
impl L<'_> { pub const NONE: Self = Self::Listed(&[]); }
pub struct Context<'a> { pub l: L<'a> }
pub fn use_it(c: &Context<'_>) -> bool { matches!(c.l, L::Other(_)) }
pub fn g() -> bool { use_it(&Context { l: L::NONE }) }
