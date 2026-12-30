pub struct C { rows: Vec<Vec<usize>>, members: Vec<(usize, u64)> }
impl C {
    fn get(&self, slot: &usize) -> Option<&Vec<usize>> { self.rows.get(*slot) }
    pub fn providers(&self, first: Option<(usize, u64)>) -> impl Iterator<Item = (usize, u64)> + '_ {
        let stored = self.members.iter().copied();
        let repeats = |(slot, at)| self.get(&slot).into_iter().flatten().map(move |&repeat| (repeat, at));
        stored.clone().chain(first.into_iter().chain(stored).flat_map(repeats))
    }
}
