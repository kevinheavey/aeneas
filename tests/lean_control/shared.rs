// Each branch leaves a shared loan in a different shape at the join.
pub struct Directory<'a> {
    pub rows: Vec<&'a mut [u8]>,
    pub lookup: Vec<u8>,
}

impl Directory<'_> {
    pub fn at(&self, i: usize) -> Option<&u8> {
        self.lookup.get(i)
    }
}

pub fn slot(dir: &Directory<'_>, index: usize, test: bool) -> u8 {
    let found = test && dir.at(index).is_some_and(|x| *x == 42);
    dir.lookup[index] | u8::from(found)
}

pub enum Tag {
    Live,
    Absent,
    Other(u64),
}

pub struct Row<'a> {
    pub key: &'a [u8],
    pub tag: Tag,
}

pub struct Bucket<'a> {
    pub keys: Vec<&'a [u8]>,
    pub tag: Tag,
}

pub fn concrete(row: &Row<'_>, x: u64) -> Option<u64> {
    (!matches!(row.tag, Tag::Absent)).then(|| x)
}

pub fn symbolic(row: &Bucket<'_>, x: u64) -> Option<u64> {
    (!matches!(row.tag, Tag::Absent)).then(|| x)
}

// The success arm keeps an element borrowed from a row. An attempted
// join would need to turn the remaining nested borrows into inputs.
pub struct Columns<'a, 'b> {
    pub rows: &'a [&'b mut [u8]],
}

pub fn entry(table: Columns<'_, '_>, file: usize, slot: Option<usize>) -> Option<u8> {
    let selected = if let Some(index) = slot
        && let Some(x) = table.rows[file].get(index)
    {
        Some((index, x))
    } else {
        None
    };
    match selected {
        Some((_, value)) => Some(*value),
        None => None,
    }
}
