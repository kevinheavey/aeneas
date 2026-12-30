#!/usr/bin/env python3
"""Compare random functions that write through mutable borrows with their translations.

    tests/random_borrows.py                       # two fixed seeds, a few minutes
    tests/random_borrows.py --seeds 100-160 --keep /tmp/random

Generate small Rust functions, run them, evaluate their Lean translations on the same input, and
compare what they return and write. Fail if a result differs. A function that Aeneas or Lean rejects
is no failure, but fail if that happens to most of them, since then nothing is tested.

Uses the pinned Charon toolchain (AENEAS_EXE, CHARON_EXE) and the built Lean library.
"""

import argparse
import os
import random
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

HEAD = """\
#![allow(warnings)]
pub fn put(s: &mut [u64], i: usize, v: u64) -> u64 { let old = s[i]; s[i] = v; old }
pub fn last(s: &[u64]) -> u64 { s[s.len() - 1] }
pub fn pick<'a>(x: &'a mut [u64], y: &'a mut [u64], c: bool) -> &'a mut [u64] { if c { x } else { y } }
pub fn flip<'a>(x: &'a mut [u64], y: &'a mut [u64], c: bool) -> (&'a mut [u64], &'a mut [u64]) {
    if c { (x, y) } else { (y, x) }
}
fn pick_any<T>(x: T, y: T, c: bool) -> T { if c { x } else { y } }
fn pass_any<T>(x: T, y: T, c: bool) -> T { let (x, y) = flip_any(x, y, c); pick_any(y, x, c) }
fn flip_any<T>(x: T, y: T, c: bool) -> (T, T) { if c { (x, y) } else { (y, x) } }
pub fn each<F: FnMut(usize)>(n: usize, mut f: F) { for i in 0..n { f(i); } }
pub fn each_item<F: FnMut(&mut u64)>(s: &mut [u64], mut f: F) { for x in s { f(x); } }
fn both(x: &mut u64, y: &mut u64, f: impl Fn(&mut u64, &mut u64)) { f(x, y); f(y, x); }
fn answer(x: &mut u64, f: impl Fn(&mut u64) -> (u64, u64)) -> u64 { let (a, b) = f(x); u64::wrapping_add(a, u64::wrapping_mul(b, 3)) }
fn on_rows(s: &mut [u64], t: &[u64], f: impl Fn(&mut [u64], &[u64])) { f(s, t); f(s, &t[1..]); }
fn cross(x: &mut u64, y: &mut u64) { *x = u64::wrapping_add(u64::wrapping_mul(*x, 3), *y); *y ^= 1; }
fn bump(x: &mut u64) -> (u64, u64) { let old = *x; *x ^= 5; (old, 2) }
fn shift(s: &mut [u64], t: &[u64]) { s[1] = u64::wrapping_mul(s[0], 5); s[0] = t[0]; }
fn mix(s: &mut [u64], t: &[u64]) { s[2] ^= t[1]; s[3] = u64::wrapping_add(s[3], t[0]); }
pub fn until<F: FnMut(u64) -> Result<(), u64>>(s: &[u64], mut f: F) -> Result<(), u64> { for &x in s { f(x)?; } Ok(()) }
pub fn row<'a>(t: &'a mut [&mut [u64]], i: usize) -> &'a mut [u64] { t[i] }
pub trait Rows { fn set(&mut self, i: usize, j: usize, v: u64); }
impl Rows for [&mut [u64]] { fn set(&mut self, i: usize, j: usize, v: u64) { self[i][j] = v; } }
pub fn fill<R: Rows + ?Sized>(t: &mut R, v: u64) { for i in 0..3 { t.set(i, 1, v); } }
/// A structure that borrows
pub struct Pair<'a> { pub p: &'a mut [u64], pub q: &'a mut [u64], pub n: u64 }
impl Pair<'_> {
    pub fn step(&mut self, v: u64) { self.p[(v & 3) as usize] = v; self.q[1] ^= self.n; self.n = u64::wrapping_add(self.n, 1); }
}
/// A structure that owns nested tables
pub struct Inner { pub xs: Vec<u64>, pub sum: u64 }
pub struct Tables { pub rows: Vec<Vec<u64>>, pub inner: Inner }
impl Inner {
    pub fn add(&mut self, i: usize, v: u64) { self.xs[i] = v; self.sum = u64::wrapping_add(self.sum, v); }
}
impl Tables {
    pub fn copy_row(&mut self, i: usize, j: usize) { let v = self.rows[i][j]; self.inner.add(j, v); self.rows[j % 3][i] ^= self.inner.sum; }
    pub fn at(&mut self, i: usize) -> &mut Vec<u64> { &mut self.rows[i] }
}
"""
SIGNATURE = "(t: &mut [&mut [u64]], s: &mut Tables, a: &mut [u64], b: &mut [u64], n0: u64) -> (u64, u64)"
# The table, the structure (rows, xs and sum), two slices and a number
INPUTS = [
    ([[1, 2, 3, 4], [5, 6, 7, 8], [9, 10, 11, 12]], ([[21, 22, 23, 24], [25, 26, 27, 28], [29, 30, 31, 32]], [33, 34, 35, 36], 1),
     [13, 14, 15, 16], [17, 18, 19, 20], 0),
    ([[8, 1, 6, 2], [3, 3, 0, 9], [7, 5, 4, 2]], ([[4, 0, 2, 5], [1, 9, 3, 3], [6, 2, 8, 0]], [5, 0, 7, 1], 3),
     [6, 0, 1, 8], [2, 2, 7, 1], 5),
]


