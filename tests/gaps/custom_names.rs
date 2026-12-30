pub struct Custom<'a> { pub name: String, pub bytes: &'a [u8] }
pub struct Object<'a> { pub custom: Vec<Custom<'a>> }
pub fn c1<'p,'a>(customs: &'p [Custom<'a>]) -> Vec<&'p str> {
    let mut names = Vec::new();
    for custom in customs { names.push(custom.name.as_str()); }
    names }
