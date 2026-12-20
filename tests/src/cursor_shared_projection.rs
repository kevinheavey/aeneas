//@ [!lean] skip
//! A branch can refresh the slice inside a mutable cursor. Returning the
//! cursor must leave both longer shared lifetimes live and independent.
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Cursor<'a, 'b, 'c> {
    pub rows: &'a [(&'b str, &'c str)],
    pub at: usize,
}

impl<'a, 'b, 'c> Cursor<'a, 'b, 'c> {
    pub fn read(&mut self) -> Option<(&'b str, &'c str)> {
        let row = *self.rows.get(self.at)?;
        self.at += 1;
        Some(row)
    }

    pub fn diagonal(&mut self) -> Option<(&'b str, &'c str)> {
        Some((self.read()?.0, self.read()?.1))
    }
}

#[verify::test]
pub fn read_twice() {
    let mut c = Cursor {
        rows: &[("a", "b"), ("c", "d")],
        at: 0,
    };
    assert!(c.diagonal().is_some());
    assert!(c.at == 2);
    assert!(c.read().is_none());
    assert!(c.at == 2);
}

#[cfg(test)]
#[test]
fn native() {
    read_twice();
    let mut c = Cursor {
        rows: &[("a", "b"), ("c", "d")],
        at: 0,
    };
    assert_eq!(c.diagonal(), Some(("a", "d")));
    assert_eq!(c.read(), None);
}
