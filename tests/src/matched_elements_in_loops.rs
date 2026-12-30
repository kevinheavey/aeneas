//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins -filter-trait-methods
//! A `match` on an element of a slice, which is read again in its branches.

pub mod r147 {
    #[derive(Clone, Copy)] pub struct Id(u32);
    impl Id { pub fn index(self) -> usize { self.0 as usize } }
    pub fn destination(moves: &[Option<(Id, u64)>], mut id: Id) -> (Id, u64) {
        let mut offset = 0u64;
        while let Some((next, by)) = moves[id.index()] { (id, offset) = (next, offset.saturating_add(by)); }
        (id, offset)
    }
    pub fn multi(rows: &[Option<u32>], i: Id) -> u32 { let Some(x) = rows[i.index()] else { return 0 }; x + 1 }
}

pub mod g163_0 {
    #[derive(Clone, Copy)]
        pub enum Event { Demand(usize), Weak }
        pub fn number(events: &[Event], at: usize) -> Option<usize> {
            match events[at] { Event::Demand(n) => Some(n), Event::Weak => None }
        }
}
