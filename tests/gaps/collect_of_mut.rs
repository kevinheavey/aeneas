pub struct Table { starts: Vec<usize>, entries: Vec<u64> }
impl Table {
    pub fn iter_mut(&mut self) -> impl Iterator<Item = &mut [u64]> + '_ {
        let mut rest = self.entries.as_mut_slice();
        self.starts.windows(2).map(move |pair| rest.split_off_mut(..pair[1] - pair[0]).unwrap())
    }
}
pub fn clear(mut table: Table) -> Table {
    let rows: Vec<&mut [u64]> = table.iter_mut().collect();
    for row in rows { row[0] = 0; }
    table
}
