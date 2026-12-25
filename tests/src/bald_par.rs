//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! The functions of the crate `bald_par` which only pass the items of an
//! iterator on to a closure: a closure can write through a table of borrows
//! that it gets from them, also with a second loop inside.
//!
//! Lean rejects the instances of `Fn` for such closures. They are not in the
//! lakefile: the users of the crate replace these instances.
#![feature(register_tool)]
#![register_tool(charon)]

pub struct Par;
pub struct Items<'a, T>(&'a mut [T]);

impl Par {
    #[charon::opaque]
    pub fn iter_mut<'a, T>(&self, x: &'a mut [T]) -> Items<'a, T> {
        Items(x)
    }
}
impl<'a, T> Items<'a, T> {
    #[charon::opaque]
    pub fn for_each_par(self, f: impl FnMut(&'a mut T)) {
        self.0.iter_mut().for_each(f);
    }
}

pub fn clear(par: &Par, table: &mut [&mut [u32]]) {
    par.iter_mut(table).for_each_par(|row| {
        if row.len() > 1 {
            row[1] = 0;
        }
    });
}
pub fn nested(par: &Par, table: &mut [&mut [u32]]) {
    par.iter_mut(table)
        .for_each_par(|row| par.iter_mut(&mut **row).for_each_par(|x| *x = 1));
}
