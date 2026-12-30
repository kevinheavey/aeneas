use std::collections::HashMap;
pub struct Section { key: u32, name: String }
pub fn root(sections: &[Section], output: &mut Vec<u32>) -> usize {
    let mut by_input = HashMap::new();
    let mut by_name = HashMap::new();
    let mut last = 0;
    for section in sections {
        last = *by_input.entry(section.key).or_insert_with(|| {
            *by_name.entry(&section.name).or_insert_with(|| { output.push(section.key); output.len() })
        });
    }
    last
}
