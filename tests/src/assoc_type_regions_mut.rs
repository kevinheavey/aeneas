//@ [!lean] skip
//@ [lean] known-failure
// The functions which are generic over the trait see `Item<'a>` as a type
// variable, so they could not give back the borrow which `Cell` puts in it.

pub trait Lend {
    type Item<'a>
    where
        Self: 'a;
    fn lend<'a>(&'a mut self) -> Self::Item<'a>;
}

pub struct Cell {
    pub value: u32,
}

impl Lend for Cell {
    type Item<'a> = &'a mut u32;
    fn lend<'a>(&'a mut self) -> &'a mut u32 {
        &mut self.value
    }
}
