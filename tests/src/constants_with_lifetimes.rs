//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins -filter-trait-methods
//! Associated constants of a type with a lifetime have a value for every lifetime.

pub mod lconst {
    #[derive(Clone, Copy)] pub struct Rows<'a> { pub rows: &'a [u64], pub one: Option<&'a str> }
    impl<'a> Rows<'a> { pub const NONE: Self = Self { rows: &[], one: None }; pub const FEW: &'a [u32] = &[1, 2];
      pub fn or(self, b: bool) -> Self { if b { self } else { Self::NONE } } }
    pub fn constant() -> usize { let c = Rows::NONE; c.rows.len() + Rows::FEW.len() }
    pub fn choose<'a>(xs: &'a [u64], b: bool) -> Rows<'a> { if b { Rows { rows: xs, one: Some("a") } } else { Rows::NONE } }
    pub fn find<'a>(xs: &[Rows<'a>], k: usize) -> Rows<'a> { let mut r = Rows::NONE; for x in xs { if x.rows.len() == k { r = *x; } } r }
}

pub mod lstat {
    pub fn a<'a>(xs: &[&'a [u64]], k: usize) -> &'a [u64] { let mut r: &'a [u64] = &[]; for x in xs { if x.len() == k { r = *x; } } r }
    #[derive(Clone, Copy)] pub struct Rows<'a> { pub rows: &'a [u64], pub n: u32 }
    pub fn b<'a>(xs: &[Rows<'a>], k: usize) -> Rows<'a> { let mut r = Rows { rows: &[], n: 0 }; for x in xs { if x.rows.len() == k { r = *x; } } r }
    pub fn c<'a>(xs: &[Rows<'a>], k: usize) -> Option<&'a [u64]> { let mut r = None; for x in xs { if x.rows.len() == k { r = Some(x.rows); } } r }
}

pub mod r142 {
    #[derive(Clone, Copy)] pub struct Rows<'a> { pub rows: &'a [u64] }
    impl Rows<'_> { pub const NONE: Self = Self { rows: &[] }; }
    pub fn constant() -> usize { let c = Rows::NONE; c.rows.len() }
}

pub mod g137_0 {
    pub enum L<'a> { Listed(&'a [u64]), Other(u8) }
    impl L<'_> { pub const NONE: Self = Self::Listed(&[]); }
    pub struct Context<'a> { pub l: L<'a> }
    pub fn use_it(c: &Context<'_>) -> bool { matches!(c.l, L::Other(_)) }
    pub fn g() -> bool { use_it(&Context { l: L::NONE }) }
}

pub mod g180_1 {
    #[derive(Clone, Copy)] pub enum Sym<'l> { Def(&'l [u8]), Undef(&'l [u8]) }
    pub struct Src<'l> { pub m: &'l [u32], pub r: &'l [Sym<'l>] }
    #[derive(Clone, Copy)] pub enum Rows<'l> { Ready(&'l [Sym<'l>]), Deferred(&'l Src<'l>) }
    pub struct O<'l>(pub &'l [u32]);
    pub struct R<'l>(pub &'l [u32]);
    impl<'l> R<'l> { pub const EMPTY: Self = Self(&[]); }
    pub fn w2() -> usize { R::EMPTY.0.len() }
}
