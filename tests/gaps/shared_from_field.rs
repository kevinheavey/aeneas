struct Lazy<'a> { table: Option<&'a [u32]> }
fn find<'a>(o: &'a [u32], i: usize, lazy: &mut Lazy<'a>) -> Option<u32> {
    let table = match lazy.table { Some(table) => table, None => { lazy.table = Some(o); o } };
    if i < table.len() { Some(table[i]) } else { None }
}
