//@ [!lean] skip
//! The iterator has exclusive access to the records. The text on each
//! record is shared and lives longer than any of those mutable borrows.
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Entry<'a> {
    pub label: &'a str,
    pub alias: Option<&'a str>,
    pub selected: bool,
}

pub fn select_all(entries: &mut [Entry<'_>], enabled: bool) {
    if enabled {
        for entry in entries {
            entry.selected = true;
        }
    }
}

#[verify::test]
pub fn distinct_labels() {
    let mut entries = [
        Entry {
            label: "left",
            alias: Some("L"),
            selected: false,
        },
        Entry {
            label: "right",
            alias: None,
            selected: true,
        },
    ];
    select_all(&mut entries, false);
    assert!(!entries[0].selected);
    select_all(&mut entries, true);
    assert!(entries[0].selected && entries[1].selected);
    assert!(entries[0].label == "left");
    assert!(entries[1].label == "right");
    assert!(entries[0].alias.unwrap() == "L");
    assert!(entries[1].alias.is_none());
}

#[cfg(test)]
#[test]
fn native() {
    distinct_labels();
    select_all(&mut [], true);
}
