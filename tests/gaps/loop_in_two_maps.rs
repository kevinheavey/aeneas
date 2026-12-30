use std::collections::HashMap;
pub struct Names<'a> { names: HashMap<&'a [u8], &'a [u8]>, ordered: Vec<(&'a [u8], &'a [u8])> }
impl<'a> Names<'a> {
    pub fn redirect(&mut self, stop: impl Fn(&[u8]) -> bool) {
        for (&name, target) in &mut self.names { if stop(target) { *target = name; } }
        for (name, target) in &mut self.ordered { *target = self.names[*name]; }
    }
}
