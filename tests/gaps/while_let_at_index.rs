#[derive(Clone, Copy)] pub struct Id(u32);
impl Id { pub fn index(self) -> usize { self.0 as usize } }
pub fn destination(moves: &[Option<(Id, u64)>], mut id: Id) -> (Id, u64) {
    let mut offset = 0u64;
    while let Some((next, by)) = moves[id.index()] { (id, offset) = (next, offset.saturating_add(by)); }
    (id, offset)
}
pub fn multi(rows: &[Option<u32>], i: Id) -> u32 { let Some(x) = rows[i.index()] else { return 0 }; x + 1 }
