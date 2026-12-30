pub struct Run<'r, 'a> { pub ids: &'r [usize], pub names: Vec<&'a str>, pub cursor: usize }
pub struct Round<'x, 'r, 'a> { pub run: &'x mut Run<'r, 'a>, pub parallel: Option<usize> }
impl Round<'_, '_, '_> {
    pub fn widen(&mut self) -> bool {
        let run = &mut *self.run;
        if run.cursor < run.ids.len() { run.cursor += 1; true } else { false }
    }
}
