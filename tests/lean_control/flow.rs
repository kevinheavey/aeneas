pub fn choose(flag: bool, k: u8) -> u8 {
    if flag {
        classify(k)
    } else {
        7
    }
}

fn classify(k: u8) -> u8 {
    match k {
        1 | 3 => 42,
        2 => 72,
        _ => 0,
    }
}

pub fn cycle(mut again: bool) {
    while again {
        again = false;
    }
}

pub fn check(text: &str) -> bool {
    text == "quote: \"\t\n\\é"
}

pub mod other {
    pub fn check() {}
}
