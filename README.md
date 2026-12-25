<p><div style="text-align: center">
<img src="static/Aeneas.jpg"
     alt="Iapyx removing arrowhead from Aeneas" title="Iapyx removing arrowhead from Aeneas"
     style=""/>
<figcaption>
Unknown author, <i>Iapyx removing arrowhead from Aeneas</i> [Fresco].
Wall in Pompei, digital image from Michael Lahanis.
<a href="https://commons.wikimedia.org/w/index.php?curid=1357010">Source</a>
</figcaption>
</div></p>

# Aeneas

Aeneas (pronunced [Eh-nee-as]) is a verification toolchain for Rust programs.  It relies on a translation from Rust's MIR
internal language to a pure lambda calculus.  It is intended to be used in combination with
[Charon](https://github.com/AeneasVerif/charon), which compiles Rust programs to an intermediate
representation called LLBC. It currently has backends for [F\*](https://www.fstar-lang.org),
[Coq](https://coq.inria.fr/), [HOL4](https://hol-theorem-prover.org/) and [LEAN](https://leanprover.github.io/).

If you want to contribute or ask questions, we strongly encourage you to join the
[Zulip](https://aeneas-verif.zulipchat.com/). In particular, we welcome external
contributions but ask contributors to engage with us before making deep modifications of
the code or implementing non trivial features, as these require in-depth design
discussions and careful reviews. If you want to contribute a new feature you should either
discuss it on the Zulip or open the corresponding issue on github.

## Lean fixes in this fork

Use the `lean-fixes` branch. It casts wrapping shift counts to `U32` when
needed and includes two upstream changes with regenerated tests for Lean 4.36.

* [#1142](https://github.com/AeneasVerif/aeneas/pull/1142) gives repeated parent trait bounds distinct field names.
* [#1326](https://github.com/AeneasVerif/aeneas/pull/1326) keeps local bindings from hiding Lean namespaces.

The Lean backend also models `Option::as_ref`, `Option<&T>::copied`,
option equality and `?`, `Result::ok`, `usize::try_from(u64)`, and calling
a shared `&F` through `FnOnce`. Integer `trailing_zeros` uses the Rust
operand width, and `NonZero::new` and `get` use an inner value with a
proof that it is nonzero.

The [slice adapters](backends/lean/Aeneas/Std/SliceAdapters.lean) cover
`split_first`, `as_chunks` (including a zero-width panic), `Vec::as_ref`,
`bool::then_some`, and the option default. For `option.as_mut()?`, the
Lean translation carries changes to the borrowed payload back to the
option. As with the existing debug model, hexadecimal formatting assumes
success and ignores the text of diagnostics.

The Lean model of `AsRef<[T]>` for `[T]` returns the same slice. For
`&T`, the model forwards `as_ref` to the implementation for `T` and
preserves its full `Result`. The [Rust examples](tests/src/as_ref.rs) and
[Lean proofs](tests/lean/AsRef/Properties.lean) cover slices, nested
references and borrowed vectors.

The [iterator and option models](backends/lean/Aeneas/Std/IteratorAdapters.lean)
cover slice iterator `find`, `any`, `find_map`, `map` and `filter_map`. Searches
stop at the first match and return the remaining iterator. The option
models include `and_then`, `filter`, `or_else`, `flatten`, `transpose` and
`unwrap_or_default`. They call the fallback in `or_else` only on `None`.
Iterator adapters preserve callback state across skipped items.
Collecting into `Option<Vec<T>>` stops at the first `None`.
Other optional collectors are unsupported and can fail Lean type checking.

Calls to `for_each` with a closure literal become loops, so the closure can
write through mutable borrows, including those held by another closure it
calls. Aeneas keeps the call if the iterator, or one it adapts, overrides
`fold` or `for_each`. The [examples](tests/src/iterator_for_each.rs) cover
early returns, nested calls and adapters.

The models of [maps](backends/lean/Aeneas/Std/HashMap.lean) and
[sets](backends/lean/Aeneas/Std/HashSet.lean) cover `len`, `is_empty` and
`get` for `HashMap`, and `len` and `contains` for `HashSet`. They ignore the
hasher and expose the contents as a list in an unspecified order. The text
returned by `format!` is unspecified. As the values to format are not
recorded, all messages are equal in the model: do not rely on this.
See the [examples](tests/src/hash_map_read.rs) and their
[proofs](tests/lean/HashMapRead/Properties.lean).

Closures can keep, receive and return borrows. Charon gives each lifetime of a
closure signature its own parameter, so Aeneas [recovers](src/ClosureRegions.ml)
from the body which ones must outlive the others. Functions can take closures
whose higher-ranked lifetimes are related to free ones, such as the tasks of a
scope, unless the types contain nested mutable borrows. The
[examples](tests/src/closure_borrows.rs) cover options, iterators, arenas and
scopes.

Calls to `Option::map`, `Option::and_then` and `bool::then` with a closure literal become
matches if the closure captures, receives or returns a mutable borrow, because
their models would lose what is written to it. If another generic function takes
a closure which returns a mutable borrow of its argument, the Lean translation
usually does not type check.

When a crate also implements `Iterator`, pass `-filter-trait-methods` to
Aeneas. This keeps generated implementations compatible with the smaller Lean
`Iterator` structure. The default methods above are modeled as separate functions.

Library functions whose Lean model cannot fail, such as `u64::from`, can be
passed as values, as in `x.map(u64::from)`. Pass
`--include=core::convert::num::_::_::call_once` to Charon so that the `call_once`
of a conversion has a body. See the [examples](tests/src/total_items.rs).

A closure over two mutable references, such as the argument of `Vec::dedup_by`,
returns their new values with its output, and the Lean model of `dedup_by` uses
them. As with `retain`, the final state of the closure is not returned. See the
[examples](tests/src/closure_pairs.rs).

The Lean model of `Vec::truncate` keeps the requested prefix, including
the whole vector when the requested length exceeds its current length.
It ignores allocation capacity and destructor effects.

For `sort_unstable` on slices of unsigned integers with Rust's built-in
order, the Lean backend uses an [executable model](backends/lean/Aeneas/Std/SliceSort.lean).
Lean proves that its result is a sorted permutation and that every sorted
permutation gives the same values, including duplicates. We trust Rust's
standard library to meet that contract. For any other element type the model is
also a sorted permutation, if `lt` always returns and is a strict weak order.
Distinct elements which the order calls equal come in an unknown order.

After building Aeneas and the pinned Charon as described below, run these
checks from the repository root with [elan](https://github.com/leanprover/elan)
installed.

```sh
make test-iterator_callbacks.rs test-std_adapters.rs test-wrapping_shifts.rs test-namespace-shadow.rs test-issue-1051-duplicate-parent-clause-names.rs
(
  cd backends/lean
  lake exe cache get && lake build Aeneas
  for name in IteratorCallbacks StdAdapters WrappingShifts NamespaceShadow Issue1051DuplicateParentClauseNames; do
    lake env lean -DwarningAsError=true "../../tests/lean/$name.lean" || exit 1
  done
)
```

### Integer SIMD in Lean

Aeneas recognizes a [subset of `fearless_simd` 1.3.0](backends/lean/Aeneas/Std/FearlessSimd.lean)
directly in the LLBC generated by `charon --preset=aeneas`. No Rust adapters or
extra Aeneas options are needed. A local nonrecursive helper with one type
parameter `S: Simd` is specialized at direct SSE2 and AVX2 call sites.
For example, `S::u8s::LEN` becomes 16 or 32 according to the implementation.
General trait dispatch, nested generic helpers and runtime feature detection
are outside this model.

The [scanner and hash examples](tests/fearless_simd/) cover the supported operations.

- Load an exact-length slice into `u8x16`, `u8x32` or `u32x8`. A length mismatch panics.
- Compare bytes with a scalar for equality and pack the mask with lane zero in bit zero.
- On `u8x16`, compare with a scalar using `simd_lt` and `simd_gt`, intersect masks,
  OR bytes with a scalar, select by mask, and widen to pairs of `u16x8`.
- Widen each `u16x8` to two `u32x4` vectors, combine halves into `u32x8`, and
  multiply, add and sum modulo 2³².

The Lean definitions specify the library's behavior. We trust the library to
implement it and the caller to satisfy the CPU feature requirements of
`assume_supported`. The translation adds no code to the Rust binary. Charon
paths do not identify a crate version, so check the model again before upgrading.

Run `tests/fearless_simd/check.sh` on x86-64 after building Aeneas and its Lean
backend. Put Charon and its matching Rust toolchain on PATH. The test downloads
a checksum-pinned crate or uses the archive named by `FEARLESS_SIMD_ARCHIVE`.
It checks the generated Lean against scalar specifications and exercises both
scanner entry points.

### Normal control flow in Lean

For protocols that call the OS or other opaque services, Aeneas can
extract the normal-return graph before structured control-flow recovery.
This keeps shared successors and loop back edges. For example, after
running `lake build Aeneas.Control.Boolean Aeneas.Control.Branches` in `backends/lean`, run

```sh
charon rustc --preset=aeneas --sysroot default --ullbc --dest-file flow.ullbc -- \
  --crate-type lib --edition 2024 tests/lean_control/flow.rs
bin/aeneas -backend lean -lean-control -control-function dispatch=choose flow.ullbc
```

This emits `Control_flow.lean` with `Control_flow.fn_dispatch`. Repeat
`-control-function [alias=]path` to select multiple functions by path
suffix. A star matches any text, which is useful for trait arguments.
Each selection must have exactly one match. Omitting the selectors
extracts all local functions with ULLBC bodies.

When a closure number changes with unrelated edits, match its path with
a wildcard and add a literal fragment of the source recorded by Charon.
For example, the two filters in `tests/lean_control/flow.rs` have identical
signatures. This command selects the second predicate by its comparison.

```sh
bin/aeneas -backend lean -lean-control \
  -control-function 'pred=filters::{impl * for *::{closure*}}::call_once' \
  -control-source 'pred=*x == 42' flow.ullbc
```

Each alias accepts one nonempty, case-sensitive fragment. A body without
source text cannot match a fragment. The combined selection must still
identify exactly one local body. The fragment only selects the body.
All operations and edges come from ULLBC.

For a selected function, add `-control-data dispatch` to also emit
`Control_flow.data_fn_dispatch`. Each row records that block’s assignments
and calls in order. The [operand types](backends/lean/Aeneas/Control/Data.lean)
distinguish copies, moves, reads, signed and unsigned widths, scalar casts,
overflow modes, constructors and direct or indirect calls. Other values
stay explicit as text. `Aeneas.Control.Data.at?` looks up a unique write
to a place in one block and returns `none` on an ambiguous lookup.
Use `table.row? pc` to inspect an entire row. This indexes one chunk
without concatenating all rows during kernel reduction.

For a short-circuit decision, `-control-boolean dispatch` emits the same
writes plus a graph named `bool_fn_dispatch` with typed Boolean operands
and indexed successors. Give [Boolean.project](backends/lean/Aeneas/Control/Boolean.lean)
a region, live inputs and any external predicate summaries. It follows
both branches and returns a decision tree only if every path yields a
known result within the depth bound. An unsupported write invalidates its
destination. The projection assumes normal execution and tracks named
places only. Account for effects through aliases in the chosen region.
See the tests below for positive and negative examples.

For decisions with integer or enum switches, give
[Branches.project](backends/lean/Aeneas/Control/Branches.lean) a control
program, its `-control-data` table and a region. Specify a predicate per
case and how to interpret writes to one result place. The projection
checks the number of labels, follows every edge and rejects unknown
outputs. An exhaustive enum match requires an explicit result for
out-of-domain discriminants when modeling them with integers.

Use `-control-layout head=Packed` to emit `Control_flow.layout_head`
for a local struct. It records the target, size, alignment and named
field offsets in declaration order as chosen by this compiler. A
missing, ambiguous, symbolic or multi-target layout fails extraction.
Passing only layout selectors emits no function bodies.

The [Lean library](backends/lean/Aeneas/Control.lean) defines paths over
the emitted graph. A view labels operations and edges and may specify
entry, exit, iteration and branch restrictions. `traces_exact` proves
that a successful search returns exactly the finite normal-return traces
under that view. A search that misses a reachable state fails its closure
check. See [the examples](tests/lean_control/Proofs.lean) and run
`tests/lean_control/check.sh` to exercise the extraction and proofs.

This abstraction includes every switch outcome unless the view restricts
it. It observes assignments, calls, checks and drops as labels. It does
not evaluate operands, prove the feasibility of a trace, or analyze
unwinding. It rejects inline assembly on regular paths. Use the regular
functional translation for value, borrowing and failure semantics.

For **functional** extraction of branch-heavy, acyclic code, try Charon's
`--no-code-duplication` instead of `--ullbc`, and run the normal Aeneas
backend without `-lean-control`. Charon can encode shared tails as nested
loops with only forward breaks. Aeneas resolves those breaks, joining
paths with the same target before translating the function. As with the
standard interpreter, this follows normal execution and propagates failure
without running unwind handlers. If a function has backedges, unsupported
control flow or excessive expansion, the ordinary loop checks still apply.
[ForwardProofs.lean](tests/lean_control/ForwardProofs.lean) checks the
result on arbitrary inputs and callbacks.

When a named Rust constant is a record of target layout values, Charon's
`--consts values` can evaluate it with rustc. The functional backend
preserves the constructors, field order and types of evaluated records,
tuples and enums with scalar fields. It checks these against the
instantiated type declaration. This verifies the consumer of the values
for the extraction target. The initializer itself is outside that proof.
See [the layout example](tests/lean_control/evaluated.rs) and
[its proof](tests/lean_control/EvaluatedProofs.lean).

For a closure that Rust cannot name as a Charon entry point, run Charon
on its enclosing function. Then pass a quoted path suffix to the Lean
functional backend, for example
`-focus-function 'parent::{impl * for *::{closure}<*>}::call'`.
Aeneas resolves each pattern to exactly one structured LLBC function,
keeps its transitive dependencies and whole recursive groups and drops
unrelated declarations before symbolic execution. Repeat the option to
keep several roots. This proves properties of the selected functions
only. The caller and the values captured at the call site need their
own checks. See [the regression test](tests/lean_control/focus.rs).

## Comparison with Rust

A wrong translation is worse than a rejected one, and Lean can't notice it. Two tests therefore run
the Rust code, evaluate its translation and compare all values that both return or write through
mutable borrows. They need the pinned Charon and the built Lean library.

- [`written_values.rs`](tests/lean_control/written_values.rs) has examples of iterators, tables,
  closures and loops that write through mutable borrows. `tests/lean_control/check.sh` runs it. Add a
  case for each new form that Aeneas accepts.
- [`random_borrows.py`](tests/random_borrows.py) generates such functions. Without options it runs two
  fixed seeds in a few minutes. Before another project moves to a new version, run it for longer
  with new seeds, for example `tests/random_borrows.py --seeds 100-160`. It also reports how many
  functions are rejected, which is no failure. It covers slices, tables of slices, structures that
  own or borrow them, closures, callbacks, options, nested iterators, traits and loops, but neither `dyn` nor parallel iterators.

## Project Structure

- `src`: the OCaml sources. Note that we rely on [Dune](https://github.com/ocaml/dune)
  to build the project.
- `backends`: standard libraries for the existing backends (definitions for
   arithmetic operations, for standard collections like vectors, theorems, tactics, etc.)
- `tests`: files generated by applying Aeneas on some of the test files of Charon,
  completed with hand-written files (proof scripts, mostly).

## Installation & Build

You need to install OCaml, together with some packages.

We suggest you to follow those [instructions](https://ocaml.org/docs/install.html),
and install OPAM on the way (same instructions).

We are developing Aeneas by using **OCaml 5**. For instance, if you want to use OCaml 5.3.0:
```
opam switch create 5.3.0
```

You can then install the dependencies with the following command:
```
opam install src --deps-only --with-test
```

Moreover, Aeneas uses the [Charon](https://github.com/AeneasVerif/charon) project and library.
For Aeneas to work, `./charon` must contain a clone of the [Charon](https://github.com/AeneasVerif/charon)
repository, at the commit specified in `./charon-pin`.  The easiest way to set this up is to call
`make setup-charon`
(this uses either [rustup](https://rustup.rs/) or [nix](https://nixos.org/download/) to build Charon, depending on which one is installed).
In case of version mismatch, you will be instructed to update Charon.

If you're also developing on Charon, you can instead set up `./charon` to be a symlink to your local version:
`ln -s PATH_TO_CHARON_REPO charon`. In this case, the scripts will not check that your Charon
installation is on a compatible commit. When you pull a new version of Aeneas, you will occasionally
need to update your Charon repository so that Aeneas builds and runs correctly.

Run `make` in the top directory to build Aeneas. The `check-charon` step
stages just the OCaml bindings in `.charon-ml/` and applies
[`scripts/charon-ml.patch`](scripts/charon-ml.patch) there. The patch removes
an unused `UnionFind` alias and dependency from the pinned bindings. It requires
the `patch` utility and leaves your Charon checkout unchanged. Run
`make check-charon` before building directly with Dune after editing Charon.
Nix applies the same patch to its copy of the bindings.

You can also use `make test` and `make verify` to run the tests, and check
the generated files. As `make test` will run tests which use the Charon tests,
you will need to regenerate the `.llbc` files. To do this, run `make setup-charon` before `make
test`. Alternatively, call `REGEN_LLBC=1 make test-...` to regenerate only the needed files.

## Documentation

If you run `make`, you will generate a documentation accessible from [`doc.html`](./doc.html).

Additionally, a tutorial for using the Aeneas Lean backend is available [here](./tests/lean/Tutorial/); the original Rust file can be found [here](./tests/src/tutorial/src/lib.rs).
It requires a working installation of Lean.

## Usage

You should first generate the serialized `.llbc` file by calling Charon from *inside*
(similarly to cargo) the crate you want to translate. **Important:** you should call
Charon with the following option:
```bash
charon cargo --preset=aeneas
```

The Aeneas binary is in `bin`; you can run: `./bin/aeneas -backend {fstar|coq|lean|hol4} [OPTIONS] LLBC_FILE`,
where `LLBC_FILE` is an .llbc file generated by Charon.

Aeneas provides a lot of flags and options to tweak its behaviour: you can use `--help`
to display a detailed documentation.

> [!IMPORTANT]
> There are additional steps for the Lean backend. Files generated by the Lean backend
> import the `Aeneas` package from Aeneas. To use those files in Lean:
>  1. Create a new Lean package using `lake new`.
>  2. Overwrite the `lean-toolchain` with the one inside `./backends/lean`.
>  3. Add `aeneas` as a dependency in the `lakefile.lean`:
>     ```lean
>     require aeneas from "PATH_TO_AENEAS_REPO/backends/lean"
>     ```
>     or in the `lakefile.toml`:
>     ```toml
>     [[require]]
>     name = "aeneas"
>     path = "PATH_TO_AENEAS_REPO/backends/lean"
>     ```
>     If you don't have Aeneas cloned locally, you can specify the dependency using
>     the GitHub repository. If you opt for this method, consider adding a specific
>     commit hash to ensure that future updates do not break your project.
>     ```toml
>     [[require]]
>     name = "aeneas"
>     git = { url = "https://github.com/AeneasVerif/aeneas", subDir = "backends/lean" }
>     rev = "COMMIT_HASH_HERE"
>     ```

## Targeted Subset And Current Limitations

Aeneas currently functionalizes a subset of safe Rust, and we are in the process
of extending the functional model with reasoning based on separation logic to
support unsafe code and concurrent code.

We currently have the following limitations on the *safe* subset, that we plan to address
one by one:
- **loops**: we translate jumps which leave several loops at once (`return` inside
  *nested* loops, `break`/`continue` to *outer* loops) by leaving the inner loop with
  a value describing the jump. This can fail if the jump consumes a value which is
  still used by the other paths and which depends on the state of the inner loop.
- **mutable references and generic types**: Instantiating a generic type (including `Self` through a
  trait implementation) with a mutable reference is not supported yet (e.g., calling `id(&mut x)`
  where `fn id<T>(x: T) -> T { x }`). We're working on addressing it and can prioritize it depending
  on our users' needs.

The following limitations will be lifted by the ongoing work on separation logic:
- **unsafe code**
- **concurrency**

Feel free to contact the team or join the Zulip if you need some specific features or if
you're interested in contributing.

## Backend Support

We currently support F\*, Coq, HOL4 and Lean. We would be interested in having an Isabelle
backend. Our most mature backends are Lean and HOL4, for which we have in particular
support for partial functions and extrinsic proofs of termination (see
`./backends/lean/Base/Diverge/Elab.lean` and `./backends/hol4/divDefLib.sig` for instance)
and tactics specialized for monadic programs (see
`./backends/lean/Base/Progress/Progress.lean` and `./backends/hol4/primitivesLib.sml`).

## Adding Models of Rust Definitions to the Lean Backend

When translating a crate which requires external definitions (i.e., definitions
coming from external dependencies such as the Rust standard library), we advise using the
`-split-files` option. With `-split-files`, Aeneas will generate template files listing
the missing definitions for which the user will have to provide hand-written models.
For instance, it can lead to the following structure in Lean:
```
... // Files containing type definitions, etc.
FunsExternal_Template.lean // automatically generated template file
FunsExternal.lean // hand-written file maintained by the user (not overwritten during the translation)
Funs.lean // automatically generated file which imports FunsExternal.lean
```

Rather than adding models to the `TypesExternal.lean`, `FunsExternal.lean`, etc. files it
is possible to port the models to the Aeneas standard library, so that all client projects
can benefit from them. When doing so, it is important to make Aeneas aware of those new
models. This is done by annotating the Lean models with the appropriate attribute
(`rust_type`, `rust_const`, `rust_fun`, `rust_trait` or `rust_trait_impl`) then running the
command `make extract-lean-std`. This command will build the Lean library for Aeneas,
collect those definitions, and regenerate the `src/extract/ExtractBuiltinLean.ml` file,
which provides information about those models.

Note that Aeneas automatically introduces the `rust_type`, etc. attributes when
listing the missing external definitions in the `TypesExternal.lean`, etc. files:
the user just needs to copy/paste those definitions and fill in the holes. Also note that
those attributes have quite a few options to tweak the behavior of the extraction: we
invite the users to read their docstrings for more information.

A model added to the Aeneas standard library comes with tests and specification theorems: see
[documentation/std-models.md](documentation/std-models.md).

## Quick start for Nix users

Assuming Nix is installed, with a support for Flakes (`*`):

```console
$ # Run Charon with the exact same version required by Aeneas
$ nix run github:aeneasverif/aeneas#charon -L
$ nix run github:aeneasverif/aeneas -L -- -backend your_preferred_backend your_llbc.file
```

To regenerate the extraction, just run step 2 and step 3 again.

`(*)` : Flakes are not necessary, here is an example of how to do similar steps without it:

```console
$ nix-shell '<aeneas>' -A packages.x86_64-linux.charon --run "charon" -I aeneas=https://github.com/AeneasVerif/aeneas/archive/main.tar.gz
$ nix-shell '<aeneas>' -A packages.x86_64-linux.default --run "aeneas --backend your_preferred_backend your_llbc.file" -I aeneas=https://github.com/AeneasVerif/aeneas/archive/main.tar.gz
```

## Formalization

The translation has been formalized and published at ICFP2022: [Aeneas: Rust
verification by functional
translation](https://dl.acm.org/doi/abs/10.1145/3547647)
([long version](https://arxiv.org/abs/2206.07185)). We also have a proof that
the symbolic execution performed by Aeneas during its translation correctly
implements a borrow checker, and published it at ICFP 2024: [Sound Borrow-Checking for Rust via Symbolic Semantics](https://dl.acm.org/doi/10.1145/3674640) ([long version](https://arxiv.org/abs/2404.02680)).