class Generator:
    """The context `c` has the names in scope: `slices` of 4 numbers, `tables` with 3 rows of them,
    `refs` to a number, `nums`, `index` below 4 and `rows` below 3. `loop` says whether a `break` is
    possible, and `step` that a `continue` would skip the step of a `while`. With `iterators`, also use
    nested iterators, callbacks and options."""

    def __init__(self, rng, iterators=False):
        self.rng, self.count, self.iterators = rng, 0, iterators

    def fresh(self, prefix):
        self.count += 1
        return f"{prefix}{self.count}"

    def scope(self, c, **changes):
        if "loop" in changes:
            changes.setdefault("step", False)
        return {**c, **changes}

    def index(self, c):
        if c["index"] and self.rng.random() < 0.6:
            return self.rng.choice(c["index"])
        return str(self.rng.randint(0, 3))

    def row(self, c):
        if c["rows"] and self.rng.random() < 0.5:
            return self.rng.choice(c["rows"])
        return str(self.rng.randint(0, 2))

    def expr(self, c, depth=0):
        r = self.rng
        kinds = ["literal", "num"]
        kinds += ["element"] * 2 if c["slices"] else []
        kinds += ["cell"] if c["tables"] else []
        kinds += ["ref"] * 2 if c["refs"] else []
        kinds += ["index"] if c["index"] else []
        kinds += ["op"] * 3 if depth < 2 else []
        match r.choice(kinds):
            case "literal":
                return f"{r.randint(1, 9)}u64"
            case "num":
                return r.choice(c["nums"])
            case "element":
                return f"{r.choice(c['slices'])}[{self.index(c)}]"
            case "cell":
                return f"{r.choice(c['tables'])}[{self.row(c)}][{self.index(c)}]"
            case "ref":
                return f"*{r.choice(c['refs'])}"
            case "index":
                return f"({r.choice(c['index'])} as u64)"
        x, y = self.expr(c, depth + 1), self.expr(c, depth + 1)
        return r.choice([f"u64::wrapping_add({x}, {y})", f"u64::wrapping_mul({x}, {y})", f"({x} ^ {y})"])

    def cond(self, c):
        r = self.rng
        if self.iterators and r.random() < 0.1:
            # Many exits lead to the same code
            parts = [f"({self.test(c)} {r.choice(['&&', '||'])} {self.test(c)})" for _ in range(r.randint(3, 6))]
            return parts[0] + "".join(f" {r.choice(['&&', '||'])} {part}" for part in parts[1:]).replace(" && ", " && !", 1)
        return self.test(c)

    def test(self, c):
        r = self.rng
        return f"{self.expr(c, 1)} & {r.choice([1, 3, 7])} {r.choice(['==', '!=', '<'])} {r.randint(1, 3)}"

    def write(self, c):
        r = self.rng
        places = [r.choice(c["nums"])]
        if c["slices"]:
            places += [f"{r.choice(c['slices'])}[{self.index(c)}]"] * 3
        if c["tables"]:
            places += [f"{r.choice(c['tables'])}[{self.row(c)}][{self.index(c)}]"] * 2
        if c["refs"]:
            places += [f"*{r.choice(c['refs'])}"] * 3
        return f"{r.choice(places)} = {self.expr(c)};"

    def nest(self, head, body):
        return [f"{head} {{".strip(), *(f"    {line}" for line in body), "}"]

    def body(self, c, depth, n=None, **changes):
        c = self.scope(c, **changes)
        return [line for _ in range(n or self.rng.randint(1, 3)) for line in self.statement(c, depth + 1)]

    def leave(self, c):
        return "break;" if c["step"] else self.rng.choice(["break;", "continue;"])

    def statement(self, c, depth):
        r = self.rng
        kinds = ["write"] * 5
        if depth < 3:
            kinds += ["if"] * 3 + ["for"]
            if c["slices"]:
                kinds += ["iter", "iter", "enumerate", "reborrow", "get_mut", "put", "last", "while", "label", "split", "closure"]
            if len(c["slices"]) > 1:
                kinds += ["zip", "next", "next", "late_next", "pick", "flip", "choose", "pair", "vec"]
            if c["tables"]:
                kinds += ["row", "rows", "rows", "rows_enumerate", "rows_zip", "rows_get", "rows_nested", "rows_nested", "rows_for", "rows_split"]
            if "t" in c["tables"]:
                kinds += ["row_call", "trait"]
            if c["s"] and "s.rows" in c["tables"] and "s.inner.xs" in c["slices"]:
                kinds += ["method", "method", "method_row"]
        if self.iterators and depth < 3 and c["slices"]:
            kinds += ["chunks", "zip_nested", "zip_nested", "collect", "callback", "callback", "option", "option", "try_each", "value", "search", "lazy", "retain", "update", "update"] * 2
        if c["loop"]:
            kinds += ["leave"] * 2
        if depth > 0:
            kinds += ["return"]
        kind = r.choice(kinds)
        x, y, i = self.fresh("x"), self.fresh("y"), self.fresh("i")
        # One or two slices or a table that this statement borrows, and the scope without them
        two = r.sample(c["slices"], min(2, len(c["slices"])))
        one, other = (two + [None, None])[:2]
        table = r.choice(c["tables"]) if c["tables"] else None
        rest = [s for s in c["slices"] if s != one]
        both = [s for s in rest if s != other]
        tables = [t for t in c["tables"] if t != table]
        refs, index, rows = c["refs"], c["index"], c["rows"]

        def arg(s):
            return f"&mut {s}[..]" if s.startswith("s.") else s
        match kind:
            case "write":
                return [self.write(c)]
            case "if":
                lines = self.nest(f"if {self.cond(c)}", self.body(c, depth))
                if r.random() < 0.5:
                    lines = lines[:-1] + ["} else {"] + [f"    {line}" for line in self.body(c, depth)] + ["}"]
                return lines
            case "leave":
                return [f"if {self.cond(c)} {{ {self.write(c)} {self.leave(c)} }}"]
            case "return":
                return [f"if {self.cond(c)} {{ return (n, m); }}"]
            case "for":
                return self.nest(f"for {i} in 0..{r.randint(2, 4)}usize", self.body(c, depth, index=index + [i], loop=True))
            case "while":
                skip = [f"if {self.cond(c)} {{ {i} += 1; continue; }}"] if r.random() < 0.4 else []
                body = self.body(c, depth, index=index + [i], loop=True, step=True)
                return [f"let mut {i} = 0usize;"] + self.nest(f"while {i} < 4", skip + body + [f"{i} += 1;"])
            case "label":
                label = self.fresh("'l")
                inner = self.body(c, depth + 1, slices=rest, refs=refs + [x], index=index + [i], loop=True)
                inner += [f"if {self.cond(c)} {{ {r.choice(['break', 'continue'])} {label}; }}"]
                return self.nest(f"{label}: for {i} in 0..3usize", self.body(c, depth, 1, index=index + [i], loop=True)
                                 + self.nest(f"for {x} in {one}.iter_mut()", inner))
            case "iter":
                return self.nest(f"for {x} in {one}.iter_mut()", self.body(c, depth, slices=rest, refs=refs + [x], loop=True))
            case "enumerate":
                return self.nest(f"for ({i}, {x}) in {one}.iter_mut().enumerate()",
                                 self.body(c, depth, slices=rest, refs=refs + [x], index=index + [i], loop=True))
            case "zip":
                return self.nest(f"for ({x}, &{y}) in {one}.iter_mut().zip({other}.iter())",
                                 self.body(c, depth, slices=both, refs=refs + [x], loop=True) + [f"*{x} = u64::wrapping_add(*{x}, {y});"])
            case "next":
                it, end = self.fresh("it"), r.choice(["break", "break", "return (n, m)"])
                body = self.body(c, depth, slices=both, refs=refs + [x, y], loop=True)
                return [f"let mut {it} = {other}.iter_mut();"] + self.nest(
                    f"for {x} in {one}.iter_mut()", [f"let Some({y}) = {it}.next() else {{ {end} }};"] + body)
            case "late_next":
                it, inner = self.fresh("it"), self.scope(c, slices=both, refs=refs + [x], loop=True)
                body = self.nest(f"if let Some({y}) = {it}.next()", self.body(inner, depth + 1, refs=refs + [x, y]))
                return [f"let mut {it} = {other}.iter_mut();"] + self.nest(
                    f"for {x} in {one}.iter_mut()", [f"if {self.cond(inner)} {{ {r.choice(['break', 'continue', 'return (n, m)'])}; }}"] + body)
            case "reborrow":
                return self.nest("", [f"let {x} = &mut {one}[{self.index(c)}];"] + self.body(c, depth, slices=rest, refs=refs + [x]))
            case "get_mut":
                return self.nest(f"if let Some({x}) = {one}.get_mut({self.index(c)} + {r.randint(0, 2)})",
                                 self.body(c, depth, slices=rest, refs=refs + [x]))
            case "put":
                return [f"let {x} = {self.expr(c)};", f"let {y} = put({arg(one)}, {self.index(c)}, {x});", f"{r.choice(c['nums'])} = {y};"]
            case "last":
                return [f"{r.choice(c['nums'])} = last(&{one}[..]);"]
            case "split":
                less = self.scope(c, slices=rest)
                return self.nest("", [f"let ({x}, {y}) = {one}.split_at_mut({r.randint(1, 3)});",
                                      f"{x}[0] = {self.expr(less)};", f"{y}[0] = {self.expr(less)};"]
                                 + self.nest(f"for {i} in {x}.iter_mut()", self.body(less, depth + 1, refs=refs + [i], loop=True)))
            case "pick":
                return self.nest("", [f"let {y} = {self.cond(c)};", f"let {x} = {r.choice(("pick", "pick_any", "pass_any"))}({arg(one)}, {arg(other)}, {y});"]
                                 + self.body(c, depth, slices=both + [x]))
            case "flip":
                flag = self.fresh("c")
                return self.nest("", [f"let {flag} = {self.cond(c)};", f"let ({x}, {y}) = {r.choice(("flip", "flip_any"))}({arg(one)}, {arg(other)}, {flag});"]
                                 + self.body(c, depth, slices=both + [x, y]))
            case "choose":
                return self.nest("", [f"let {x} = if {self.cond(c)} {{ &mut {one}[..] }} else {{ &mut {other}[..] }};"]
                                 + self.body(c, depth, slices=both + [x]))
            case "chunks":
                size = r.randint(1, 3)
                exact = r.random() < 0.5
                chunk = f"{one}.{'chunks_exact_mut' if exact else 'chunks_mut'}({size})"
                last = r.choice([f"{x}[0]", f"{x}[{size - 1}]" if exact else f"{x}[{x}.len() - 1]"])
                inner = self.scope(c, slices=rest, index=index + [i], nums=c["nums"] + [last], loop=True)
                return self.nest(f"for ({i}, {x}) in {chunk}.enumerate()", self.body(inner, depth))
            case "zip_nested":
                chosen = r.sample(c["slices"], r.randint(1, len(c["slices"])))
                less, iterator, pattern = self.scope(c, slices=[s for s in c["slices"] if s not in chosen], loop=True), "", ""
                for k, s in enumerate(chosen):
                    name, mutable = f"{x}_{k}", r.random() < 0.7
                    item = f"{s}.iter_mut()" if mutable else f"{s}.iter()"
                    less = self.scope(less, refs=less["refs"] + [name]) if mutable else less
                    iterator, pattern = (f"{iterator}.zip({item})", f"({pattern}, {name})") if k else (item, name)
                if r.random() < 0.5:
                    iterator, pattern, less = f"{iterator}.enumerate()", f"({i}, {pattern})", self.scope(less, index=index + [i])
                return self.nest(f"for {pattern} in {iterator}", self.body(less, depth))
            case "collect":
                num = r.choice(c["nums"])
                less = self.scope(c, slices=[], tables=[], s=False, loop=False, nums=[n for n in c["nums"] if n[0] != "s"] or ["7u64"])
                change = [f"{num} = {self.expr(less)} ^ *{x};"] if r.random() < 0.6 else []
                return self.nest("", [f"let {y}: Vec<u64> = {one}.iter().map(|{x}| {{", *[f"    {line}" for line in change],
                                      f"    u64::wrapping_add({self.expr(less)}, *{x})", "}).collect();",
                                      f"{r.choice(c['nums'])} = {y}[{r.randint(0, 3)}];"])
            case "callback":
                # A closure can't return from the function
                less = self.scope(c, slices=rest, loop=False)
                if r.random() < 0.5:
                    less = self.scope(less, refs=refs + [x])
                    return [f"each_item({arg(one)}, |{x}| {{", *[f"    {self.write(less)}" for _ in range(r.randint(1, 3))], "});"]
                stop = f"if {self.cond(less)} {{ return Err({x}); }}"
                return self.nest("", [f"let {y} = until(&{one}[..], |{x}| {{", f"    {stop}",
                                      *[f"    {self.write(less)}" for _ in range(r.randint(1, 2))], "    Ok(())", "});",
                                      f"if let Err(e) = {y} {{ {r.choice(c['nums'])} = e; }}"])
            case "update":
                # The function that gets the callback has to give back what it writes to its arguments
                less = self.scope(c, slices=both, loop=False)
                num = r.choice(c["nums"])
                shape = r.choice(["both", "on_rows"] if other else ["answer"]) if r.random() < 0.7 else "answer"
                if shape == "answer":
                    given = r.choice(["bump", f"|{x}| {{ *{x} = {self.expr(self.scope(less, refs=refs + [x]))}; ({self.expr(less)}, *{x}) }}"])
                    return self.nest("", [f"let {y} = answer(&mut {one}[{self.index(c)}], {given});", f"{num} = {y};"])
                if shape == "both":
                    inner = self.scope(less, refs=refs + [x, y])
                    given = r.choice(["cross", f"|{x}, {y}| {{ *{x} = {self.expr(inner)}; *{y} = {self.expr(inner)}; }}"])
                    return [f"both(&mut {one}[{self.index(c)}], &mut {other}[{self.index(c)}], {given});"]
                inner = self.scope(less, slices=[x], refs=[], tables=[], s=False)
                given = r.choice(["shift", "mix", f"|{x}, {y}| {{ {x}[{self.index(c)}] = {self.expr(inner)}; {x}[{r.randint(0, 3)}] = {y}[{r.randint(0, 2)}]; }}"])
                return [f"on_rows({arg(one)}, &{other}[..], {given});"]
            case "try_each":
                # Nor can this one, but its loops can leave it
                less = self.scope(c, slices=rest, refs=refs + [x], loop=False)
                stop = lambda: f"if {self.cond(less)} {{ return Err({self.expr(less)}); }}"
                body = [self.write(less), stop()]
                if r.random() < 0.7:
                    inside = [self.write(less), stop()]
                    r.shuffle(inside)
                    body += self.nest(f"for {i} in 0..{r.randint(1, 3)}usize", inside)
                body += [self.write(less)] if r.random() < 0.5 else []
                return self.nest("", [f"let {y}: Result<(), u64> = {one}.iter_mut().try_for_each(|{x}| {{", *[f"    {line}" for line in body],
                                      "    Ok(())", "});", f"if let Err(e) = {y} {{ {r.choice(c['nums'])} = e; }}"])
            case "search":
                less = self.scope(c, slices=rest, refs=refs + [x], loop=False)
                writes = [self.write(less) for _ in range(r.randint(1, 2))]
                method = r.choice(["any", "all", "find_map"])
                last = self.cond(less)
                if method == "find_map":
                    last = f"if {last} {{ Some({self.expr(less)}) }} else {{ None }}"
                elif r.random() < 0.5:
                    writes.insert(1, f"if {self.cond(less)} {{ return {r.choice(['true', 'false'])}; }}")
                then = f"if let Some(v) = {y} {{ {r.choice(c['nums'])} = v; }}" if method == "find_map" else f"if {y} {{ {self.write(c)} }}"
                return self.nest("", [f"let {y} = {one}.iter_mut().{method}(|{x}| {{", *[f"    {line}" for line in writes], f"    {last}", "});", then])
            case "lazy":
                # The closure and the loop change different variables
                num = r.choice(c["nums"])
                less = self.scope(c, slices=[], tables=[], refs=["*" + y], index=[], nums=[num], loop=False)
                nums = [n for n in c["nums"] if n != num] or ["7u64"]
                change = f"{num} = {self.expr(less)} ^ **{y};"
                if r.random() < 0.6:
                    adapter = f"iter_mut().filter(|{y}| {{ {change} {self.cond(less)} }})"
                    body = self.scope(c, slices=rest, refs=refs + [x], nums=nums, s=False, loop=True)
                else:
                    change = change.replace("**", "*")
                    adapter = f"iter().map(|{y}| {{ {change} {num} & 7 }})"
                    body = self.scope(c, slices=rest, nums=nums + [x], s=False, loop=True)
                return self.nest(f"for {x if 'filter' in adapter else 'mut ' + x} in {one}.{adapter}",
                                 self.body(body, depth) if len(nums) > 1 or nums != ["7u64"] else [])
            case "retain":
                items, num = self.fresh("v"), r.choice(c["nums"])
                mutable = r.random() < 0.4
                less = self.scope(c, slices=rest, refs=(refs + [x]) if mutable else refs, loop=False)
                writes = [self.write(less) for _ in range(r.randint(1, 2))] + ([] if mutable else [f"{num} = u64::wrapping_add({num}, *{x});"])
                if r.random() < 0.5:
                    writes.insert(1, f"if {self.cond(less)} {{ return {r.choice(['true', 'false'])}; }}")
                return self.nest("", [f"let mut {items}: Vec<u64> = Vec::new();", *self.nest(f"for {x} in {one}.iter()", [f"{items}.push(*{x});"]),
                                      f"{items}.{'retain_mut' if mutable else 'retain'}(|{x}| {{", *[f"    {line}" for line in writes],
                                      f"    {self.cond(less)}", "});", f"{num} = {items}.len() as u64;",
                                      f"if {items}.len() > 1 {{ {r.choice(c['nums'])} = {items}[1]; }}"])
            case "value":
                label = self.fresh("'l")
                less = self.scope(c, index=index + [i], loop=True)
                inner = self.scope(less, slices=rest, refs=refs + [x])
                stop = f"if {self.cond(inner)} {{ break {label} Some({self.expr(inner)}); }}"
                loop = self.nest(f"for {x} in {one}.iter_mut()", self.body(inner, depth + 1, 1) + [stop])
                loop = self.nest(f"for {i} in 0..3usize", self.body(less, depth, 1) + loop)
                return self.nest("", [f"let {y}: Option<u64> = {label}: {{", *[f"    {line}" for line in loop], "    None", "};",
                                      f"if let Some(v) = {y} {{ {r.choice(c['nums'])} = v; }}"])
            case "option":
                less = self.scope(c, slices=rest + [x])
                lines = [f"let mut {y} = if {self.cond(c)} {{ Some(&mut {one}[..]) }} else {{ None }};"]
                for _ in range(r.randint(1, 2)):
                    lines += self.nest(f"if let Some({x}) = {y}.as_deref_mut()", self.body(less, depth + 1))
                return self.nest("", lines)
            case "pair":
                inner = self.scope(c, slices=both, index=index + [i], loop=True)
                return self.nest("", [f"let mut {x} = Pair {{ p: &mut {one}[..], q: &mut {other}[..], n: 0 }};"] + self.nest(
                    f"for {i} in 0..3usize", [f"{x}.step({self.expr(inner)});"] + self.body(inner, depth + 1, 1)
                    + [f"{x}.q[{i}] = {self.expr(inner)};"]) + [f"{r.choice(c['nums'])} = {x}.n;"])
            case "vec":
                less, v = self.scope(c, slices=both), self.fresh("v")
                lines = [f"let mut {v}: Vec<&mut u64> = Vec::new();"] + self.nest(
                    f"for {x} in {one}.iter_mut()", [f"if {self.cond(self.scope(less, refs=refs + [x]))} {{ {v}.push({x}); }}"])
                if r.random() < 0.6:
                    lines += [f"{v}.push(&mut {other}[{self.index(c)}]);"]
                lines += self.nest(f"if let Some({x}) = {v}.pop()", self.body(less, depth, refs=refs + [x]))
                if r.random() < 0.5:
                    lines += self.nest(f"for {x} in {v}.into_iter()", self.body(less, depth, 1, refs=refs + [x], loop=True))
                return self.nest("", lines)
            case "closure":
                num, call = r.choice(c["nums"]), self.fresh("f")
                nums = [n for n in c["nums"] if n != num]
                inner = self.scope(c, slices=rest, nums=nums or ["7u64"], index=index + [i], loop=True)
                body = self.body(inner, depth + 1, 1) if nums else []
                return self.nest("", [f"let mut {call} = |j: usize, v: u64| {{ {one}[j] = v; {num} = u64::wrapping_add({num}, {one}[0]); }};"]
                                 + self.nest(f"for {i} in 0..3usize", body + [f"{call}({i}, {self.expr(inner)});"])
                                 + ([f"each(3, |j| {call}(j, 5));"] if r.random() < 0.4 else []))
            case "row":
                return self.nest("", [f"let {x} = &mut {table}[{self.row(c)}];"] + self.body(c, depth, tables=tables, slices=c["slices"] + [x]))
            case "row_call":
                less = [t for t in c["tables"] if t != "t"]
                return self.nest("", [f"let {x} = row(t, {self.row(c)});"] + self.body(c, depth, tables=less, slices=c["slices"] + [x]))
            case "rows":
                return self.nest(f"for {x} in {table}.iter_mut()", self.body(c, depth, tables=tables, slices=c["slices"] + [x], loop=True))
            case "rows_enumerate":
                return self.nest(f"for ({i}, {x}) in {table}.iter_mut().enumerate()",
                                 self.body(c, depth, tables=tables, slices=c["slices"] + [x], index=index + [i], rows=rows + [i], loop=True))
            case "rows_zip":
                return self.nest(f"for ({x}, {y}) in {table}.iter_mut().zip([{self.expr(c)}, {self.expr(c)}, {self.expr(c)}].iter())",
                                 self.body(c, depth, tables=tables, slices=c["slices"] + [x], loop=True) + [f"{x}[1] ^= *{y};"])
            case "rows_get":
                return self.nest(f"if let Some({x}) = {table}.get_mut({self.row(c)} + {r.randint(0, 1)})",
                                 self.body(c, depth, tables=tables, slices=c["slices"] + [x]))
            case "rows_nested":
                after = [f"{x}[0] = {self.expr(self.scope(c, tables=tables))};"] if r.random() < 0.5 else []
                return self.nest(f"for {x} in {table}.iter_mut()", self.nest(
                    f"for {y} in {x}.iter_mut()", self.body(c, depth + 1, tables=tables, refs=refs + [y], loop=True)) + after)
            case "rows_for":
                inner = self.scope(c, index=index + [i], rows=rows + [i], loop=True)
                return self.nest(f"for {i} in 0..3usize", self.body(inner, depth) + [f"{table}[{i}][{self.index(c)}] = {self.expr(inner)};"])
            case "rows_split":
                less = self.scope(c, tables=tables)
                return self.nest("", [f"let ({x}, {y}) = {table}.split_at_mut(1);", f"{x}[0][{self.index(c)}] = {self.expr(less)};",
                                      f"{y}[1][{self.index(c)}] = {y}[0][1];"])
            case "trait":
                if r.random() < 0.5:
                    return [f"let {x} = {self.expr(c)};", f"fill(t, {x});"]
                return [f"let {x} = {self.expr(c)};", f"t.set({self.row(c)}, {self.index(c)}, {x});"]
            case "method":
                return [r.choice([f"s.copy_row({self.row(c)}, {self.index(c)});",
                                  f"let {x} = {self.expr(c)}; s.inner.add({self.index(c)}, {x});"])]
            case "method_row":
                less = self.scope(c, s=False, tables=[t for t in c["tables"] if t != "s.rows"], nums=[n for n in c["nums"] if n[0] != "s"],
                                  slices=[a for a in c["slices"] if a != "s.inner.xs"])
                return self.nest("", [f"let {x} = s.at({self.row(c)});"] + self.body(less, depth, slices=less["slices"] + [x]))

    def function(self, name):
        c = dict(slices=["a", "b", "s.inner.xs"], tables=["t", "s.rows"], refs=[], nums=["n", "m", "s.inner.sum"], index=[], rows=[],
                 loop=False, step=False, s=True)
        lines = []
        while not 5 <= len(lines) <= 20:
            lines = [line for _ in range(self.rng.randint(1, 3)) for line in self.statement(c, 0)]
        lines = ["let mut n = n0;", "let mut m = 0u64;", *lines, "(n, m)"]
        return f"pub fn {name}{SIGNATURE} {{\n" + "".join(f"    {line}\n" for line in lines) + "}\n"


