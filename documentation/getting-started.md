# From Rust to First Proof: Getting Started

A complete walkthrough from Rust source code to a verified Lean proof using Aeneas.

## Prerequisites

1. **Lean 4** — matching the toolchain in `backends/lean/lean-toolchain`
2. **Charon** — Rust compiler frontend that produces LLBC ([github.com/AeneasVerif/charon](https://github.com/AeneasVerif/charon))
3. **Aeneas** — translates LLBC to Lean (`./bin/aeneas`)

## Step 1: Translate Rust to LLBC

The example uses a Rust library crate named `my_crate` with this function in
`src/lib.rs`.

```rust
pub fn add_overflow(a: u32, b: u32) -> u32 { a + b }
```

Run Charon from the directory containing `Cargo.toml`.

```bash
charon cargo --preset=aeneas --dest-file=my_crate.llbc
```

This compiles the Rust code and produces `my_crate.llbc`, a serialized intermediate representation.

**Common charon flags:**
- `--exclude=<path>` — skip specific functions/traits (e.g., `core::fmt::Debug::fmt`)
- `--opaque=<path>` — make items opaque (don't expand their body)
- `--translate-all-methods` — include all trait method implementations

## Step 2: Generate Lean Code

```bash
aeneas -backend lean my_crate.llbc -dest proofs -subdir /MyCrate/Code -split-files -namespace MyCrate
```

This creates Lean files under `proofs/MyCrate/Code/`:

| Generated file                   | Contains                                         |
|----------------------------------|--------------------------------------------------|
| `Types.lean`                     | Rust types → Lean inductive types                |
| `Funs.lean`                      | Rust functions → Lean monadic functions          |
| `FunsExternal_Template.lean`     | Stubs for external functions (you complete this) |
| `TypesExternal_Template.lean`    | Stubs for external types (you complete this)     |

**Key aeneas flags:**
- `-split-files` — one file per declaration group (recommended for large crates)
- `-dest <dir>` — output directory
- `-subdir <dir>` — subdirectory within dest
- `-namespace <name>` — Lean namespace prefix

## Step 3: Set Up the Lean Project

Create a Lean project in the `proofs/` directory:

```
proofs/
├── lakefile.lean
├── lean-toolchain
├── MyCrate.lean                      ← module root (import all)
└── MyCrate/
    ├── Code/                         ← generated code (step 2 output)
    │   ├── Types.lean
    │   ├── Funs.lean
    │   ├── FunsExternal.lean         ← rename from _Template, fill in
    │   └── TypesExternal.lean        ← rename from _Template, fill in
    ├── Spec/                         ← your pure specifications
    │   └── Basic.lean
    └── Properties/                   ← your proofs
        └── Basic.lean
```

**`lean-toolchain`** — copy from Aeneas:
```bash
cp /path/to/aeneas/backends/lean/lean-toolchain proofs/lean-toolchain
```

**`lakefile.lean`:**
```lean
import Lake
open Lake DSL

require aeneas from "/path/to/aeneas/backends/lean"

package «my-crate» {}

@[default_target]
lean_lib «MyCrate»
```

The addition example needs no external models. If Aeneas generates any
`_Template.lean` files for your crate, copy them to the same directory
without the `_Template` suffix and fill in the external definitions.

## Step 4: Write Your First Spec

Create `proofs/MyCrate/Properties/Basic.lean`:

```lean
import Aeneas
import MyCrate.Code.Funs

open Aeneas Aeneas.Std Result MyCrate

-- Suppose the generated code contains:
--   def add_overflow (a : U32) (b : U32) : Result U32 := a + b

@[step]
theorem add_overflow_spec (a b : U32) (h : a.val + b.val ≤ U32.max) :
  add_overflow a b ⦃ c => c.val = a.val + b.val ⦄ := by
  unfold add_overflow
  step
  assumption
```

Key elements:
- **`import Aeneas`** — brings in all Aeneas tactics and primitives
- **`step`** applies the addition specification using the bound `h`.
  **`assumption`** closes the goal with the resulting equality.
- **`@[step]`** — registers the theorem for the `step` tactic
- **`⦃ c => ... ⦄`** — weakest-precondition notation: "the function succeeds and the result `c` satisfies..."

## Step 5: Check the proof and its assumptions

Inspect the goals in a Lean editor or add `trace_state` inside the proof
and run Lean. To see which axioms the theorem depends on, add this command
after its declaration.

```lean
#print axioms add_overflow_spec
```

From the `proofs/` directory, build the imports and check the file.

```bash
lake build MyCrate.Code.Funs
lake env lean MyCrate/Properties/Basic.lean
```

Review the reported assumptions and check what the theorem covers. Here
`h` rules out overflow, so the theorem only covers sums that fit in a `u32`.

## Step 6: Build the Full Project

Add `import MyCrate.Properties.Basic` to `proofs/MyCrate.lean` and run the
build from the `proofs/` directory.

```bash
lake build
```

## Checklist

- [ ] `charon cargo --preset=aeneas` produces `.llbc` without errors
- [ ] `aeneas -backend lean` generates `Types.lean` + `Funs.lean`
- [ ] Any generated `_Template` files have been copied and filled in
- [ ] `lean-toolchain` matches Aeneas backend
- [ ] `lakefile.lean` has `require aeneas from ...`
- [ ] `lake build` succeeds (generated code compiles)
- [ ] First `@[step]` theorem type-checks
- [ ] The theorem statement and its axiom dependencies have been reviewed
