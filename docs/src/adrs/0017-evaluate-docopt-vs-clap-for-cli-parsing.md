---
number: 17
title: Evaluate docopt vs clap for CLI Parsing
status: proposed
date: 2026-03-04
---

# Evaluate docopt vs clap for CLI Parsing

## Context and Problem Statement

docopt generates parsers from usage strings (elegant, self-documenting). clap uses derive macros (more flexible, better maintained). Which should we use for CLI argument parsing?

## Decision Drivers

* docopt usage strings double as help text — single source of truth
* CLI interface is relatively simple (4 subcommands)
* Shell completions are important for UX
* Long-term maintenance matters

## Considered Options

* docopt
* clap

## Decision Outcome

To be decided: Evaluate both by implementing the CLI spec, then compare code size, error messages, shell completion support, and ease of adding subcommands.

### Research Plan

1. Implement CLI spec from CLI-Behaviour.md in both docopt and clap
2. Compare: code size, error message quality, shell completion support
3. Evaluate ease of adding new subcommands
4. Decide based on comparison

### Decision Criteria

If docopt handles the full CLI spec without workarounds, use it. If subcommand parsing, shell completions, or flag validation requires hacks, use clap.

## Pros and Cons of the Options

### docopt

* Good, because usage strings double as help text
* Good, because philosophy aligns with documentation-centric design
* Bad, because Rust crate is less actively maintained
* Bad, because limited shell completion support

### clap

* Good, because actively maintained with large community
* Good, because built-in shell completion generation
* Good, because excellent error messages
* Neutral, because more verbose than docopt
* Bad, because help text and spec are separate
