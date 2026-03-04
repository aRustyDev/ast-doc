---
number: 9
title: Use ast-grep-core over Raw tree-sitter
status: accepted
date: 2026-03-04
---

# Use ast-grep-core over Raw tree-sitter

## Context and Problem Statement

Both ast-grep-core and raw tree-sitter bindings provide access to tree-sitter CSTs. ast-grep-core adds a pattern matching DSL on top. Which should be the primary AST query interface?

## Decision Drivers

* Need to find comments that precede classes
* Need to check if functions have docstring children
* Rules should be user-extensible without recompilation
* Minimize boilerplate for language grammar loading

## Considered Options

* ast-grep-core
* Raw tree-sitter bindings

## Decision Outcome

Chosen option: "ast-grep-core", because its rule system (`kind`, `follows`, `has`, `inside`, `regex`) maps directly to the matching patterns we need, and rules can be defined in YAML config files.

### Consequences

* Good, because rule system maps directly to our matching needs
* Good, because rules are user-extensible via YAML config
* Good, because ast-grep handles tree-sitter grammar loading
* Good, because SgNode API provides convenient node traversal methods
* Neutral, because dependency on ast-grep-core API stability
* Bad, because API is still evolving (pin to specific version)

### Confirmation

Abstract ast-grep-core behind internal traits to insulate from API changes.

## More Information

Research needed: Evaluate whether ast-grep-core's `follows` matcher reliably associates comments with code nodes across Python and Rust grammars. If edge cases are too frequent, consider a hybrid approach.
