//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Heads<'a, 'word> {
    args: &'a [&'word str],
    pos: usize,
}

impl<'a, 'word> Iterator for Heads<'a, 'word> {
    type Item = (&'word str, &'a [&'word str]);

    fn next(&mut self) -> Option<Self::Item> {
        if self.pos >= self.args.len() {
            return None;
        }
        let word = self.args[self.pos];
        self.pos += 1;
        Some((word, &self.args[self.pos..]))
    }
}

// The head may outlive the borrowed slice containing it. In the returned
// closure, Charon gives the argument and result distinct internal regions.
pub fn matching<'a, 'word>(
    args: &'a [&'word str],
    wanted: impl Fn(&str) -> bool + 'a,
) -> impl Iterator<Item = &'word str> + 'a {
    Heads { args, pos: 0 }.filter_map(move |(word, _)| wanted(word).then_some(word))
}

#[verify::test]
pub fn find_words() {
    let words = ["", "first", "", "é"];
    let mut it = matching(&words, |s| !s.is_empty());
    assert!(it.next().unwrap() == "first");
    assert!(it.next().unwrap() == "é");
    assert!(it.next().is_none());
}

#[test]
fn native() {
    find_words();
    let s = String::from("after the slice");
    let word = {
        let args = [s.as_str()];
        let mut it = matching(&args, |_| true);
        it.next().unwrap()
    };
    assert_eq!(word, s);
}
