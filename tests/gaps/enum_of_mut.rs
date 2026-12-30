enum Out<'s, 'a> { Keep { index: &'s mut Vec<&'a [u8]>, seen: &'s mut bool }, Refuse }
fn walk<'a>(data: &'a [u8], out: &mut Out<'_, 'a>) -> bool {
    let mut at = 0;
    while at < data.len() {
        let Out::Keep { index, seen } = out else { return false };
        if !**seen { index.push(&data[at..]); **seen = true; }
        at += 1;
    }
    true
}
