//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins
//! An associated type with lifetime parameters can not become a parameter of
//! its trait. The lifetimes disappear in the model, so it stays an ordinary
//! associated type there.

pub trait Scan {
    type Class: Copy;
    type Section<'a>;
    const DEBUG: bool = false;
    fn section<'a>(&self, bytes: &'a [u8], start: usize) -> Result<Self::Section<'a>, u32>;
    fn classify(&self, kind: u32) -> Option<Self::Class>;
    fn scan(&mut self, class: Self::Class, section: &mut Self::Section<'_>, index: usize) -> Result<usize, u32>;
}

/// The function is generic over the scanner
pub fn scan_section<'a, S: Scan>(scan: &mut S, bytes: &'a [u8], kinds: &'a [u32]) -> Result<usize, u32> {
    let mut section = scan.section(bytes, 0)?;
    let mut total = 0;
    let mut i = 0;
    while i < kinds.len() {
        let Some(class) = scan.classify(kinds[i]) else {
            i += 1;
            continue;
        };
        if S::DEBUG {
            total += 1;
        }
        total += scan.scan(class, &mut section, i)?;
        i += 1;
    }
    Ok(total)
}

/// The associated type stays behind a borrow
pub fn scan_twice<'a, S: Scan>(
    scan: &mut S,
    class: S::Class,
    section: &mut S::Section<'a>,
    more: bool,
) -> Result<usize, u32> {
    let first = scan.scan(class, section, 0)?;
    if more { scan.scan(class, section, first) } else { Ok(first) }
}

/// A struct which holds it, as an adapter does
pub struct Bound<'x, 'a, S: Scan> {
    pub scan: &'x mut S,
    pub section: &'x mut S::Section<'a>,
}

impl<S: Scan> Bound<'_, '_, S> {
    pub fn step(&mut self, class: S::Class) -> Result<usize, u32> {
        self.scan.scan(class, self.section, 1)
    }
}

pub struct Bytes<'a> {
    pub bytes: &'a [u8],
    pub seen: usize,
}

pub struct Counter {
    pub count: usize,
}

impl Scan for Counter {
    type Class = u8;
    type Section<'a> = Bytes<'a>;
    fn section<'a>(&self, bytes: &'a [u8], start: usize) -> Result<Bytes<'a>, u32> {
        if start > bytes.len() { Err(1) } else { Ok(Bytes { bytes, seen: start }) }
    }
    fn classify(&self, kind: u32) -> Option<u8> {
        if kind < 256 { Some(kind as u8) } else { None }
    }
    fn scan(&mut self, class: u8, section: &mut Bytes<'_>, index: usize) -> Result<usize, u32> {
        if index >= section.bytes.len() {
            return Err(2);
        }
        section.seen = index;
        if section.bytes[index] == class {
            self.count = index;
            Ok(1)
        } else {
            Ok(0)
        }
    }
}

/// The function above for one scanner
pub fn count(bytes: &[u8], kinds: &[u32]) -> Result<usize, u32> {
    let mut counter = Counter { count: 0 };
    scan_section(&mut counter, bytes, kinds)
}
