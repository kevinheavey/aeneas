pub struct Reads { pub references: Vec<(u64, usize)> }
#[derive(Default)]
pub struct M { roots: Vec<usize> }
impl M {
    pub fn add(&mut self, roots: impl IntoIterator<Item = usize>) { for id in roots { self.roots.push(id); } }
}
pub fn walk(mut reads: Reads) -> M {
    let mut m = M::default();
    while let Some(event) = reads.references.last().map(|r| r.0) {
        let roots = std::iter::from_fn(|| {
            reads.references.last().filter(|read| read.0 == event)?;
            reads.references.pop().map(|(_, id)| id)
        });
        m.add(roots);
    }
    m
}
