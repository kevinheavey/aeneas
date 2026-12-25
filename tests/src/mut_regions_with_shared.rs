//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(charon)]
//! Values with mutable borrows of two lifetimes, next to nested shared borrows:
//! each lifetime gets its own values back.

pub struct File<'l> {
    pub names: &'l [u32],
}

/// We know nothing about this type but its arguments
#[charon::opaque]
pub struct Zip<A, B> {
    pub a: A,
    pub b: B,
}

pub type Rows<'a, 'b, 'f, 'l> = Zip<Zip<&'a mut [bool], &'b mut [u64]>, &'f [File<'l>]>;

#[charon::opaque]
pub fn rows<'a, 'b, 'f, 'l>(
    mask: &'a mut [bool],
    dropped: &'b mut [u64],
    files: &'f [File<'l>],
) -> Rows<'a, 'b, 'f, 'l> {
    Zip { a: Zip { a: mask, b: dropped }, b: files }
}

#[charon::opaque]
pub fn numbered<'a, 'b, 'f, 'l>(rows: Rows<'a, 'b, 'f, 'l>) -> Rows<'a, 'b, 'f, 'l> {
    rows
}

#[charon::opaque]
pub fn sweep(rows: Rows<'_, '_, '_, '_>) {
    if let Some(file) = rows.b.first() {
        rows.a.a[0] = file.names.is_empty();
        rows.a.b[0] = 7;
    }
}

pub fn drop_all(mut mask: Vec<bool>, dropped: &mut [u64], files: &[File<'_>]) -> Vec<bool> {
    sweep(numbered(rows(&mut mask, dropped, files)));
    mask
}
