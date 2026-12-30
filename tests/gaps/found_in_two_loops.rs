fn pick(n: usize) -> Result<Option<String>, ()> {
    if n == 7 { Err(()) } else { Ok((n > 3).then(String::new)) }
}
pub fn f3(lists: &[Vec<usize>], k: &mut (usize, usize), first: bool) -> Result<Option<String>, ()> {
    let mut found: Option<String> = None;
    'all: while let Some(list) = lists.get(k.0) {
        while let Some(&n) = list.get(k.1) {
            k.1 += 1;
            if let Some(it) = pick(n)? {
                found = Some(it);
                break 'all;
            }
        }
        *k = (k.0 + 1, 0);
    }
    if first {
        while let Some(list) = lists.get(k.0) {
            k.0 += 1;
            if !list.is_empty() { return Ok(None); }
        }
    }
    if found.is_some() { return Ok(found); }
    Ok(None)
}
