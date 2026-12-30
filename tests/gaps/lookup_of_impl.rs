#[derive(Clone, Copy)]
pub struct Reloc { pub at: u32, pub symbol: u32 }
pub struct Lookup<F, K, I: Iterator> { fresh: F, key: K, cursor: Option<I>, found: Option<I::Item> }
impl<F, K, I> Lookup<F, K, I> where F: Fn() -> I, I: Iterator, I::Item: Copy, K: Fn(&I::Item) -> usize {
    pub fn new(fresh: F, key: K) -> Self { let cursor = Some(fresh()); Self { fresh, key, cursor, found: None } }
    pub fn find(&mut self, wanted: usize) -> Option<I::Item> {
        let item = (self.fresh)().next()?;
        if (self.key)(&item) == wanted { self.found = Some(item); }
        self.found
    }
}
pub struct Object<'a> { data: &'a [Reloc] }
impl<'a> Object<'a> { pub fn relocs(&self, from: usize) -> impl ExactSizeIterator<Item = Reloc> + '_ { Table { bytes: &self.data[from..], first: 0 }.iter() } }
pub struct Table<'a> { bytes: &'a [Reloc], first: u32 }
impl<'a> Table<'a> { pub fn iter(self) -> impl ExactSizeIterator<Item = Reloc> + 'a { self.bytes[self.first as usize..].iter().map(|r| Reloc { at: r.at, symbol: r.symbol }) } }
pub fn read<'a>(object: &Object<'a>, section: usize) -> Option<Reloc> {
    let mut lookup = Lookup::new(|| object.relocs(section), |r| r.at as usize);
    lookup.find(3)
}
