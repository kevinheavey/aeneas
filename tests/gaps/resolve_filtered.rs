#[derive(Clone, Copy, PartialEq)]
pub enum Kind { Strong, Weak, Def }
#[derive(Clone, Copy)]
pub enum Sym<'l> { Strong(&'l [u8]), Weak(&'l [u8]), Def(&'l [u8]) }
impl<'l> Sym<'l> {
    pub fn name(&self) -> &'l [u8] { match *self { Self::Strong(n) | Self::Weak(n) | Self::Def(n) => n } }
    pub fn kind(&self) -> Kind { match self { Self::Strong(_) => Kind::Strong, Self::Weak(_) => Kind::Weak, Self::Def(_) => Kind::Def } }
}
pub struct Meta { pub h: u64, pub len: u32, pub known: bool }
impl Meta { pub fn kind(&self) -> Option<Kind> { if self.known { Some(Kind::Strong) } else { None } } }
pub struct Table(u32);
#[derive(Clone, Copy)]
pub struct Entry<'t>(u32, std::marker::PhantomData<&'t Table>);
impl Table {
    pub fn entry(&self, h: u64, n: usize) -> Option<Entry<'_>> { if n == 0 || h == 0 { None } else { Some(Entry(self.0, std::marker::PhantomData)) } }
}
pub struct Resolver<'r, 'link, 'table> {
    pub metadata: &'r [(&'link [Meta], usize)],
    pub table: &'table Table,
    pub rename: &'r (dyn Fn(&[u8]) -> Option<&'link [u8]> + Sync),
    pub wrap: bool,
}
impl<'link, 'table> Resolver<'_, 'link, 'table> {
    pub fn all(&self, index: usize, start: usize, syms: &'link [Sym<'link>], slots: &mut [Option<Entry<'table>>]) {
        let metadata = self.metadata[index].0.get(start..).unwrap_or_default();
        let rows = slots.len().min(metadata.len());
        for (row, (slot, meta)) in slots[..rows].iter_mut().zip(metadata).enumerate() {
            let kind = match meta.kind() { Some(kind) => kind, None => syms[start + row].kind() };
            let len = || match meta.kind() { Some(_) => meta.len as usize, None => syms[start + row].name().len() };
            *slot = match kind {
                Kind::Weak if self.table.0 == 7 => self.table.entry(meta.h, len()),
                Kind::Weak => None,
                Kind::Strong if meta.len & 4 != 0 => None,
                Kind::Strong if self.wrap => {
                    let name = syms[start + row].name();
                    match (self.rename)(name) {
                        Some(renamed) => self.table.entry(1, renamed.len()),
                        None => self.table.entry(meta.h, name.len()),
                    }
                }
                Kind::Strong | Kind::Def => self.table.entry(meta.h, len()),
            };
        }
    }
}
