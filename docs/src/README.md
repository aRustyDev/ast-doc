# ast-doc

**ast-doc** is a tool for tracking code changes that lack documentation updates using AST-Grep rules and a lockfile.

## Overview

When code changes but its documentation (primarily code comments) doesn't, technical debt accumulates silently. ast-doc helps teams identify and track these documentation gaps by:

- Using AST-Grep rules to detect code patterns that require documentation
- Maintaining a lockfile to track the documentation state
- Alerting when code changes occur without corresponding documentation updates

## Features

- **Library crate** (`ast-doc`): Core functionality for integration into other tools
- **CLI** (`ast-doc-cli`): Command-line interface for CI/CD pipelines and hooks
- **TUI** (`ast-doc-tui`): Interactive terminal interface for exploration
- **Cargo subcommand** (`cargo-ast-doc`): Seamless integration with Cargo workflows

## Quick Start

```bash
# Install via cargo
cargo install ast-doc-cli

# Or use as cargo subcommand
cargo install cargo-ast-doc
cargo ast-doc check
```

## License

MIT
