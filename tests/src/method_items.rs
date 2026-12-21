//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Record<'a> {
    pub label: &'a str,
    pub active: bool,
}

impl<'a> Record<'a> {
    pub fn label(self) -> &'a str {
        self.label
    }

    pub fn errors(self) -> [(bool, &'static str); 2] {
        [(self.active, "active"), (self.label.is_empty(), "empty")]
    }
}

pub fn name(input: Option<Record<'_>>) -> Option<&str> {
    input.map(Record::label)
}

pub fn issues(input: Option<Record<'_>>) -> [(bool, &'static str); 2] {
    input.map(Record::errors).unwrap_or([(false, ""); 2])
}

pub struct Pair<'a, 'b, T> {
    pub left: &'a T,
    pub right: &'b T,
}

impl<'a, 'b, T> Pair<'a, 'b, T> {
    pub fn right(self) -> &'b T {
        self.right
    }
}

pub fn other<'a, 'b, T>(input: Option<Pair<'a, 'b, T>>) -> Option<&'b T> {
    input.map(Pair::right)
}

#[verify::test]
pub fn read() {
    let r = Record {
        label: "abc",
        active: false,
    };
    assert!(name(Some(r)).unwrap() == "abc");
    assert!(name(None).is_none());
    let row = issues(Some(Record {
        label: "",
        active: true,
    }));
    assert!(row[0].0 && row[1].0);
    assert!(row[1].1 == "empty");
    assert!(!issues(None)[0].0);
    assert!(
        *other(Some(Pair {
            left: &1u8,
            right: &7u8
        }))
        .unwrap()
            == 7
    );
}

#[test]
fn rust_items() {
    read();
}
