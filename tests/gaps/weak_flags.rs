use std::collections::HashMap;
pub struct S<'a> { pub name: &'a str, pub undefined: bool, pub weak: bool }
pub fn weak<'a>(objects: &[Vec<S<'a>>]) -> HashMap<&'a str, bool> {
    let mut weak = HashMap::new();
    for o in objects {
        for s in o.iter().filter(|s| s.undefined) { *weak.entry(s.name).or_insert(true) &= s.weak; }
    }
    weak
}
