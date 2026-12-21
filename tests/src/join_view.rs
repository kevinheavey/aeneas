//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::borrow::Cow;

pub struct Options {
    pub name: Option<Cow<'static, str>>,
    pub shared: bool,
    pub partial: bool,
    pub export: bool,
    pub flag: bool,
}

impl Options {
    pub fn shared(&self) -> bool {
        self.shared
    }

    pub fn partial(&self) -> bool {
        self.partial
    }
}

// The shared view includes a projection of name. The short-circuit
// operator joins contexts before the two final field writes.
pub fn install(
    mut o: Options,
    n: Option<Cow<'static, str>>,
    request: Option<bool>,
    flag: bool,
) -> Options {
    o.name = n;
    o.export = request.unwrap_or(o.shared() && !o.partial());
    o.flag = flag;
    o
}

pub fn check(shared: bool, partial: bool, explicit: Option<bool>, flag: bool, expected: bool) {
    let o = Options {
        name: None,
        shared,
        partial,
        export: !expected,
        flag: !flag,
    };
    let o = install(o, Some(Cow::Borrowed("view")), explicit, flag);
    assert!(o.name.as_deref() == Some("view"));
    assert!(o.export == expected && o.flag == flag);
}

#[verify::test]
pub fn views() {
    check(false, false, None, true, false);
    check(true, false, None, false, true);
    check(true, true, None, true, false);
    check(false, true, Some(true), false, true);
    check(true, false, Some(false), true, false);
}

#[test]
fn native() {
    views();
}
