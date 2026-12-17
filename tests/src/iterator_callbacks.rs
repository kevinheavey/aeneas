//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

#[verify::test]
pub fn search() {
    let xs = [1_u64, 4, 6];
    let mut it = xs.iter();
    assert!(it.find(|&&x| x > 2).copied() == Some(4));
    assert!(it.next().copied() == Some(6));
    assert!(it.find(|_| true).is_none());
    assert!(xs.iter().find(|&&x| x > 8).is_none());
}

fn first(xs: &[u8]) -> Option<u8> {
    xs.get(0).copied()
}

fn lookup(xs: &[u8], at: Option<usize>, len: usize) -> Option<u8> {
    at.and_then(|i| xs.get(i..i + len)).and_then(first)
}

#[verify::test]
pub fn borrowed_result() {
    let xs = [3_u8, 8];
    assert!(lookup(&xs, Some(1), 1) == Some(8));
    assert!(lookup(&xs, Some(1), 2).is_none());
    assert!(lookup(&xs, None, 1).is_none());
}

struct Params<'a> {
    limit: &'a u64,
}

impl Params<'_> {
    fn keep(&self, x: u64) -> bool {
        x > *self.limit
    }
}

fn select(xs: Option<Option<Vec<u64>>>, params: &Params<'_>, extra: u64) -> Vec<u64> {
    // The outer callback borrows a closure which itself captures a borrowed struct.
    let adjust = |x: u64| params.keep(x).then_some(x);

    xs.flatten()
        .unwrap_or_default()
        .into_iter()
        .filter_map(|x| Some(adjust(x)? + extra))
        .collect()
}

#[verify::test]
pub fn nested_callbacks() {
    let mut xs = Vec::new();
    xs.push(5);
    xs.push(1);
    xs.push(7);
    let limit = 3;
    let params = Params { limit: &limit };
    let ys = select(Some(Some(xs)), &params, 2);
    assert!(ys.len() == 2 && ys[0] == 7 && ys[1] == 9);
    assert!(select(Some(None), &params, 2).is_empty());
    assert!(select(None, &params, 2).is_empty());
}

#[verify::test]
pub fn stateful() {
    let mut xs = Vec::new();
    xs.push(1_u64);
    xs.push(2);
    xs.push(3);
    let mut n = 0;
    let mut it = xs.into_iter().filter_map(move |x| {
        n += 1;
        (n > 1).then_some(x + n)
    });
    assert!(it.next() == Some(4));
    assert!(it.next() == Some(6));
    assert!(it.next().is_none());
}

#[cfg(test)]
#[test]
fn check_callbacks() {
    search();
    borrowed_result();
    nested_callbacks();
    stateful();
    borrowed_field();
    stop_on_none();
    transpose_cases();
}

struct View<'a> {
    data: &'a [u8],
}

struct Wrapped<'a> {
    view: View<'a>,
}

impl<'a> std::ops::Deref for Wrapped<'a> {
    type Target = View<'a>;

    fn deref(&self) -> &View<'a> {
        &self.view
    }
}

fn window<'a>(w: &Wrapped<'a>, start: Option<usize>, len: usize) -> Option<&'a [u8]> {
    start.and_then(|i| w.data.get(i..i + len))
}

#[verify::test]
pub fn borrowed_field() {
    let bytes = [1, 7, 9];
    let w = Wrapped { view: View { data: &bytes } };
    assert!(window(&w, Some(1), 2).and_then(first) == Some(7));
    assert!(window(&w, Some(2), 2).is_none());
}

fn collect_prefix(n: usize) -> Option<Vec<usize>> {
    (0..n)
        .map(|i| {
            assert!(i <= 2);
            if i == 2 { None } else { Some(i) }
        })
        .collect()
}

#[verify::test]
pub fn stop_on_none() {
    let xs = collect_prefix(2).unwrap();
    assert!(xs.len() == 2 && xs[0] == 0 && xs[1] == 1);
    assert!(collect_prefix(4).is_none());
}

fn transpose(x: Option<Result<u8, u8>>) -> Result<Option<u8>, u8> {
    x.transpose()
}

#[verify::test]
pub fn transpose_cases() {
    assert!(matches!(transpose(None), Ok(None)));
    assert!(matches!(transpose(Some(Ok(5))), Ok(Some(5))));
    assert!(matches!(transpose(Some(Err(7))), Err(7)));
}
