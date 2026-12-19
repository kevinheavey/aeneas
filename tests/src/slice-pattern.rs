//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

// Slice patterns read pointer metadata, even without a call to len().
pub fn triple(xs: &[u8]) -> Option<u8> {
    let [a, b, c] = *xs else { return None };
    Some(a ^ b ^ c)
}

pub fn patch(xs: &mut [u8], i: usize, read: bool) -> Result<u8, &'static str> {
    if read {
        let [a, b, c] = *xs.get(i..).ok_or("short")? else {
            return Err("width");
        };
        return Ok(a ^ b ^ c);
    }
    *xs.get_mut(i..)
        .and_then(<[u8]>::first_chunk_mut::<4>)
        .ok_or("short")? = [1, 2, 3, 4];
    Ok(0)
}

#[verify::test]
pub fn widths() {
    assert!(triple(&[]).is_none());
    assert!(triple(&[1, 2]).is_none());
    assert!(triple(&[1, 2, 3, 4]).is_none());
    assert!(triple(&[1, 2, 4]).unwrap() == 7);
}

#[cfg(test)]
#[test]
fn run() {
    widths();
    let mut xs = [0; 5];
    assert_eq!(patch(&mut xs, 1, false), Ok(0));
    assert_eq!(patch(&mut xs, 2, true), Ok(2 ^ 3 ^ 4));
    assert_eq!(patch(&mut xs, 1, true), Err("width"));
    assert_eq!(patch(&mut xs, 2, false), Err("short"));
    assert_eq!(xs, [0, 1, 2, 3, 4]);
}

// Ending the first borrow leaves a projection with given-back loans.
// Expanding a different symbolic value must leave that projection alone.
pub fn read(y: u32) -> Result<u8, &'static str> {
    if y > 255 {
        Err("large")
    } else {
        Ok(y as u8)
    }
}

pub fn write(xs: &mut [u8], i: usize, val: u8) -> Result<(), &'static str> {
    *xs.get_mut(i).ok_or("short")? = val;
    Ok(())
}

pub fn twice(xs: &mut [u8], i: usize, y: u32) -> Result<(), &'static str> {
    *xs.get_mut(i).ok_or("short")? = 123;
    write(xs, i + 1, read(y)?)?;
    Ok(())
}

#[cfg(test)]
#[test]
fn successive_borrows() {
    let mut xs = [0; 2];
    assert_eq!(twice(&mut xs, 0, 3), Ok(()));
    assert_eq!(xs, [123, 3]);
    assert_eq!(twice(&mut xs, 0, 256), Err("large"));
    assert_eq!(twice(&mut xs, 1, 4), Err("short"));
    assert_eq!(xs, [123, 123]);
}

#[verify::test]
pub fn check_twice() {
    let mut xs = [0; 2];
    assert!(twice(&mut xs, 0, 3).is_ok());
    assert!(xs[0] == 123);
    assert!(xs[1] == 3);
    assert!(twice(&mut xs, 0, 256).is_err());
    assert!(twice(&mut xs, 1, 4).is_err());
    assert!(xs[1] == 123);
}
