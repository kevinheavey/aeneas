//@ [!lean] skip
//! Methods of a trait that return `impl Trait`.
pub struct Token;
pub struct Map<I, F> {
    base: I,
    f: F,
}
pub struct Keep<I, F> {
    base: I,
    f: F,
}
pub trait Items: Sized {
    type Item;
    fn next(&mut self) -> Option<Self::Item>;
    fn map<R, F: Fn(Self::Item) -> R>(self, f: F) -> Map<Self, F> {
        Map { base: self, f }
    }
    fn keep<R, F: Fn(Self::Item) -> Option<R>>(self, f: F) -> Keep<Self, F> {
        Keep { base: self, f }
    }
}
impl<R, I: Items, F: Fn(I::Item) -> R> Items for Map<I, F> {
    type Item = R;
    fn next(&mut self) -> Option<R> {
        match self.base.next() {
            Some(x) => Some((self.f)(x)),
            None => None,
        }
    }
}
impl<R, I: Items, F: Fn(I::Item) -> Option<R>> Items for Keep<I, F> {
    type Item = R;
    fn next(&mut self) -> Option<R> {
        match self.base.next() {
            Some(x) => (self.f)(x),
            None => None,
        }
    }
}
pub struct Once(pub Option<u32>);
impl Items for Once {
    type Item = u32;
    fn next(&mut self) -> Option<u32> {
        self.0.take()
    }
}
pub trait ItemsExt: Items {
    /// A type with a closure in it.
    fn map_with<R>(
        self,
        f: impl Fn(&Token, Self::Item) -> R,
    ) -> Map<Self, impl Fn(Self::Item) -> R> {
        self.map(move |x| f(&Token, x))
    }
    /// Only the trait is known.
    fn keep_with<R>(self, f: impl Fn(&Token, Self::Item) -> Option<R>) -> impl Items<Item = R> {
        self.keep(move |x| f(&Token, x))
    }
    fn first(mut self) -> Option<Self::Item> {
        self.next()
    }
}
impl<I: Items> ItemsExt for I {}
pub fn mapped(x: u32) -> Option<bool> {
    Once(Some(x)).map_with(|_, x| x > 3).first()
}
pub fn kept(x: u32) -> Option<u32> {
    Once(Some(x))
        .keep_with(|_, x| if x > 3 { Some(x) } else { None })
        .first()
}
pub fn plain(x: u32) -> Option<u32> {
    Once(Some(x)).first()
}
