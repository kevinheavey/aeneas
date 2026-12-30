//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins -filter-trait-methods
//! Types that Lean can't infer, names of the library, and trait methods whose outputs
//! come in another order than in the trait.

pub mod annot {
    pub fn name(a: u32) -> u64 { if a > 7 { panic!() } a as u64 }
    pub fn f(b: bool, c: bool, a: u32) -> Result<u64, u32> {
        let o: Option<Option<u64>> = if b { if c { None } else { Some(None) } } else { None };
        let r = match o { None => Err(Some(name(a))), Some(n) => Err(n) };
        let q: Result<u32, Option<u64>> = match r { Ok(x) => Ok(x), Err(e) => Err(e) };
        match q { Ok(x) => Err(x), Err(None) => Ok(0), Err(Some(x)) => Ok(x) }
    }
}

pub mod bn {
    pub mod not { pub trait Bool { fn not(self) -> bool; }
      pub struct Result { pub a: u32 }
      impl Result { pub fn get(&self) -> u32 { if self.a > 3 { panic!() } self.a } }
      impl Bool for bool { fn not(self) -> bool { !self } } }
    pub fn f(x: bool) -> bool { not::Bool::not(x) }
    pub fn g(x: not::Result) -> u32 { x.get() }
}

pub mod top {
    pub struct Result { pub a: u32 }
    impl Result { pub fn get(&self, b: bool) -> u32 { if self.a > 3 || b { panic!() } self.a } }
    pub struct Bool { pub a: u32 }
    impl Bool { pub fn get(&self, b: bool, s: &[u8]) -> bool { if self.a > 3 || b { panic!() } b } }
}

pub mod t_order1 {
    pub trait Steps<'a> { fn reject(&mut self, objects: &mut [u32], i: usize); fn go(&mut self, k: &mut u32) -> bool; }
    pub struct Round { pub n: u32 }
    impl<'a> Steps<'a> for Round { fn reject(&mut self, objects: &mut [u32], i: usize) { self.n = 1; objects[i] = 2; } fn go(&mut self, k: &mut u32) -> bool { *k = self.n; true } }
}

pub mod t_order3 {
    pub struct O<'a> { pub s: &'a str, pub n: u32 }
    pub trait Steps<'a> { fn reject(&mut self, objects: &mut [O<'a>], i: usize); fn go(&mut self, k: &mut O<'a>) -> bool; }
    pub struct Round<'a> { pub n: u32, pub s: &'a str }
    impl<'a> Steps<'a> for Round<'a> { fn reject(&mut self, objects: &mut [O<'a>], i: usize) { self.n = 1; objects[i].s = self.s; } fn go(&mut self, k: &mut O<'a>) -> bool { k.n = self.n; true } }
}

pub mod t_order4 {
    pub trait Steps<'a> { fn go(&mut self, a: &mut &'a u32, b: &mut u32, c: &mut &'a u32) -> bool; }
    impl<'a> Steps<'a> for u32 { fn go(&mut self, a: &mut &'a u32, b: &mut u32, c: &mut &'a u32) -> bool { *b = *self; *self = **a; *c = *a; true } }
    pub struct W<'a>(pub &'a u32);
    impl<'a> Steps<'a> for W<'a> { fn go(&mut self, a: &mut &'a u32, b: &mut u32, c: &mut &'a u32) -> bool { *b = *self.0; self.0 = a; *c = *a; true } }
}
