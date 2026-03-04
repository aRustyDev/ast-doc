---
number: 8
title: Rust as Implementation Language
status: accepted
date: 2026-03-04
---

# Rust as Implementation Language

## Context and Problem Statement

ast-doc needs to be fast (scan 50K LOC in <5 seconds), distribute as a single binary with no runtime dependencies, and integrate with tree-sitter natively. What implementation language best meets these requirements?

## Decision Drivers

* Performance for large codebases (AST parsing + hashing is CPU-bound)
* Single binary distribution for easy installation and CI integration
* Native tree-sitter and ast-grep integration
* Mature ecosystem for TUI and git operations
* Type safety for lockfile schema and config validation

## Considered Options

* Rust
* Python
* Go

## Decision Outcome

Chosen option: "Rust", because it provides first-class APIs for tree-sitter and ast-grep-core, single binary distribution, and the performance characteristics needed for large codebase scanning.

### Consequences

* Good, because tree-sitter and ast-grep-core have first-class Rust APIs
* Good, because single binary distribution simplifies installation
* Good, because performance meets targets for large codebases
* Good, because ratatui (TUI) and gix (git) are mature Rust libraries
* Good, because type system enforces lockfile schema at compile time
* Neutral, because higher development cost than Python
* Bad, because contributors must know Rust

### Confirmation

The tool compiles to a single binary and meets the <5 second scan target for 50K LOC codebases.

## More Information

Mitigated by clear module boundaries and the fact that the tool is not extremely complex.