def rust_main(names):
    calls = []
    for name in names:
        for t, (rows, xs, total), a, b, n in INPUTS:
            vecs = ", ".join(f"vec!{row}" for row in rows)
            calls.append(f"""{{
    let (mut t, mut a, mut b) = ({t}, {a}, {b});
    let mut s = Tables {{ rows: vec![{vecs}], inner: Inner {{ xs: vec!{xs}, sum: {total} }} }};
    let (n, m) = {{
        let mut rows: Vec<&mut [u64]> = t.iter_mut().map(|row| &mut row[..]).collect();
        {name}(&mut rows, &mut s, &mut a, &mut b, {n})
    }};
    println!("{name} {{n}} {{m}} {{t:?}} {{:?}} {{:?}} {{}} {{a:?}} {{b:?}}", s.rows, s.inner.xs, s.inner.sum);
}}
""")
    return '#[path = "random_borrows.rs"]\nmod random_borrows;\nuse random_borrows::*;\nfn main() {\n' + "".join(calls) + "}\n"


LEAN = """
open Aeneas Aeneas.Std
def run.slice {T : Type} (l : List T) (h : l.length ≤ Usize.max := by simp; scalar_tac) : Aeneas.Std.Slice T := Slice.from l h
def run.row (s : Aeneas.Std.Slice U64) : List Nat := s.val.map (·.val)
def run.vec (v : alloc.vec.Vec U64) : List Nat := v.val.map (·.val)
abbrev run.Table := Aeneas.Std.Slice (Aeneas.Std.Slice U64)
def run (what : String)
    (f : run.Table → random_borrows.Tables → Aeneas.Std.Slice U64 → Aeneas.Std.Slice U64 → U64 →
      Result ((U64 × U64) × run.Table × random_borrows.Tables × Aeneas.Std.Slice U64 × Aeneas.Std.Slice U64))
    (t : run.Table) (s : random_borrows.Tables) (a b : Aeneas.Std.Slice U64) (n : U64) : IO Unit :=
  match (f t s a b n).match with
  | .ok ((n, m), t, s, a, b) =>
    IO.println s!"{what} {n.val} {m.val} {t.val.map run.row} {s.rows.val.map run.vec} {run.vec s.inner.xs} {s.inner.sum.val} {run.row a} {run.row b}"
  | _ => IO.println s!"{what} failed"
"""


