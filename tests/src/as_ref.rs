//@ [!lean] skip
//@ [lean] subdir=AsRef
#![feature(register_tool)]
#![register_tool(verify)]
//! Both the reflexive slice impl and the blanket impl for &T should
//! translate without external declarations, including in generic calls.

pub fn slice<T>(s: &[T]) -> &[T] {
    <[T] as AsRef<[T]>>::as_ref(s)
}

pub fn forward<'a, T: AsRef<[u8]> + ?Sized>(x: &'a &T) -> &'a [u8] {
    <&T as AsRef<[u8]>>::as_ref(x)
}

fn length<T: AsRef<[u8]>>(x: T) -> usize {
    x.as_ref().len()
}

pub fn borrowed(s: &[u8]) -> usize {
    length(s)
}

pub fn nested(s: &[u8]) -> usize {
    length(&s)
}

pub fn vector(v: &Vec<u8>) -> usize {
    length(v)
}

#[verify::test]
pub fn test_as_ref() {
    let bytes: &[u8] = &[3, 5, 8];
    assert!(slice(bytes)[1] == 5);
    assert!(forward(&bytes)[0] == 3);
    assert!(borrowed(bytes) == 3);
    assert!(nested(bytes) == 3);
    assert!(borrowed(&[]) == 0);
    let mut v = Vec::new();
    assert!(vector(&v) == 0);
    v.push(9);
    assert!(vector(&v) == 1);
}

#[cfg(test)]
mod tests {
    #[test]
    fn as_ref() {
        super::test_as_ref();
    }
}
