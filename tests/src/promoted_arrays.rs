//@ [!lean] skip
//@ [lean] aeneas-args=-checks

// Rust promotes these constant arrays to statics: a function can return a
// reference to one of them, even where it could also return its input.
fn literal() -> &'static [u8] {
    b"ab"
}

fn literal_array() -> &'static [u8; 2] {
    b"ab"
}

fn literal_opt(b: bool) -> Option<&'static [u8]> {
    if b {
        return Some(b"ab");
    }
    None
}

fn same_len(x: &[u8], y: &[u8]) -> bool {
    x.len() == y.len()
}

fn canonical(name: &[u8]) -> &[u8] {
    if same_len(name, b"ab") || name == b".x" {
        return b"ab";
    }
    &name[..1]
}

fn canonical_twice(name: &[u8]) -> &[u8] {
    canonical(canonical(name))
}

fn literal_in_tuple(name: &[u8], k: bool) -> (&[u8], u64) {
    let v: &[u8] = if k { b"" } else { b"xyz" };
    if name.len() == 9 {
        return (v, 1);
    }
    (name, 2)
}

fn literal_from_loop(name: &[u8]) -> &[u8] {
    for stem in [b".a".as_slice(), b".bc"] {
        if same_len(name, stem) {
            return stem;
        }
    }
    name
}

fn literal_across_loop(name: &[u8]) -> &[u8] {
    let mut r: &[u8] = b"z";
    let mut i = 0;
    while i < name.len() {
        if name[i] == 3 {
            r = b"three";
        }
        i += 1;
    }
    r
}

// This array is not returned: its borrow remains an ordinary borrow.
fn literal_argument(name: &[u8]) -> bool {
    same_len(name, b"abc")
}

fn numbers(n: usize) -> &'static [u16; 3] {
    if n == 1 { &[1, 2, 3] } else { &[4, 5, 6] }
}

fn known_keys() -> &'static [&'static str; 2] {
    &["a", "b"]
}
