# Plan: ast-doc-lib

## Overview

The `ast-doc` library crate provides the core functionality for documentation obligation tracking using AST-level analysis. It is the foundation consumed by all other crates (CLI, TUI, cargo subcommand).

## Goals

1. **Language-agnostic AST parsing** via ast-grep/tree-sitter
2. **Documentation obligation detection** through default rules and inline markers
3. **Content-based staleness tracking** using dual hashing (content + AST)
4. **Structured lockfile management** for team collaboration
5. **Configurable KIND system** for structural and advisory checks
6. **Agent-friendly output** with templated prompts

## Desired Outcomes

- A library that can scan Python and Rust codebases for documentation obligations
- Lockfile generation and diffing to detect stale documentation
- Structural checks for DOCSTRING, DOCTEST, TYPECHECK
- Configurable via YAML/TOML with figment layering
- JSON output suitable for CI pipelines and AI agents

## Stakeholders

- **Primary**: ast-doc-cli, ast-doc-tui, cargo-ast-doc consumers
- **Secondary**: Documentation platforms (mdbook backends, Sphinx plugins)
- **Tertiary**: AI coding agents (Claude Code, Cursor)

## Key Documents

| Document | Purpose |
|----------|---------|
| [PLAN.md](./PLAN.md) | Implementation plan index |
| [PRD.md](./PRD.md) | Product requirements |
| [SPEC.md](./SPEC.md) | Technical specification |
| [phase/](./phase/) | Phase-by-phase implementation details |

## Success Criteria

- Scan 50K LOC codebase in <5 seconds
- <5% false positive rate on staleness detection
- Lockfile round-trip is deterministic (identical output for identical input)
- All structural checks pass test corpus validation