def lean_main(names):
    def numbers(xs):
        return "[" + ", ".join(f"{x}#u64" for x in xs) + "]"
    lines = []
    for name in names:
        for t, (rows, xs, total), a, b, n in INPUTS:
            table = ", ".join(f"run.slice {numbers(row)}" for row in t)
            vecs = ", ".join(f"⟨run.slice {numbers(row)}⟩" for row in rows)
            lines.append(f'#eval run "{name}" random_borrows.{name} (run.slice [{table}]) '
                         f"{{ rows := ⟨run.slice [{vecs}]⟩, inner := {{ xs := ⟨run.slice {numbers(xs)}⟩, sum := {total}#u64 }} }} "
                         f"(run.slice {numbers(a)}) (run.slice {numbers(b)}) {n}#u64\n")
    return LEAN + "".join(lines)


def results(text):
    found = {}
    for name, value in re.findall(r"^(f\d+) (.*)$", text, re.M):
        found.setdefault(name, []).append(value)
    return found


def compare(seed, count, iterators, labels, home, env, lean, lean_path):
    """Return the numbers of equal and rejected functions, and the names of those that differ"""
    home.mkdir(parents=True, exist_ok=True)

    def call(*command, **options):
        return subprocess.run(command, cwd=home, env=env, capture_output=True, text=True, timeout=600, **options)
    source = home / "random_borrows.rs"
    functions = {f"f{i}": Generator(random.Random(f"{seed}/{i}"), iterators).function(f"f{i}") for i in range(count)}
    # rustc rejects some of them
    while functions:
        source.write_text(HEAD + "".join(functions.values()))
        done = call("rustc", "--edition", "2024", "--crate-type", "lib", "--emit", "metadata", source.name)
        if done.returncode == 0:
            break
        lines, bad = source.read_text().split("\n"), set()
        for line in re.findall(r"^ *--> random_borrows\.rs:(\d+)", done.stderr, re.M):
            head = next((h for h in map(re.compile(r"pub fn (f\d+)\(").match, reversed(lines[:int(line)])) if h), None)
            if head:
                bad.add(head[1])
        if not bad & functions.keys():
            sys.exit(f"Unexpected error of rustc\n{done.stderr}")
        functions = {name: text for name, text in functions.items() if name not in bad}
    return evaluate(functions, labels, home, env, lean, lean_path)


