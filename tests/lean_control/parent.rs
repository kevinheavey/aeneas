// Indexing this vector introduces two related region abstractions.
// The pattern alternatives can end the outer borrow differently.
// The child still names its parent when the branches reconverge.
pub enum Origin {
    Local,
    Shared { tag: u8 },
}

pub struct Entry<'a> {
    pub label: &'a [u8],
    pub origin: Origin,
}

pub fn choose(entries: &Vec<Entry<'_>>, index: usize, test: bool) -> u64 {
    if test && matches!(entries[index].origin, Origin::Shared { tag: 2 | 10 }) {
        return 0;
    }
    7
}
