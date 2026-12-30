use std::collections::HashMap;
pub struct Object<'a>(pub &'a [u8]);
pub fn split<'v>(_object: &Object<'_>, value: &'v [u8]) -> Result<(&'v [u8], &'v [u8]), ()> { Ok((value, value)) }
pub fn pairs<'a>(values: impl IntoIterator<Item = (&'a Object<'a>, &'a [u8])>) -> Result<Vec<(&'a [u8], &'a [u8])>, ()> {
    let mut list = Vec::new();
    let mut by_source: HashMap<&[u8], &[u8]> = HashMap::new();
    for (object, value) in values {
        let (from, to) = split(object, value)?;
        if let Some(&previous) = by_source.get(from) {
            if previous != to { return Err(()); }
            continue;
        }
        by_source.insert(from, to);
        list.push((from, to));
    }
    Ok(list)
}
