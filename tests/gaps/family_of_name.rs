pub fn family(name: &[u8]) -> u8 {
    match name {
        [b'.', b'i', b'd', b'a', b't', b'a', ..] | [b'.', b'd', b'i', b'd', b'a', b't', ..] => 1,
        b".edata" => 2,
        [b'.', b'r', b's', b'r', b'c', ..] => 4,
        [b'.', b't', b'l', b's', ..] => 16,
        b".eh_frame" => 128,
        b".llvm.call-graph-profile" => 8,
        _ => 0,
    }
}
