# ast-doc Project Guidelines

## Project Overview

ast-doc is a tool for tracking code changes that lack documentation updates using AST-Grep rules and a lockfile. It helps teams identify when code changes but documentation (primarily code comments) doesn't.

## Repository Structure

```
ast-doc/
├── crates/
│   ├── ast-doc/          # Core library
│   ├── ast-doc-cli/      # CLI binary
│   ├── ast-doc-tui/      # TUI interface
│   └── cargo-ast-doc/    # Cargo subcommand
├── docs/                 # MDBook documentation
│   └── src/adrs/         # Architecture Decision Records
├── .beads/               # Issue tracking (bd)
└── .claude/plans/        # Planning documents
```

## Development Commands

Use `just` for all common tasks:

```bash
just test       # Run all tests
just build      # Build all crates
just run        # Run the CLI
just install    # Install binaries locally
just publish    # Publish to crates.io
just ci         # Run full CI pipeline
```

## Issue Tracking

This project uses **beads** (`bd`) for issue tracking. See [ADR-0006](docs/src/adrs/0006-use-beads-for-issue-tracking.md).

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --status in_progress  # Claim work
bd close <id>         # Complete work
bd sync               # Sync with git
```

### Issue Hierarchy

Theme > Initiative > Epic > Feature > Story > Task > Sub-Task

### Label Patterns

- `type:bug`, `type:feature`, `type:chore`
- `priority:critical`, `priority:high`, `priority:medium`, `priority:low`
- `scope:cli`, `scope:tui`, `scope:lib`, `scope:cargo`
- `effort:xs`, `effort:s`, `effort:m`, `effort:l`, `effort:xl`

## Planning Workflow

Plans live in `.claude/plans/<title>/`. See [ADR-0007](docs/src/adrs/0007-planning-workflow.md).

Structure:
- `README.md` - Goals and outcomes
- `PLAN.md` - Implementation plan (becomes index)
- `PRD.md` - Product requirements
- `SPEC.md` - Technical specification
- `phase/` - Phase documents (~300 lines each)
- `references/` - Cross-referenced materials
- `requirements/` - Scoped requirements
- `analysis/` - Research and reports

## Development Patterns

See [ADR-0004](docs/src/adrs/0004-development-patterns.md).

| Level | Pattern |
|-------|---------|
| Task | TDD (Test-Driven Development) |
| Planning | FDD (Feature-Driven Development) |
| Epic/Section | BDD (Behavior-Driven Development) |
| Story | ATDD (Acceptance Test-Driven Development) |

## Testing

See [ADR-0003](docs/src/adrs/0003-testing-strategies.md).

| Type | Location | Purpose |
|------|----------|---------|
| Unit | `src/*.rs` (inline) | Function isolation |
| Component | `tests/component/` | Module interactions |
| Integration | `tests/integration/` | External systems |
| E2E | `tests/e2e/` | Full workflows |
| Visual | `tests/visual/` | TUI snapshots |

## Code Style

- Follow Rust idioms and conventions
- Use `cargo fmt` and `cargo clippy` before committing
- Prefer trait-based dependency injection for testability
- Keep functions focused and small

## Documentation

- Public APIs require doc comments
- Complex logic should have inline comments
- ADRs for architectural decisions
- MDBook for user documentation

## Web Crawling

Prefer **Crawl4AI** over FireCrawl for web content. See [ADR-0005](docs/src/adrs/0005-prefer-crawl4ai-over-firecrawl.md).

## Pre-commit

This project uses pre-commit hooks. Run `pre-commit install` after cloning.

## Architecture Decisions

All ADRs are in `docs/src/adrs/`. Create new ones with:

```bash
adrs new --format madr "Decision Title" -C docs/src/adrs
```

## Session Completion Checklist

When ending a work session:

1. Create issues for remaining work (`bd create`)
2. Run quality gates (`just ci`)
3. Update issue status (`bd close <id>`)
4. Sync and push:
   ```bash
   git pull --rebase
   bd sync
   git push
   ```
5. Verify with `git status`
