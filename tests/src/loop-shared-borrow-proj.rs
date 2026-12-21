//@ [!lean] skip
//! Regression test for the loop fixed-point computation in presence of a
//! shared borrow of an opaque value which itself contains borrows.
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Cap {
    pub children: Vec<u32>,
}

/// An opaque guard which (conceptually) borrows a `Cap`. We use an opaque type
/// to avoid relying on interior mutability (e.g. `RefCell`), while still
/// getting a symbolic value whose type contains a nested borrow.
#[verify::opaque]
pub struct Guard<'a> {
    inner: &'a Cap,
}

/// Opaque constructor: borrows a `Cap` and returns a guard.
#[verify::opaque]
pub fn wrap(c: &Cap) -> Guard<'_> {
    unimplemented!()
}

impl<'a> Guard<'a> {
    /// Opaque getter: returns a shared reference to the borrowed `Cap`.
    #[verify::opaque]
    pub fn get(&self) -> &Cap {
        unimplemented!()
    }
}

pub fn carve(cap_ref: &Cap, x: u32) -> bool {
    let parent = wrap(cap_ref);
    for c in &parent.get().children {
        if *c == x {
            return false;
        }
    }
    true
}

pub struct Record<'a> {
    pub guard: Guard<'a>,
    pub ready: bool,
}

fn read_record(record: &Record<'_>) -> usize {
    record.guard.get().children.len()
}

// Preparing the branch refreshes the symbolic Guard in the shared loan.
// The call projects a borrow of that fresh symbol.
pub fn count(record: &Record<'_>) -> usize {
    if record.ready {
        read_record(record)
    } else {
        0
    }
}

pub struct Pages<'a> {
    pub entries: Vec<&'a mut [u32]>,
    pub ready: bool,
}

fn page_count(pages: &Pages<'_>) -> usize {
    pages.entries.len()
}

// The field contains mutable references, but the reborrow of pages
// and the projection created by page_count can only be shared.
pub fn active_pages(pages: &Pages<'_>) -> usize {
    if pages.ready {
        page_count(pages)
    } else {
        0
    }
}

// Matching the loop's back edge must preserve the shared projection and
// its unconsumed loan. No update to the page contents is possible here.
pub fn count_pages(pages: &Pages<'_>, n: usize) -> usize {
    let mut sum = 0usize;
    for _ in 0..n {
        if pages.ready {
            sum = sum.wrapping_add(page_count(pages));
        }
    }
    sum
}

#[derive(Clone, Copy)]
pub struct Request<'a, 'b> {
    pub pages: &'a Pages<'b>,
    pub fallback: usize,
}

fn selected(request: Request<'_, '_>) -> usize {
    if request.pages.ready {
        page_count(request.pages)
    } else {
        request.fallback
    }
}

// The request is passed by value, but its shared reference freezes the
// inner mutable slices. A backward function is needed only for dst.
pub fn store(dst: &mut [u8], request: Request<'_, '_>) {
    if !dst.is_empty() {
        dst[0] = selected(request) as u8;
    }
}

pub struct ReadOnly<'a, T> {
    pub values: &'a Vec<T>,
    pub count: usize,
}

pub fn count_only(request: ReadOnly<'_, &mut u32>) -> usize {
    request.count
}

pub struct Write<T> {
    pub value: T,
}

pub fn update(request: Write<&mut u32>) {
    *request.value = 9;
}

#[verify::test]
pub fn write_test() {
    let mut value = 3;
    update(Write { value: &mut value });
    assert!(value == 9);
}

// Indexing the vector borrows a mutable slice through a shared loan.
// Reborrowing the whole Pages at the branch must not duplicate that
// borrow or leave it unregistered in an ended shared loan.
pub fn inspect(pages: &Pages<'_>, n: usize, value: u32) -> u32 {
    if pages.ready && pages.entries[n][0] == 0 {
        return 0;
    }
    let x = if value == 0 {
        page_count(pages) as u32
    } else {
        value
    };
    x.wrapping_add(pages.entries[n][1])
}
