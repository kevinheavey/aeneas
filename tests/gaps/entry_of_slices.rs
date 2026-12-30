use std::collections::HashMap;
pub fn entry_borrowed(aliases: &[(&[u8], &[u8])]) -> usize {
    let mut waiting = HashMap::<&[u8], Vec<usize>>::default();
    for (at, (_, to)) in aliases.iter().enumerate() { waiting.entry(to).or_default().push(at); }
    waiting.len()
}
