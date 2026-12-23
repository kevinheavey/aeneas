//@ [!lean] skip
//@ [lean] known-failure
// A higher-ranked trait bound whose *implied bounds* relate a locally-bound
// (higher-ranked) lifetime to a free lifetime is rejected if the type contains
// nested mutable borrows: the backward functions would depend on the relation.

trait RefTrait<X> {
    fn get(&self) -> X;
}

fn borrow_outlive<'b, P>(_p: &'b P)
where
    P: for<'a> RefTrait<&'a mut &'b mut u8>,
{
}
