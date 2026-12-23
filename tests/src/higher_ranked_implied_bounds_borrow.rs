//@ [!lean] skip
// A higher-ranked trait bound whose *implied bounds* relate a locally-bound
// (higher-ranked) lifetime to a free lifetime. We accept those which contain no
// nested mutable borrow: each call computes the relations between the lifetimes
// from the instantiated types.
//
// Here the constraint comes from a *borrow*: in `&'a &'b u8` the lifetime `'a`
// of the outer borrow must be shorter than the lifetimes appearing in the
// referent, i.e. `'b: 'a`. Under `for<'a>` this relates the bound `'a` to the
// free `'b` - with no ADT involved.

trait RefTrait<X> {
    fn get(&self) -> X;
}

fn borrow_outlive<'b, P>(_p: &'b P)
where
    P: for<'a> RefTrait<&'a &'b u8>,
{
}
