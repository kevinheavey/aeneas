//@ [!lean] skip
//@ [lean] subdir=SlicePartition
#![feature(register_tool)]
#![register_tool(verify)]

//! Adapted from <https://doc.rust-lang.org/std/primitive.slice.html#method.partition_point>.

pub fn lower(values: &[u32], key: u32) -> usize {
    values.partition_point(|&x| x < key)
}

pub fn upper(values: &[u32], key: u32) -> usize {
    values.partition_point(|&x| x <= key)
}

pub fn projection(v: &[u32], key: u32) -> impl Iterator<Item = usize> + '_ {
    let start = lower(v, key);
    v[start..]
        .iter()
        .take_while(move |&&x| x == key)
        .map(|&x| x as usize)
}

#[verify::test]
pub fn test_points() {
    let v = [1, 2, 3, 3, 5, 6, 7];
    assert!(lower(&v, 5) == 4);
    assert!(lower(&v, 3) == 2);
    assert!(upper(&v, 3) == 4);
    assert!(lower(&v, 0) == 0);
    assert!(lower(&[2, 4, 8], 100) == 3);
    assert!(lower(&[], 100) == 0);
    let sorted = [0, 1, 1, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55];
    assert!(upper(&sorted, 42) == 12);
}

#[cfg(test)]
mod tests {
    #[test]
    fn examples() {
        super::test_points();
        let v = [1, 2, 3, 3, 5, 6, 7];
        assert_eq!(super::projection(&v, 3).collect::<Vec<_>>(), vec![3, 3]);
        assert_eq!(super::projection(&v, 4).next(), None);
        // Also exercise FnMut with a stateful predicate on an odd length.
        let mut visits = Vec::new();
        let i = [1, 2, 3, 4, 5].partition_point(|x| {
            visits.push(*x);
            *x < 4
        });
        assert_eq!((i, visits), (3, vec![3, 4, 4, 3]));
    }
}

pub fn put(x: &mut [u8], at: usize, val: u32) -> Result<(), &'static str> {
    *x.get_mut(at..)
        .and_then(<[u8]>::first_chunk_mut::<4>)
        .ok_or("outside")? = val.to_le_bytes();
    Ok(())
}

pub fn narrow(x: i64) -> Result<i32, u32> {
    i32::try_from(x).ok().ok_or_else(|| 123)
}

#[cfg(test)]
#[test]
fn writes() {
    let mut x = [0; 6];
    assert_eq!(put(&mut x, 1, 0x08070605), Ok(()));
    for i in [3, 6, 7] {
        assert_eq!(put(&mut x, i, 0), Err("outside"));
        assert_eq!(x, [0, 5, 6, 7, 8, 0]);
    }
    let lo = i32::MIN as i64;
    let hi = i32::MAX as i64;
    for i in [lo - 1, lo, -1, 0, hi, hi + 1] {
        assert_eq!(narrow(i), i32::try_from(i).map_err(|_| 123));
    }
}
