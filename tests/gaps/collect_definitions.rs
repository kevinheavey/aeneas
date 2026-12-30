#![no_std] extern crate alloc; use alloc::vec::Vec;
#[derive(Clone, Copy)] pub struct Entry<'t> { pub n: &'t usize }
pub struct Table { pub names: Vec<usize> }
impl Table { pub fn entry(&self, k: &[u8]) -> Option<Entry<'_>> { self.names.get(k.len()).map(|n| Entry { n }) } }
pub struct Defs<'l> { pub keys: Vec<&'l [u8]> }
impl<'l> Defs<'l> {
    pub fn for_each_key(&self, end: usize, mut visit: impl FnMut(&'l [u8], usize)) { let mut i = 0; while i < end { visit(self.keys[i], i); i += 1; } }
}
pub fn probe<'l, 't>(defs: &Defs<'l>, table: &'t Table, limit: usize) -> Vec<(Entry<'t>, &'l [u8], usize)> {
    let mut hits = Vec::new();
    defs.for_each_key(4, |key, index| { if key.len() <= limit && let Some(target) = table.entry(key) { hits.push((target, key, index)); } });
    hits
}