def evaluate(functions, labels, home, env, lean, lean_path):
    home.mkdir(exist_ok=True)

    def call(*command, **options):
        return subprocess.run(command, cwd=home, env=env, capture_output=True, text=True, **options)

    def check(*command):
        done = call(*command)
        if done.returncode:
            sys.exit(f"{command[0]} failed in {home}\n{done.stderr}")
        return done.stdout
    source = home / "random_borrows.rs"
    source.write_text(HEAD + "".join(functions.values()))
    (home / "main.rs").write_text(rust_main(functions))
    check("rustc", "--edition", "2024", "-A", "warnings", "main.rs", "-o", "main")
    expected = results(check("./main"))
    check(os.environ.get("CHARON_EXE", "charon"), "rustc", "--preset=aeneas", "--sysroot", "default",
          *(["--no-code-duplication"] if labels else []), "--dest-file", "random_borrows.llbc", "--",
          "--crate-name", "random_borrows", "--crate-type", "lib", "--edition", "2024", source.name)
    output = home / "RandomBorrows.lean"
    output.unlink(missing_ok=True)
    try:
        done = call(os.environ.get("AENEAS_EXE", str(ROOT / "bin/aeneas")), "-backend", "lean", "-all-computable", "-no-progress-bar",
                    "-sequential", "-strict-joins", "-filter-trait-methods", "-dest", ".", "random_borrows.llbc", timeout=300)
        (home / "aeneas.log").write_text(done.stdout + done.stderr)
    except subprocess.TimeoutExpired:
        (home / "aeneas.log").write_text("Timeout")
    if not output.exists():
        # An internal error in one function can end the whole translation: leave it out
        if len(functions) == 1:
            return 0, 1, []
        names = list(functions)
        half = len(names) // 2
        parts = [evaluate({name: functions[name] for name in part}, labels, home / str(k), env, lean, lean_path)
                 for k, part in enumerate((names[:half], names[half:]))]
        return tuple(x + y for x, y in zip(*parts))
    # Evaluate in the same file, since an error in one definition leaves the others
    (home / "Run.lean").write_text(output.read_text() + lean_main(expected))
    done = subprocess.run([lean, "Run.lean"], cwd=home, env={**env, "LEAN_PATH": lean_path}, capture_output=True, text=True)
    (home / "lean.log").write_text(done.stdout + done.stderr)
    found = results(done.stdout)
    different = [name for name in expected if name in found and found[name] != expected[name]]
    return sum(found.get(name) == expected[name] for name in expected), len(expected) - len(found.keys() & expected.keys()), different


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--seeds", default="1-2", help="FIRST-LAST")
    parser.add_argument("--count", type=int, default=20, help="functions for each seed")
    parser.add_argument("--keep", type=Path, help="write the files to this directory and keep them")
    args = parser.parse_args()
    first, _, last = args.seeds.partition("-")
    library = ROOT / "backends/lean"
    query = dict(cwd=library, check=True, capture_output=True, text=True)
    env = {key: value for key, value in os.environ.items() if key != "LEAN_PATH"}
    lean_path = subprocess.run(["lake", "env", "printenv", "LEAN_PATH"], env=env, **query).stdout.strip()
    lean = subprocess.run(["lean", "--print-prefix"], **query).stdout.strip() + "/bin/lean"
    equal, rejected, failed = 0, 0, False
    with tempfile.TemporaryDirectory() as temporary:
        for seed in range(int(first), int(last or first) + 1):
            for iterators, labels in ((False, False), (False, True), (True, False), (True, True)):
                kind = " with iterators" * iterators + " with labels" * labels
                home = (args.keep or Path(temporary)).resolve() / f"{seed}{kind.replace(' with ', '-')}"
                same, none, different = compare(seed, args.count, iterators, labels, home, env, lean, lean_path)
                equal, rejected, failed = equal + same, rejected + none, failed or bool(different)
                print(f"seed {seed}{kind}: {same} equal, {none} rejected"
                      + (f", DIFFERENT: {' '.join(different)}" if different else ""), flush=True)
                if different and not args.keep:
                    print((home / "random_borrows.rs").read_text())
    print(f"{equal} equal, {rejected} rejected")
    if failed or equal < rejected:
        sys.exit("A translation gives another result than Rust" if failed else "Most functions are rejected")


main()
