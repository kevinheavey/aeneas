//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! `fold` over an adapter with a closure which receives borrows of any lifetime

pub struct Words<'a, 'b> {
    pub words: &'a [&'b [u8]],
    pub at: usize,
}

impl<'a, 'b> Iterator for Words<'a, 'b> {
    type Item = &'b [u8];
    fn next(&mut self) -> Option<&'b [u8]> {
        if self.at < self.words.len() {
            let word = self.words[self.at];
            self.at += 1;
            Some(word)
        } else {
            None
        }
    }
}

pub fn select<'a, 'b, F: Fn(&[u8]) -> bool + 'a>(
    words: &'a [&'b [u8]],
    keep: F,
) -> impl Iterator<Item = &'b [u8]> + use<'a, 'b, F> {
    Words { words, at: 0 }.filter_map(move |word| if keep(word) { Some(word) } else { None })
}

/// The total length of the long words. [FilterMap] implements `fold` itself.
pub fn length(words: &[&[u8]], long: usize) -> usize {
    select(words, |word| word.len() >= long).fold(0, |n, word| n + word.len())
}
