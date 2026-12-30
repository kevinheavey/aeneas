pub struct D { c: Vec<(usize, u64)> }
impl D {
    fn listed(&self, id: usize, slot: usize, fallback: &[usize]) -> impl Iterator<Item = u64> + '_ {
        self.c.iter().map(|m| m.1)
    }
    pub fn after(&self, id: usize, reader: (usize, u64), fallback: &[usize]) -> Option<(usize, u64)> {
        let listed = [Some(id), None].into_iter().flatten().flat_map(|id| self.listed(id, reader.0, fallback));
        listed.filter(|&offset| offset > reader.1).min().map(|offset| (reader.0, offset))
    }
}
