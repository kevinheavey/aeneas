//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn field<'a>(s: &'a [u8], name: &[u8]) -> Option<&'a [u8]> {
    let body = s.strip_prefix(name)?.strip_prefix(b"(")?;
    body.strip_suffix(b")")
}

pub fn trim<'a>(s: &'a [u8], suffix: &[u8]) -> Option<&'a [u8]> {
    s.strip_suffix(suffix)
}

#[verify::test]
pub fn check() {
    let s = b"lib(abc)";
    assert!(field(s, b"lib") == Some(&b"abc"[..]));
    assert!(field(s, b"other").is_none());
    assert!(field(b"lib(abc", b"lib").is_none());
    assert!(field(b"lib", s).is_none());
    assert!(field(b"()", b"").unwrap().is_empty());
    assert!(trim(s, s).unwrap().is_empty());
    assert!(trim(s, b"") == Some(&s[..]));
    assert!(trim(b"a", s).is_none());
}

#[test]
fn native() {
    check();
}
