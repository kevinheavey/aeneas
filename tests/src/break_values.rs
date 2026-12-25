//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! A `break` that leaves several loops and gives the outer one a value

pub fn count(n: u32, limit: u32) -> Result<u32, u32> {
    let mut total = 0;
    let mut k = 0;
    let r: Result<(), u32> = 'o: loop {
        if k >= n {
            break Ok(());
        }
        let mut j = 0;
        while j < k {
            if total >= limit {
                break 'o Err(j);
            }
            total += 1;
            j += 1;
        }
        k += 1;
    };
    r?;
    Ok(total)
}

pub fn find(rows: &[Vec<u32>], key: u32) -> (usize, Option<(usize, u32)>) {
    let mut seen = 0;
    let found = 'rows: {
        for (i, row) in rows.iter().enumerate() {
            for &x in row.iter() {
                seen += 1;
                if x == key {
                    break 'rows Some((i, x));
                }
                if x > 7 {
                    break;
                }
            }
        }
        None
    };
    (seen, found)
}

pub fn owned(rows: &[Vec<u32>], key: u32) -> Vec<u32> {
    let mut i = 0;
    let v: Vec<u32> = 'o: loop {
        if i == rows.len() {
            break Vec::new();
        }
        let mut j = 0;
        let mut before = Vec::new();
        while j < rows[i].len() {
            if rows[i][j] == key {
                break 'o before;
            }
            before.push(rows[i][j]);
            j += 1;
        }
        i += 1;
    };
    v
}
