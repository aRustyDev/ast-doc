# Implementation Plan: ast-doc-cli

**Version:** 0.1.0
**Status:** Draft
**Last Updated:** 2026-03-04

---

## Overview

The CLI crate is a thin wrapper around the library. It handles argument parsing, output formatting, and user interaction. All core logic resides in `ast-doc` library.

## Dependencies

The CLI depends on the library being implemented through at least Phase 5:

| Library Phase | Required For |
|---------------|--------------|
| Phase 1 (Foundation) | Config loading, logging |
| Phase 2 (Detection) | `scan` command |
| Phase 3 (Tracking) | `scan --update`, lockfile |
| Phase 4 (Checks) | Structural check results |
| Phase 5 (Output) | JSON output, prompts |
| Phase 6 (Git) | `review` diffs (optional) |

## Phase Overview

| Phase | Focus | Subcommands |
|-------|-------|-------------|
| 1 | CLI Framework | `--help`, `--version` |
| 2 | init Command | `init` |
| 3 | scan Command | `scan`, `scan --ci` |
| 4 | export Command | `export` |
| 5 | Hook Integration | Claude Code hook |

**Note:** The `review` command with TUI is part of `ast-doc-tui`, not the base CLI. The CLI includes `review --accept-all` and `review --reject-all` for non-interactive use.

## Phase Documents

- [Phase 1: CLI Framework](./phase/01-cli-framework.md)
- [Phase 2: init Command](./phase/02-init-command.md)
- [Phase 3: scan Command](./phase/03-scan-command.md)
- [Phase 4: export Command](./phase/04-export-command.md)
- [Phase 5: Hook Integration](./phase/05-hook-integration.md)

## Module Structure

```
crates/ast-doc-cli/src/
├── main.rs              # Entry point, tracing init
├── cli.rs               # Argument parsing (clap)
├── commands/
│   ├── mod.rs
│   ├── init.rs          # init subcommand
│   ├── scan.rs          # scan subcommand
│   ├── review.rs        # review --accept-all/--reject-all
│   ├── export.rs        # export subcommand
│   └── schema.rs        # schema subcommand
├── output/
│   ├── mod.rs
│   ├── text.rs          # Human-readable output
│   └── machine.rs       # JSON/YAML output
└── hooks/
    └── templates.rs     # Hook script templates
```

## CLI Arguments (clap)

```rust
// crates/ast-doc-cli/src/cli.rs
use clap::{Parser, Subcommand};

#[derive(Parser)]
#[command(name = "ast-doc")]
#[command(about = "Track documentation obligations with AST-level analysis")]
#[command(version)]
pub struct Cli {
    #[command(subcommand)]
    pub command: Commands,

    /// Config file path
    #[arg(long, global = true)]
    pub config: Option<PathBuf>,

    /// Lockfile path (overrides config)
    #[arg(long, global = true)]
    pub lockfile: Option<PathBuf>,

    /// Increase verbosity (-v, -vv)
    #[arg(short, long, action = clap::ArgAction::Count, global = true)]
    pub verbose: u8,

    /// Suppress non-error output
    #[arg(short, long, global = true)]
    pub quiet: bool,

    /// Disable colored output
    #[arg(long, global = true)]
    pub no_color: bool,
}

#[derive(Subcommand)]
pub enum Commands {
    Init(InitArgs),
    Scan(ScanArgs),
    Review(ReviewArgs),
    Export(ExportArgs),
    Schema(SchemaArgs),
    Completions(CompletionsArgs),
}
```

## Exit Codes

| Code | Meaning | Usage |
|------|---------|-------|
| 0 | Success | All commands |
| 1 | Issues detected | `scan` with stale/missing |
| 2 | Error | Config invalid, lockfile corrupt |

## Definition of Done

- [ ] All subcommands implemented
- [ ] Shell completions generated
- [ ] Help text is clear and complete
- [ ] Exit codes match spec
- [ ] Hook template included
