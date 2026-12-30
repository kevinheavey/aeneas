pub struct M { pulled: Vec<usize> }
impl M {
    pub fn step(&mut self, mut retry: impl FnMut(usize, &Vec<usize>) -> Option<usize>) -> bool {
        self.again(3, &mut retry)
    }
    fn again(&mut self, name: usize, retry: &mut impl FnMut(usize, &Vec<usize>) -> Option<usize>) -> bool {
        if let Some(next) = retry(name, &self.pulled) { self.pulled.push(next); true } else { false }
    }
}
pub fn walk(mut retry: impl FnMut(usize, &Vec<usize>) -> Option<usize>) -> M {
    let mut m = M { pulled: vec![] };
    while m.step(&mut retry) {}
    m
}
