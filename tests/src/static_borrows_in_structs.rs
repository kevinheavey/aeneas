//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! Functions that return literals in structures, enumerations and vectors

pub struct Name {
    pub bytes: &'static [u8],
}

pub struct Section<'a> {
    pub name: &'a [u8],
    pub flags: u32,
}

pub enum Kind {
    Named(Name),
    Unnamed,
}

pub fn name() -> Name {
    Name { bytes: b"abc" }
}

pub fn section<'a>(flags: u32) -> Section<'a> {
    Section { name: b".text", flags }
}

/// Either the argument or a literal
pub fn section_or<'a>(name: &'a [u8], keep: bool) -> Section<'a> {
    if keep {
        Section { name, flags: 1 }
    } else {
        Section { name: b".bss", flags: 2 }
    }
}

pub fn kind(named: bool) -> Kind {
    if named { Kind::Named(name()) } else { Kind::Unnamed }
}

pub fn inline_kind(named: bool) -> Option<Kind> {
    Some(if named { Kind::Named(Name { bytes: b"k" }) } else { return None })
}

pub fn pushed(more: bool) -> Vec<&'static [u8]> {
    let mut names: Vec<&'static [u8]> = Vec::new();
    names.push(b"a");
    if more {
        names.push(b"bc");
    }
    names
}

pub fn sections(n: u32) -> Vec<Section<'static>> {
    let mut all = vec![Section { name: b".text", flags: 1 }];
    all.push(Section { name: b".data", flags: n });
    all
}

pub fn add(out: &mut Vec<&'static [u8]>, flag: bool) {
    if flag {
        out.push(b"flag");
    }
}

pub fn add_section<'a>(out: &mut Vec<Section<'a>>, name: Option<&'a [u8]>) {
    match name {
        Some(name) => out.push(Section { name, flags: 0 }),
        None => out.push(Section { name: b".none", flags: 1 }),
    }
}

pub fn rename(section: &mut Section<'_>) {
    section.name = b".new";
    section.flags = 0;
}
