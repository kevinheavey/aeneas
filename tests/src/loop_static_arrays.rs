//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Loops inside of loops, over an array of constant strings

/// Decode the escapes `%[comma]`, `%[lbrace]` and `%[rbrace]`
pub fn decode(bytes: &[u8], out: &mut Vec<u8>) {
    let mut at = 0;
    while at < bytes.len() {
        let mut byte = bytes[at];
        if byte == b'%' {
            for (name, decoded) in [
                (b"%[comma]".as_slice(), b','),
                (b"%[lbrace]", b'{'),
                (b"%[rbrace]", b'}'),
            ] {
                if bytes[at..].starts_with(name) {
                    byte = decoded;
                    at += name.len() - 1;
                    break;
                }
            }
        }
        out.push(byte);
        at += 1;
    }
}
