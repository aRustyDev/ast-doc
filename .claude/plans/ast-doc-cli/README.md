# Plan: ast-doc-cli

## Overview

The `ast-doc-cli` crate provides the command-line interface for ast-doc. It consumes the `ast-doc` library crate and exposes the `init`, `scan`, `review`, and `export` commands.

## Goals

1. **User-friendly CLI** with intuitive subcommands
2. **CI/CD integration** via `--ci` mode and JSON output
3. **Claude Code hook** compatibility for AI agent workflows
4. **Shell completions** for bash, zsh, fish, PowerShell

## Desired Outcomes

- A single binary (`ast-doc`) installable via `cargo install`
- Clear help text and error messages
- Exit codes suitable for CI pipelines (0=success, 1=issues, 2=error)
- JSON output for machine consumption
- Hook script templates for Claude Code integration

## Relationship to Library

```
┌─────────────────────────────────────────────────────────┐
│                     ast-doc-cli                         │
│  ┌─────────┐  ┌──────────┐  ┌────────┐  ┌────────────┐ │
│  │  init   │  │   scan   │  │ review │  │   export   │ │
│  └────┬────┘  └────┬─────┘  └───┬────┘  └─────┬──────┘ │
│       │            │            │             │         │
│       └────────────┴────────────┴─────────────┘         │
│                         │                               │
└─────────────────────────┼───────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────┐
│                      ast-doc (lib)                       │
│  config │ scanner │ lockfile │ checks │ git │ output   │
└─────────────────────────────────────────────────────────┘
```

## Key Documents

| Document | Purpose |
|----------|---------|
| [PLAN.md](./PLAN.md) | Implementation plan |
| [phase/](./phase/) | Phase-by-phase details |
| [references/](./references/) | CLI behavior spec |

## Success Criteria

- All subcommands from CLI-Behaviour.md implemented
- Shell completions work on major shells
- `--ci --format json` produces valid JSON
- Hook script runs successfully in Claude Code
