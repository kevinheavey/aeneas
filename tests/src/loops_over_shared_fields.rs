//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//@ charon-args=--no-code-duplication
//! Loops which read the fields of a structure behind a shared reference, where
//! the fields are themselves shared references.
//!
//! The first read expands the structure, so its fields become shared borrows
//! inside a shared loan. Copying a field which only contains shared borrows
//! ([Table]) gives new names to the copy and to the original, in every
//! iteration.

#[derive(Clone, Copy)]
pub struct Table<'a> {
    pub words: &'a [u32],
    pub offset: usize,
}

impl<'a> Table<'a> {
    pub fn get(self, i: usize) -> Option<&'a u32> {
        self.words.get(i)
    }
    pub fn at(&self, i: usize) -> u32 {
        if i < self.words.len() { self.words[i] } else { 0 }
    }
}

pub struct File<'a> {
    pub name: &'a [u8],
    pub sections: &'a [u32],
    pub left: Table<'a>,
    pub right: Table<'a>,
}

/// Copies a field in every iteration, with a condition and an early return
pub fn check(file: &File<'_>) -> Result<(), u32> {
    for (i, flags) in file.sections.iter().enumerate() {
        if *flags & 2 != 0 {
            if let Some(word) = file.left.get(i) {
                if *word > 100 {
                    return Err(*word);
                }
            }
        }
    }
    Ok(())
}

/// Copies two fields of one type: they must not be exchanged
pub fn difference(file: &File<'_>) -> u32 {
    let mut n = 0u32;
    for i in 0..file.sections.len() {
        let left = file.left;
        let right = file.right;
        n = n.wrapping_mul(3).wrapping_add(left.at(i)).wrapping_sub(right.at(i));
    }
    n
}

/// The copy survives the iteration
pub fn last_table<'a>(file: &File<'a>, wanted: u32) -> Table<'a> {
    let mut found = file.left;
    for i in 0..file.sections.len() {
        if file.sections[i] == wanted {
            found = file.right;
        }
    }
    found
}

/// Breaks out of the loop at two places
pub fn find(file: &File<'_>, wanted: u32) -> usize {
    let mut i = 0;
    while i < file.sections.len() {
        if file.left.at(i) == wanted {
            break;
        }
        if file.right.at(i) == wanted {
            break;
        }
        i += 1;
    }
    i
}

pub fn largest(_: &mut [&u32]) {}

/// The call borrows [words] mutably for one lifetime, and leaves the lifetime of
/// the elements untouched
pub fn consume_after_call(mut words: Vec<&u32>) -> u32 {
    largest(&mut words);
    let mut n = 0u32;
    for word in words {
        n = n.wrapping_mul(3).wrapping_add(*word);
    }
    n
}
