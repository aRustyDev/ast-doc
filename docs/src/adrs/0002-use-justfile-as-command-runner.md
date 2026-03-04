---
number: 2
title: Use justfile as Command Runner
status: accepted
date: 2026-03-04
---

# Use justfile as Command Runner

## Context and Problem Statement

Projects need a consistent way to run common commands like building, testing, and deploying. This becomes especially important in polyglot projects and when onboarding new developers.

## Decision Drivers

* Need a language-agnostic command runner
* Commands should be self-documenting
* Cross-platform compatibility is important
* Simple syntax preferred over complex build systems

## Considered Options

* Make (traditional Makefiles)
* just (justfile)
* npm scripts / cargo aliases
* Shell scripts in a `scripts/` directory

## Decision Outcome

Chosen option: "just (justfile)", because it provides a modern, language-agnostic command runner with simple syntax and excellent cross-platform support.

### Standard Recipes

The project justfile includes these standard recipes:

| Recipe | Description |
|--------|-------------|
| `just test` | Run all tests |
| `just build` | Build all crates |
| `just run` | Run the CLI |
| `just install` | Install binaries locally |
| `just publish` | Publish crates to crates.io |
| `just ci` | Run full CI pipeline locally |

### Consequences

* Good, because justfile syntax is simpler than Makefile
* Good, because just has excellent error messages
* Good, because recipes are self-documenting via `just --list`
* Good, because cross-platform without POSIX shell requirements
* Neutral, because requires installing `just` as a dependency
* Bad, because less ubiquitous than Make

### Confirmation

* The justfile exists at the repository root
* `just --list` shows all available recipes
* CI uses just commands for consistency

## More Information

* [just documentation](https://just.systems/man/en/)
* [justfile repository](https://github.com/casey/just)
