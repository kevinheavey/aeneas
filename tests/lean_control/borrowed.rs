// The iterator and its elements have different, nested lifetimes.
// The first two words share a prefix. rustc stores "zz" as a repeat.
pub fn lookup(s: &[u8]) -> u8 {
    let words: &[(&[u8], u8)] = &[(b"zz", 1), (b"zy", 2), (b"ab", 3)];
    for &(word, tag) in words {
        if s.starts_with(word) {
            return tag;
        }
    }
    0
}

pub const REPEATED: [u16; 3] = [0x103; 3];
