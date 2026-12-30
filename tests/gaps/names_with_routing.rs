pub struct Routing<'a> { list: &'a [String] }
fn name<'a>(section: &'a String, routing: &'a Routing) -> &'a str { section }
pub fn root(sections: &[String], list: &[String]) -> usize {
    let routing = Routing { list };
    let mut names = Vec::new();
    for section in sections { names.push(name(section, &routing)); }
    names.len()
}
