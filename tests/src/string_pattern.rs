//@ [!lean] skip
//@ [lean] subdir=StringPattern
#![feature(register_tool)]
#![register_tool(verify)]

pub fn first(s: &str, delim: char) -> Option<(&str, &str)> {
    s.split_once(delim)
}

pub fn value<'a>(s: &'a str, key: &str) -> Option<&'a str> {
    s.strip_prefix(key)
}

pub fn option(s: &str) -> Option<&str> {
    s.strip_prefix(['/', '-'])
}

pub fn contains(s: &str, needle: &str) -> bool {
    s.contains(needle)
}

pub fn starts(s: &str, prefix: &str) -> bool {
    s.starts_with(prefix)
}

pub fn ends(s: &str, suffix: &str) -> bool {
    s.ends_with(suffix)
}

pub fn trim<'a>(s: &'a str, chars: &[char]) -> &'a str {
    s.trim_start_matches(chars)
}

pub fn equal(s: &str, other: &str) -> bool {
    s.eq_ignore_ascii_case(other)
}

#[verify::test]
pub fn examples() {
    let bananas = "bananas";
    assert!(contains(bananas, "nana"));
    assert!(!contains(bananas, "apples"));
    assert!(starts(bananas, "bana"));
    assert!(!starts(bananas, "nana"));
    assert!(bananas.starts_with(&['b', 'a', 'n', 'a']));
    assert!(bananas.starts_with(&['a', 'b', 'c', 'd']));
    assert!(first("cfg", '=').is_none());
    let Some((k, v)) = first("cfg=", '=') else {
        panic!()
    };
    assert!(k == "cfg" && v.is_empty());
    let Some((k, v)) = first("cfg=foo", '=') else {
        panic!()
    };
    assert!(k == "cfg" && v == "foo");
    let Some((k, v)) = first("cfg=foo=bar", '=') else {
        panic!()
    };
    assert!(k == "cfg" && v == "foo=bar");
    assert!("11foo1bar11".trim_start_matches('1') == "foo1bar11");
    assert!(trim("12foo1bar12", &['1', '2']) == "foo1bar12");
    let Some(v) = value("foo:bar", "foo:") else {
        panic!()
    };
    assert!(v == "bar");
    assert!(value("foo:bar", "bar").is_none());
    let Some(v) = value("foofoo", "foo") else {
        panic!()
    };
    assert!(v == "foo");
    assert!(equal("Ferris", "FERRIS"));
    assert!(equal("Ferrös", "FERRöS"));
    assert!(!equal("Ferrös", "FERRÖS"));
}

#[verify::test]
pub fn string_patterns() {
    assert!("é".starts_with('é'));
    assert!("éclair".starts_with("éc"));
    assert!("".starts_with(""));
    assert!(!"".starts_with('a'));
    assert!("x🦀y".contains('🦀'));
    assert!("a\0b".contains("\0b"));
    assert!(!"é".contains("e"));
    assert!("".contains(""));
    assert!(!"abc".contains([]));
    let Some((left, right)) = first("aé=bé=c", 'é') else {
        panic!()
    };
    assert!(left == "a" && right == "=bé=c");
    let Some((left, right)) = "ababa".split_once("aba") else {
        panic!()
    };
    assert!(left.is_empty() && right == "ba");
    let Some((left, right)) = "é".split_once("") else {
        panic!()
    };
    assert!(left.is_empty() && right == "é");
    assert!(first("é", '=').is_none());
    let Some(rest) = option("-/name") else {
        panic!()
    };
    assert!(rest == "/name");
    assert!(option("abc").is_none());
    let Some(rest) = value("--é=", "--é=") else {
        panic!()
    };
    assert!(rest.is_empty());
    assert!(value("--é", "é").is_none());
    assert!("ééX".trim_start_matches('é') == "X");
    assert!("aaabc".trim_start_matches("aa") == "abc");
    assert!("---".trim_start_matches('-').is_empty());
    assert!("x".trim_start_matches("") == "x");
    assert!("éFoo".eq_ignore_ascii_case("éfOo"));
    assert!(!"É".eq_ignore_ascii_case("é"));
    assert!(!"Aa".eq_ignore_ascii_case("a"));
    assert!(ends("-macos_version_min", "_version_min"));
    assert!(!ends("_version_min=x", "_version_min"));
    assert!(!ends("ab", "cab"));
    assert!(ends("", ""));
    assert!(ends("é", ""));
    assert!(ends("abé", "bé"));
    assert!("abé".ends_with('é'));
    assert!(!"abé".ends_with('b'));
    assert!("abé".ends_with(['!', 'é']));
    assert!("abé".ends_with(&['é', '!']));
    assert!(!"abé".ends_with(['a', 'b']));
}

#[cfg(test)]
#[test]
fn native() {
    examples();
    string_patterns();
}
