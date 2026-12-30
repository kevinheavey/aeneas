//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins -filter-trait-methods
//! Loops over chains of iterator adapters which hold mutable borrows become loops over
//! the inner iterators.

pub mod a_chain {
    pub fn f(v: &mut [u32], w: &mut [u32]) { for p in v.iter_mut().chain(w.iter_mut()) { *p = 1; } }
}

pub mod a_filter {
    pub struct P { pub on: bool, pub n: u32 }
    pub fn f(v: &mut [P]) { for p in v.iter_mut().filter(|p| p.on) { p.n = 1; } }
}

pub mod a_filter_cap {
    pub struct P { pub on: bool, pub n: u32 }
    pub fn f(v: &mut [P], lim: u32) { for (i, p) in v.iter_mut().enumerate().filter(|(_, p)| p.n < lim) { p.n = i as u32; } }
}

pub mod a_filter_map {
    pub struct P { pub on: Option<u32>, pub n: u32 }
    pub fn f(v: &mut [P]) { for p in v.iter_mut().filter_map(|p| p.on.as_mut()) { *p = 1; } }
}

pub mod a_find {
    pub struct P { pub on: bool, pub n: u32 }
    pub fn f(v: &mut [P], k: u32) { if let Some(p) = v.iter_mut().find(|p| p.n == k) { p.on = true; } }
}

pub mod a_findret {
    pub struct P { pub on: bool, pub n: u32 }
    pub fn f(v: &mut [P], k: u32) -> Option<&mut P> { v.iter_mut().filter(|p| p.on).find(|p| p.n == k) }
}

pub mod a_flatmap {
    pub struct P { pub rows: Vec<u32> }
    pub fn f(v: &mut [P]) { for p in v.iter_mut().flat_map(|p| &mut p.rows) { *p = 1; } }
}

pub mod a_flatten {
    pub fn f(v: &mut [Option<u32>]) { for p in v.iter_mut().flatten() { *p = 1; } }
}

pub mod a_flatvec {
    pub fn f(v: &mut [Vec<u32>]) { for p in v.iter_mut().flatten() { *p = 1; } }
}

pub mod a_foreach_filter {
    pub struct P { pub on: bool, pub n: u32 }
    pub fn f(v: &mut [P], mut k: u32) -> u32 { v.iter_mut().filter(|p| p.on).for_each(|p| { k ^= p.n; p.n = k; }); k }
}

pub mod a_fromfn {
    pub fn f(v: &mut Vec<u32>, k: u32) -> Option<u32> { std::iter::from_fn(|| v.pop()).find(|&x| x != k) }
}

pub mod a_fromfn_for {
    pub fn f(v: &mut Vec<u32>, w: &mut Vec<u32>) { for x in std::iter::from_fn(|| v.pop()) { w.push(x); } }
}

pub mod a_fromfn_ret {
    pub fn words(data: &[u8]) -> impl Iterator<Item = u8> + '_ { let mut p = 0; std::iter::from_fn(move || { let b = *data.get(p)?; p += 1; Some(b) }) }
    pub fn f(data: &[u8]) -> usize { let mut n = 0; for b in words(data) { if b == 0 { break; } if n < 5 { n += 1; } } n }
}

pub mod a_map {
    pub struct P { pub on: bool, pub n: u32 }
    pub fn f(v: &mut [P]) { for p in v.iter_mut().map(|p| &mut p.n) { *p = 1; } }
}

pub mod a_mapcap {
    pub fn f(v: &[u32], w: &mut Vec<u32>) -> u32 { let mut s = 0; for x in v.iter().map(|x| { w.push(*x); *x ^ 1 }) { s ^= x; } s }
}

pub mod a_rev {
    pub fn f(v: &mut [u32]) { let mut k = 0; for p in v.iter_mut().rev() { *p = k; k = *p ^ 1; } }
}

pub mod a_skip {
    pub fn f(v: &mut [u32], n: usize) { for (i, p) in v.iter_mut().enumerate().skip(n) { *p = i as u32; } }
}

pub mod a_take {
    pub fn f(v: &mut [u32], n: usize) { for p in v.iter_mut().take(n) { *p = 1; } }
}

pub mod a_zipchain {
    pub fn f(v: &mut [u32], w: &mut [u32], x: &[u32]) { for (p, x) in v.iter_mut().chain(w).zip(x) { *p = *x; } }
}

pub mod z1 {
    pub fn a(xs: &[u32], ys: &mut Vec<u32>) { for (x, y) in xs.iter().zip(ys.iter_mut()) { if *y < 100 { *y = *x; } } }
}

pub mod z2 {
    pub fn b(xs: &[u32], ys: &mut Vec<u32>) { for (x, y) in xs.iter().zip(ys) { if *y < 100 { *y = *x; } } }
}

pub mod z3 {
    pub fn c(xs: &[u32], ys: &mut Vec<u32>) { for (x, y) in xs.iter().map(|&x| x as usize).zip(ys.iter_mut()) { if *y < 100 { *y = x as u32; } } }
}

pub mod z4 {
    fn s(xs: &[u32]) -> impl Iterator<Item=usize> + '_ { xs.iter().map(|&x| x as usize) }
    pub fn d(xs: &[u32], ys: &mut Vec<u32>) { for (x, y) in s(xs).zip(ys.iter_mut()) { if *y < 100 { *y = x as u32; } } }
}

pub mod r147z {
    #[derive(Clone, Copy)] pub struct Placement { off: u32, n: u32 }
    pub struct Slots { n: usize, live: Vec<u32> } impl Slots { pub fn sections(&self) -> impl Iterator<Item = usize> + '_ { self.live.iter().map(|&x| x as usize) } }
    pub struct P { slots: Slots, stored: Vec<Placement> }
    impl P { pub fn shift(&mut self, by: u32, stays: &[bool]) -> Option<()> { for (section, placement) in self.slots.sections().zip(&mut self.stored) { if !stays[section] { placement.off = placement.off.checked_add(by)?; } } Some(()) } }
}
