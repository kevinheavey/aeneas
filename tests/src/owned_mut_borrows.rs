//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins -filter-trait-methods
//! Structures which hold a mutable borrow of a structure that itself borrows.

pub mod owned {
    pub struct Timer { total: u64 }
    impl Timer { pub fn phase(&mut self, n: u64) { self.total += n; } }
    pub struct Run<'r> { opts: &'r [u32], timer: &'r mut Timer, rows: Vec<u32>, eager: usize }
    pub struct Round<'x, 'r> { run: &'x mut Run<'r>, first: bool }
    pub trait Steps { fn step(&mut self, n: u32) -> bool; fn eager(&self) -> usize; }
    impl<'x, 'r> Steps for Round<'x, 'r> {
        fn step(&mut self, n: u32) -> bool {
            let run = &mut *self.run;
            if n == 0 { return false; }
            run.timer.phase(n as u64);
            run.rows.push(n);
            for &o in run.opts { if o == n { run.eager += 1; } }
            self.first = false;
            true
        }
        fn eager(&self) -> usize { let run = &*self.run; run.eager }
    }
    pub fn rounds<S: Steps>(s: &mut S, xs: &[u32]) -> usize { for &x in xs { if !s.step(x) { break; } } s.eager() }
    fn note(run: &mut Run<'_>, n: u64) { run.timer.phase(n); run.eager = 0; }
    pub fn both(run: &mut Run<'_>, n: u64) { note(run, n); if n > 3 { note(run, 1); } }
}

pub mod ext {
    use std::collections::{HashMap, HashSet};
    pub struct Names<'a> { all: Vec<&'a str> }
    impl<'a> Names<'a> { pub fn intern(&mut self, n: &'a str) -> usize { self.all.push(n); self.all.len() - 1 } }
    pub fn sets<'a>(names: &mut Names<'a>, roots: &[&'a str], needed: &mut HashSet<usize>) -> bool { needed.extend(roots.iter().map(|n| names.intern(n))); needed.insert(3) }
    pub fn maps<'a>(names: &mut Names<'a>, roots: &[&'a str], needed: &mut HashMap<usize, u32>) -> bool { needed.extend(roots.iter().map(|n| (names.intern(n), 1u32))); needed.insert(3, 4).is_some() }
    pub fn vecs<'a>(names: &mut Names<'a>, roots: &[&'a str], needed: &mut Vec<usize>) { needed.extend(roots.iter().map(|n| names.intern(n))); needed.extend(roots.iter().map(|n| names.intern(n))); }
}

pub mod g134_0 {
    pub struct Run<'r> { pub timer: &'r mut usize, pub cursor: usize }
    pub struct Round<'x, 'r> { pub run: &'x mut Run<'r> }
    impl Round<'_, '_> {
        pub fn widen(&mut self) -> bool { self.run.cursor += 1; self.run.cursor > 3 }
    }
}
