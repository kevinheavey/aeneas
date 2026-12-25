//! Iterators which we must not split into their parts (`split_iterators` in
//! `src/PrePasses.ml`), because the definition of `Zip::next` for iterators with
//! random access may differ from the one that we would use, or because something
//! else than `next` uses them.

/// The closure has an effect: how often it runs depends on the implementation
pub fn effect(a: &[u32], b: &mut [u32], count: &mut u32) {
    for (x, y) in a
        .iter()
        .map(|x| {
            *count += 1;
            *x
        })
        .zip(b.iter_mut())
    {
        *y = x;
    }
}

/// `count` uses what remains
pub fn rest(a: &mut [u32], b: &mut [u32]) -> usize {
    let mut pairs = a.iter_mut().zip(b.iter_mut());
    while let Some((x, y)) = pairs.next() {
        if *x == 1 {
            break;
        }
        *x = *y;
    }
    pairs.count()
}

/// This iterator starts again after it returned `None`
pub struct Count(pub u32);

impl Iterator for Count {
    type Item = u32;
    fn next(&mut self) -> Option<u32> {
        self.0 += 1;
        if self.0 % 3 == 0 { None } else { Some(self.0) }
    }
}

pub fn own(c: Count, a: &mut [u32], b: &mut [u32]) {
    for ((x, y), z) in a.iter_mut().zip(c).zip(b.iter_mut()) {
        *x = y;
        *z = y;
    }
}

pub fn not_fused(c: Count, a: &mut [u32]) {
    for (x, y) in c.zip(a) {
        *y = x;
    }
}
