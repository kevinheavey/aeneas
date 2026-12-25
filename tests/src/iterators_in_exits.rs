//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//@ charon-args=--no-code-duplication
//! Loops over mutable iterators which leave early, with code after them

/// The `match` on the item is inside of a label
pub fn zip_return(a: &[u64], b: &mut [u64], s: u64) -> u64 {
    for (x, y) in a.iter().zip(b.iter_mut()) {
        if *x == s {
            return 28;
        }
        *y = 86;
    }
    s
}

/// The same with two exits, thus with nested labels
pub fn zip_two_exits(a: &mut [u64], b: &mut [u64], s: u64) -> (u64, u64) {
    for (i, (x, y)) in a.iter_mut().zip(b.iter_mut()).enumerate() {
        if *x == s {
            if i == 2 {
                break;
            }
            return (28, s);
        }
        *y = 86;
        *x = 3;
        if s == 3 {
            continue;
        }
        *x = 4;
    }
    (s, s)
}

/// Nothing uses `it` after the first loop: the second one can change `a`
pub fn dead_iterator(a: &mut [u64], b: &mut [u64]) {
    let mut it = a.iter_mut();
    for y in b.iter_mut() {
        if let Some(x) = it.next() {
            *x = *y;
        }
    }
    for i in 0..2 {
        a[i] = 1;
    }
}

/// The second loop is in the branch which leaves the first one
pub fn dead_in_exit(a: &mut [u64], b: &mut [u64]) -> u64 {
    let mut it = b.iter_mut();
    for x in a.iter_mut() {
        let Some(y) = it.next() else {
            return *x;
        };
        *y = 5;
    }
    for i in 0..2 {
        b[i] = 16;
    }
    7
}

/// The items stay alive
pub fn kept_item(a: &mut [u64], n: u64) -> Option<&mut u64> {
    let mut it = a.iter_mut();
    let mut last = None;
    for _ in 0..n {
        last = it.next();
    }
    for i in 0..n {
        if let Some(x) = &mut last {
            **x = i;
        }
    }
    last
}

/// The iterator is created again in every iteration
pub fn inside(a: &mut [u64], b: &mut [u64], n: usize) -> u64 {
    for _ in 0..n {
        let mut it = a.iter_mut();
        let mut j = 0;
        while j < 3 {
            j += 1;
            let Some(x) = it.next() else {
                return 7;
            };
            *x = b[0];
        }
        for i in 0..2 {
            a[i] = 1;
        }
    }
    a[1]
}
