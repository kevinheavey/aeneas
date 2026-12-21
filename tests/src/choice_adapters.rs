//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn select<T>(first: Option<T>, fallback: Option<T>) -> Option<T> {
    first.or(fallback)
}

pub fn error<T, E>(r: Result<T, E>) -> Option<E> {
    r.err()
}

pub fn borrow<S: AsRef<str> + ?Sized>(source: &S) -> &str {
    source.as_ref()
}

// Make the two clone paths distinguishable in the extracted test.
pub struct Value(u32);

impl Clone for Value {
    fn clone(&self) -> Self {
        Value(self.0 + 1)
    }

    fn clone_from(&mut self, other: &Value) {
        self.0 += other.0;
    }
}

pub fn replace<T: Clone>(dst: &mut Option<T>, src: &Option<T>) {
    dst.clone_from(src)
}

#[verify::test]
pub fn choices() {
    assert!(select(Some(1u8), Some(9)) == Some(1));
    assert!(select(None, Some(9u8)) == Some(9));
    assert!(select(None::<u8>, None).is_none());
    assert!(error::<u8, u8>(Ok(3)).is_none());
    assert!(error::<u8, u8>(Err(4)) == Some(4));
    let owned: Box<str> = "boxed".into();
    assert!(borrow("text") == "text");
    assert!(borrow(&owned) == "boxed");
}

#[verify::test]
pub fn clones() {
    let source = Some(Value(8));
    let mut v = Some(Value(4));
    replace(&mut v, &source);
    assert!(v.unwrap().0 == 12);
    let mut empty = None;
    replace(&mut empty, &source);
    assert!(empty.unwrap().0 == 9);
    let mut cleared = Some(Value(5));
    replace(&mut cleared, &None);
    assert!(cleared.is_none());
    assert!(source.clone().unwrap().0 == 9);
}

#[test]
fn native() {
    choices();
    clones();
}
