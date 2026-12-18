// Neither root is referenced by a local function.
pub fn selected(x: bool) -> bool {
    !x
}

pub trait Flip {
    fn flip(self) -> bool;
}

pub struct Flag(pub bool);

impl Flip for Flag {
    fn flip(self) -> bool {
        !self.0
    }
}
