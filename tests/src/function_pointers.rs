//@ [!lean] skip
//! Function pointers are functions in the result monad
pub type Hinter = fn(u32, &[u8]) -> u32;
#[derive(Clone, Copy)]
pub struct Inputs<'a> {
    pub name: &'a [u8],
    pub hinter: Option<&'a (bool, Hinter)>,
}
pub fn run(i: Inputs<'_>, x: u32) -> u32 {
    match i.hinter {
        Some((_, h)) => h(x, i.name),
        None => 0,
    }
}
fn one(x: u32, y: &[u8]) -> u32 {
    if y.is_empty() {
        x
    } else {
        1
    }
}
pub fn use_it(n: &[u8]) -> u32 {
    run(
        Inputs {
            name: n,
            hinter: Some(&(true, one)),
        },
        3,
    )
}
pub fn arg(f: fn(u32) -> u32, x: u32) -> u32 {
    f(x)
}
fn inc(x: u32) -> u32 {
    x + 1
}
pub fn pass(x: u32) -> u32 {
    arg(inc, x)
}
pub enum Kind {
    A,
    B(u32),
}
pub struct Hinted<'a> {
    pub f: fn(u32) -> Kind,
    pub g: fn(&[u8]) -> bool,
    pub name: &'a [u8],
}
fn mk(x: u32) -> Kind {
    if x == 0 {
        Kind::A
    } else {
        Kind::B(x)
    }
}
pub fn make<'a>(name: &'a [u8]) -> Hinted<'a> {
    Hinted {
        f: mk,
        g: |x| x.is_empty(),
        name,
    }
}
pub fn use_h(h: &Hinted<'_>, x: u32) -> u32 {
    if (h.g)(h.name) {
        0
    } else {
        match (h.f)(x) {
            Kind::A => 1,
            Kind::B(y) => y,
        }
    }
}
pub fn slot(kind: fn(u32) -> Kind, xs: &[u32]) -> u32 {
    let mut n = 0;
    for &x in xs {
        if let Kind::B(_) = kind(x) {
            n = x;
        }
    }
    n
}
pub fn ctor(xs: &[u32]) -> u32 {
    slot(Kind::B, xs)
}
pub fn pick(b: bool) -> fn(u32) -> u32 {
    if b {
        inc
    } else {
        |x| x
    }
}
