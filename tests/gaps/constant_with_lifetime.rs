#[derive(Clone, Copy)]
pub struct Rows<'a> { pub rows: &'a [u64] }
impl Rows<'_> { pub const NONE: Self = Self { rows: &[] }; }
pub fn constant() -> usize { let c = Rows::NONE; c.rows.len() }
