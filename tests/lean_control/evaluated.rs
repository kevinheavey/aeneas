// The size is known to rustc. Evaluating the layout as a whole should
// leave no external size_of call and preserve the nested field order.
enum Kind {
    Byte,
    Word(u8),
}

struct Layout {
    size: usize,
    fields: (u16, u16),
    kind: Kind,
}

const NARROW: Layout = Layout {
    size: core::mem::size_of::<u16>(),
    fields: (7, 11),
    kind: Kind::Byte,
};
const WIDE: Layout = Layout {
    size: core::mem::size_of::<u64>(),
    fields: (13, 17),
    kind: Kind::Word(42),
};

pub fn select(wide: bool) -> (usize, u16, u16, u8) {
    let row = if wide { WIDE } else { NARROW };
    let tag = match row.kind {
        Kind::Byte => 0,
        Kind::Word(x) => x,
    };
    (row.size, row.fields.0, row.fields.1, tag)
}
