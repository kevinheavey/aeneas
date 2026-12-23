//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

use std::num::{NonZeroI8, NonZeroU64};

pub fn read(x: Option<u64>) -> Option<u64> {
    let n = x.as_ref().copied()?;
    Some(NonZeroU64::new(n)?.get())
}

pub fn index(x: u64) -> Option<usize> {
    Some(usize::try_from(x).ok()?)
}

fn once(f: impl FnOnce(u64) -> u64, x: u64) -> u64 {
    f(x)
}

pub fn twice(f: impl Fn(u64) -> u64, x: u64) -> u64 {
    once(&f, once(&f, x))
}

pub fn sort(xs: &mut [u64]) {
    xs.sort_unstable();
}

pub fn sort_unique(xs: &mut Vec<usize>) {
    xs.sort_unstable();
    xs.dedup();
}

pub fn no_values(range: core::ops::Range<usize>) -> bool {
    range.is_empty()
}

pub fn split(xs: &[u8], at: usize) -> Option<(&[u8], &[u8])> {
    xs.split_at_checked(at)
}

pub fn array_is(xs: [u8; 2], ys: &[u8]) -> bool {
    xs == *ys
}

pub fn array_ref_is(xs: [u8; 2], ys: &[u8]) -> bool {
    xs == ys
}

pub fn next_below(xs: &mut core::iter::Peekable<core::array::IntoIter<u8, 3>>, end: u8) -> Option<u8> {
    xs.next_if(|x| *x < end)
}

// Distinct records can compare equal, and then their order is unknown.
pub fn sort_generic<T: Ord>(xs: &mut [T]) {
    xs.sort_unstable();
}

#[verify::test]
pub fn sort_numbers() {
    let mut xs = [7_u64, 1, 7, 0];
    sort(&mut xs);
    assert!(xs[0] == 0 && xs[1] == 1 && xs[2] == 7 && xs[3] == 7);
}

// Equal pairs are identical, so the result is certain.
#[verify::test]
pub fn sort_pairs() {
    let mut xs = [(7_u64, 1_u64), (1, 9), (7, 0), (1, 9)];
    sort_generic(&mut xs);
    assert!(xs[0] == (1, 9) && xs[1] == (1, 9) && xs[2] == (7, 0) && xs[3] == (7, 1));
}

// The first field that differs decides, also for `!=`.
#[verify::test]
pub fn sort_triples() {
    let mut xs = [(2_u64, 1_u64, 5_usize), (2, 0, 6), (1, 9, 7), (2, 1, 4)];
    sort_generic(&mut xs);
    assert!(xs == [(1, 9, 7), (2, 0, 6), (2, 1, 4), (2, 1, 5)]);
    assert!(xs[0] != xs[1] && xs[1] < xs[2] && !(xs[2] != (2, 1, 4)) && (3_u64, 1_u64) != (3, 2));
}

#[verify::test]
pub fn sort_and_dedup() {
    let mut xs = Vec::new();
    xs.push(7_usize);
    xs.push(1);
    xs.push(7);
    xs.push(1);
    sort_unique(&mut xs);
    assert!(xs.len() == 2 && xs[0] == 1 && xs[1] == 7);
}

#[verify::test]
pub fn empty_ranges() {
    assert!(no_values(3..3) && no_values(4..3) && !no_values(3..4));
}

#[verify::test]
pub fn checked_splits() {
    let xs = [1_u8, 2, 3];
    assert!(split(&xs, 4).is_none());
    let Some((left, right)) = split(&xs, 1) else { panic!() };
    assert!(left.len() == 1 && right.len() == 2 && left[0] == 1 && right[0] == 2);
}

#[verify::test]
pub fn array_and_slice() {
    let long = [1_u8, 2, 3];
    assert!(array_is([1, 2], &long[..2]) && array_ref_is([1, 2], &long[..2]));
    assert!(!array_is([1, 2], &long) && !array_is([1, 3], &long[..2]));
    assert!([1_u8, 3] != long[..2] && [1_u8, 3] != &long[..2]);
}

#[verify::test]
pub fn conditional_next() {
    let mut xs = [1_u8, 5, 2].into_iter().peekable();
    assert!(next_below(&mut xs, 3) == Some(1));
    assert!(next_below(&mut xs, 3) == None);
    assert!(next_below(&mut xs, 6) == Some(5));
    assert!(next_below(&mut xs, 6) == Some(2));
    assert!(next_below(&mut xs, 6) == None);
}

#[verify::test]
pub fn adapters() {
    assert!(read(None) == None);
    assert!(read(Some(0)) == None);
    assert!(read(Some(7)) == Some(7));
    assert!(read(Some(7)) != None);
    assert!(NonZeroI8::new(-1).unwrap().get() == -1);
    assert!(0_u64.trailing_zeros() == 64);
    assert!(8_u64.trailing_zeros() == 3);
    assert!(1_i8.trailing_zeros() == 0);
    assert!(index(17) == Some(17));
    let err: Result<u64, u64> = Err(5);
    assert!(err.ok() == None);
    let offset = 4;
    assert!(twice(|x| x + offset, 2) == 10);
}

