//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Function items without parameters, as values

pub fn empty(b: bool) -> Option<Vec<u32>> {
    b.then(Vec::new)
}
