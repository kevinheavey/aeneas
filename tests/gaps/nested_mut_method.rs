pub struct Run<'r> { pub timer: &'r mut usize, pub cursor: usize }
pub struct Round<'x, 'r> { pub run: &'x mut Run<'r> }
impl Round<'_, '_> {
    pub fn widen(&mut self) -> bool { self.run.cursor += 1; self.run.cursor > 3 }
}
