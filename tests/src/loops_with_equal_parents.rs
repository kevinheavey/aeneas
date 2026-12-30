//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! A loop that calls a function with several lifetimes. An abstraction for them
//! has several parents. Its set of parents can be the same before and after an
//! iteration, but be another tree in memory, so Aeneas has to compare it as a set.

pub struct Names<'c, 'a> {
    pub list: &'c [&'a str],
    pub kind: &'static str,
}

pub struct Rows<'a> {
    pub names: Vec<&'a str>,
}

fn add<'a>(rows: &mut Rows<'a>, names: &Names<'_, 'a>, i: usize) {
    rows.names.push(names.list[i]);
}

pub fn add_all<'a>(rows: &mut Rows<'a>, names: &Names<'_, 'a>, refs: &[usize]) {
    for i in 0..refs.len() {
        add(rows, names, refs[i]);
    }
}
