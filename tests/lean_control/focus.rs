// The inner closure inherits FLIP but captures a byte. Inferring FLIP
// from that byte would leave the caller with an unsolved metavariable.
fn flip(x: u8) -> u8 {
    !x
}

pub fn parent<const FLIP: bool>(mask: u8, input: u8) -> u8 {
    let key = |x: u8| {
        let apply = |y: u8| if FLIP { flip(y) } else { y } ^ mask;
        apply(x)
    };
    key(input)
}

pub fn unrelated(x: u8) -> u8 {
    x.wrapping_add(2)
}

pub fn second(x: u8) -> u8 {
    x.wrapping_add(1)
}
