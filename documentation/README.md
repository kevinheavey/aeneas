# Aeneas Documentation

Aeneas translates Rust programs into pure functional programs, primarily in Lean, for formal verification.

- [Getting Started](getting-started.md) — Rust to LLBC to Lean to first proof
- [Aeneas Overview](aeneas-overview.md) — How Aeneas works, translation model, workflow
- [Proof Strategies](proof-strategies.md) — Step, loops, decomposition, specs
- [Tactics Reference](tactics-reference.md) — All tactics with docstrings and examples
- [Tips, Tricks & Pitfalls](tips-and-tricks.md) — Common pitfalls and how to avoid them
- [Crypto Verification](crypto-verification.md) — Verifying cryptographic code
- [Adding Standard Library Models](std-models.md) — Models of the Rust standard library, with their tests and specifications
- [Glossary](glossary.md) — Aeneas-specific terms

The [build instructions](../README.md#installation--build) and [Makefile](../Makefile)
cover compiler builds and tests. The [error handlers](../src/Errors.ml) and
[PPX extensions](../src/aeneas-ppx/AeneasPpx.ml) show how diagnostics record
source locations.
