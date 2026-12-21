//@ [!lean] skip
//@ [lean] known-failure
// The returned reference keeps a second borrow of the last label alive.
// The interpreter may remove a closed pair of projections when only a
// scalar field changes. It must keep this escaping borrow or reject it.

pub struct Entry<'a> {
    pub label: &'a str,
    pub selected: bool,
}

pub fn select_last<'a>(entries: &mut [Entry<'a>]) -> Option<&'a str> {
    let mut last = None;
    for entry in entries {
        last = Some(entry.label);
        entry.selected = true;
    }
    last
}
