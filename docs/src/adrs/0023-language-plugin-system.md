---
number: 23
title: Language Plugin System
status: proposed
date: 2026-03-04
---

# Language Plugin System

## Context and Problem Statement

How should new languages be added to ast-doc beyond the initial Python and Rust support?

## Current Requirements for New Language

Adding a language requires:
1. A tree-sitter grammar
2. ast-grep rules for default scan
3. Structural check rules for each KIND
4. Comment syntax definition
5. `LanguageParser` trait implementation (Rust code)

## Options Under Consideration

### Option 1: Config-only

All language definitions in config YAML. No Rust code changes needed.

* Good, because no recompilation for new languages
* Bad, because config schema must be very expressive

### Option 2: Plugin crate

Each language is a separate Rust crate implementing `LanguageParser` trait. Loaded at compile time (features) or runtime (dynamic libraries).

* Good, because full flexibility
* Bad, because distribution complexity

### Option 3: WASM plugins

Language definitions as WASM modules.

* Good, because maximum flexibility and safety
* Bad, because high implementation cost

## Research Plan

1. Attempt to add TypeScript support using config-only
2. Identify which parts require code changes vs. config changes
3. If config-only is >80% sufficient, defer plugins

## Decision Criteria

If TypeScript can be fully supported via config-only with existing `LanguageParser` trait defaults, config-only is the path for v0.1. Plugin architecture deferred until 3+ community-requested languages can't be expressed in config.

## Consequences

Future consideration. v0.1 ships with Python and Rust only.