// split_first releases the head loan while the iterator still borrows
// the tail. Both the outer iterator and the inner loop must join.
pub fn chunk_sum(bytes: &[u8]) -> Option<u64> {
    let (pairs, rest) = bytes.as_chunks::<2>();
    rest.is_empty().then_some(())?;
    let Some((&first, tail)) = pairs.split_first() else {
        return Option::default();
    };
    let mut total = u64::from(first[0]);
    for &pair in tail {
        let mut i = 0;
        while i < 2 {
            total = total.wrapping_add(u64::from(pair[i]));
            i += 1;
        }
    }
    Some(total)
}

pub fn increment(value: &mut Option<u64>) -> Option<()> {
    let n = value.as_mut()?;
    *n = n.wrapping_add(1);
    Some(())
}

fn view<T: AsRef<[u64]>>(v: &T) -> usize {
    v.as_ref().len()
}

#[verify::test]
pub fn slices() {
    let mut x = Some(3);
    increment(&mut x).unwrap();
    assert!(x == Some(4));
    let mut y = None;
    assert!(increment(&mut y).is_none() && y.is_none());
    assert!(chunk_sum(&[]).is_none());
    assert!(chunk_sum(&[1, 2, 3]).is_none());
    assert!(chunk_sum(&[1, 0, 2, 3, 4, 5]) == Some(15));
    let mut v = Vec::new();
    v.push(7_u64);
    assert!(view(&v) == 1);
}

#[cfg(test)]
mod tests {
    #[test]
    fn check_adapters() {
        super::adapters();
        super::slices();
        super::sort_numbers();
    }
}

pub fn minimum(value: u64) -> NonZeroU64 {
    NonZeroU64::new(value).unwrap_or(NonZeroU64::MIN)
}

pub fn padding(x: u64, a: u64) -> u64 {
    let a = minimum(a);
    if a.is_power_of_two() {
        x.wrapping_neg() & (a.get() - 1)
    } else {
        let r = x % a;
        if r == 0 {
            0
        } else {
            a.get() - r
        }
    }
}

pub fn sum(xs: [u32; 4]) -> u64 {
    let mut result = 0u64;
    for x in xs {
        result += x as u64;
    }
    result
}

pub fn fits(x: i64, y: Option<u32>) -> bool {
    u32::try_from(x).is_ok_and(|n| y.map_or(false, |m| n == m))
}

#[verify::test]
pub fn test_examples() {
    assert!(minimum(0).get() == 1);
    assert!(minimum(3).get() == 3);
    assert!(padding(7, 8) == 1);
    assert!(padding(7, 11) == 4);
    assert!(padding(12, 6) == 0);
    assert!(padding(u64::MAX, 2) == 1);
    assert!(sum([1, 2, 3, 4]) == 10);
    assert!(!fits(-1, Some(u32::MAX)));
    assert!(!fits(4294967296, Some(0)));
    assert!(fits(3, Some(3)));
    assert!(!fits(3, None));
}

#[test]
fn native() {
    test_examples();
    mutable_chunks();
}

pub fn reverse_chunks<const N: usize>(bytes: &mut [u8]) {
    let (chunks, tail) = bytes.as_chunks_mut::<N>();
    for chunk in chunks {
        chunk.reverse();
    }
    tail.reverse();
}

#[verify::test]
pub fn mutable_chunks() {
    let mut empty = [];
    reverse_chunks::<3>(&mut empty);
    let mut short = [1, 2];
    reverse_chunks::<3>(&mut short);
    assert!(short[0] == 2 && short[1] == 1);
    let mut exact = [1, 2, 3, 4];
    reverse_chunks::<2>(&mut exact);
    assert!(exact[0] == 2 && exact[1] == 1 && exact[2] == 4 && exact[3] == 3);
    let mut mixed = [1, 2, 3, 4, 5];
    reverse_chunks::<3>(&mut mixed);
    assert!(mixed[0] == 3 && mixed[1] == 2 && mixed[2] == 1 && mixed[3] == 5 && mixed[4] == 4);
}

#[test]
#[should_panic(expected = "chunk size must be non-zero")]
fn zero_width_panics() {
    let mut empty = [];
    reverse_chunks::<0>(&mut empty);
}

#[verify::test]
pub fn stack_and_queue() {
    let mut entries = Vec::new();
    assert!(entries.pop().is_none());
    entries.push(1_u32);
    entries.push(2);
    entries.push(3);
    entries.push(4);
    entries.push(2);
    entries.retain(|x| *x != 2);
    assert!(entries.remove(1) == 3);
    assert!(entries.remove(0) == 1);
    assert!(entries.pop().unwrap() == 4);
    assert!(entries.pop().is_none());

    let mut names = Vec::new();
    names.push("slot");
    names.push("Slot");
    names.push("slot");
    names.push("other");
    let replace = "slot";
    names.retain(|name| *name != replace);
    assert!(names.remove(0) == "Slot");
    assert!(names.remove(0) == "other");

    let mut even = false;
    entries.push(4);
    entries.push(5);
    entries.push(6);
    entries.retain(move |_| {
        even = !even;
        !even
    });
    assert!(entries.pop().unwrap() == 5);
    assert!(entries.pop().is_none());
}

#[test]
fn native_stack_and_queue() {
    stack_and_queue();
}

#[test]
#[should_panic]
fn remove_out_of_bounds() {
    let mut xs = Vec::new();
    xs.push(0_u32);
    xs.remove(1);
}
