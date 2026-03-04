# Phase 1: CLI Framework

**Focus:** Argument parsing, global flags, shell completions
**Dependencies:** ast-doc library Phase 1 (config, logging)
**Estimated Effort:** 0.5 sprint

---

## Overview

Set up the CLI entry point with clap-based argument parsing, global flags, and shell completion generation.

## Main Entry Point

```rust
// crates/ast-doc-cli/src/main.rs
use clap::Parser;
use ast_doc::observability;

mod cli;
mod commands;
mod output;

fn main() -> ExitCode {
    let args = cli::Cli::parse();

    // Initialize logging based on verbosity
    let log_level = match args.verbose {
        0 => tracing::Level::WARN,
        1 => tracing::Level::INFO,
        2 => tracing::Level::DEBUG,
        _ => tracing::Level::TRACE,
    };

    let log_config = observability::LoggingConfig {
        level: log_level,
        json_output: matches!(args.format, Some(Format::Json)),
        otel_endpoint: std::env::var("OTEL_EXPORTER_OTLP_ENDPOINT").ok(),
    };

    if let Err(e) = observability::init_logging(&log_config) {
        eprintln!("Failed to initialize logging: {}", e);
        return ExitCode::from(2);
    }

    // Dispatch to subcommand
    let result = match args.command {
        Commands::Init(a) => commands::init::run(&args, &a),
        Commands::Scan(a) => commands::scan::run(&args, &a),
        Commands::Review(a) => commands::review::run(&args, &a),
        Commands::Export(a) => commands::export::run(&args, &a),
        Commands::Schema(a) => commands::schema::run(&args, &a),
        Commands::Completions(a) => commands::completions::run(&a),
    };

    match result {
        Ok(code) => code,
        Err(e) => {
            tracing::error!("{}", e);
            eprintln!("Error: {}", e);
            ExitCode::from(2)
        }
    }
}
```

## Global Flags

```rust
// crates/ast-doc-cli/src/cli.rs

#[derive(Parser)]
#[command(name = "ast-doc")]
#[command(about = "Track documentation obligations with AST-level analysis")]
#[command(version, author)]
pub struct Cli {
    #[command(subcommand)]
    pub command: Commands,

    /// Path to config file (overrides auto-discovery)
    #[arg(long, short = 'c', global = true, value_name = "PATH")]
    pub config: Option<PathBuf>,

    /// Path to lockfile (overrides config setting)
    #[arg(long, global = true, value_name = "PATH")]
    pub lockfile: Option<PathBuf>,

    /// Output format
    #[arg(long, short = 'f', global = true, value_enum)]
    pub format: Option<Format>,

    /// Increase verbosity (can be repeated: -v, -vv, -vvv)
    #[arg(short, long, action = ArgAction::Count, global = true)]
    pub verbose: u8,

    /// Suppress non-error output
    #[arg(short, long, global = true, conflicts_with = "verbose")]
    pub quiet: bool,

    /// Disable colored output
    #[arg(long, global = true, env = "NO_COLOR")]
    pub no_color: bool,
}

#[derive(Clone, Copy, ValueEnum)]
pub enum Format {
    Text,
    Json,
    Yaml,
}
```

## Shell Completions

```rust
// crates/ast-doc-cli/src/commands/completions.rs
use clap::{Command, CommandFactory};
use clap_complete::{generate, Shell};

#[derive(clap::Args)]
pub struct CompletionsArgs {
    /// Shell to generate completions for
    #[arg(value_enum)]
    pub shell: Shell,
}

pub fn run(args: &CompletionsArgs) -> Result<ExitCode, Error> {
    let mut cmd = crate::cli::Cli::command();
    generate(args.shell, &mut cmd, "ast-doc", &mut std::io::stdout());
    Ok(ExitCode::SUCCESS)
}
```

### Installation Instructions

```bash
# Bash
ast-doc completions bash > /etc/bash_completion.d/ast-doc

# Zsh
ast-doc completions zsh > ~/.zfunc/_ast-doc

# Fish
ast-doc completions fish > ~/.config/fish/completions/ast-doc.fish

# PowerShell
ast-doc completions powershell >> $PROFILE
```

## Color Handling

```rust
// crates/ast-doc-cli/src/output/mod.rs
use owo_colors::OwoColorize;

pub fn should_colorize(args: &Cli) -> bool {
    if args.no_color {
        return false;
    }
    if std::env::var("NO_COLOR").is_ok() {
        return false;
    }
    atty::is(atty::Stream::Stdout)
}

pub fn success(msg: &str, colorize: bool) -> String {
    if colorize {
        format!("{} {}", "✓".green(), msg)
    } else {
        format!("✓ {}", msg)
    }
}

pub fn warning(msg: &str, colorize: bool) -> String {
    if colorize {
        format!("{} {}", "⚠".yellow(), msg)
    } else {
        format!("! {}", msg)
    }
}

pub fn error(msg: &str, colorize: bool) -> String {
    if colorize {
        format!("{} {}", "✗".red(), msg)
    } else {
        format!("✗ {}", msg)
    }
}
```

## Error Handling

```rust
// crates/ast-doc-cli/src/commands/mod.rs
use thiserror::Error;

#[derive(Error, Debug)]
pub enum CliError {
    #[error("Configuration error: {0}")]
    Config(#[from] ast_doc::ConfigError),

    #[error("Lockfile error: {0}")]
    Lockfile(#[from] ast_doc::LockfileError),

    #[error("Scan error: {0}")]
    Scan(#[from] ast_doc::ScanError),

    #[error("IO error: {0}")]
    Io(#[from] std::io::Error),

    #[error("{0}")]
    Custom(String),
}
```

---

## Acceptance Criteria

- [ ] `ast-doc --help` shows all subcommands
- [ ] `ast-doc --version` shows version
- [ ] `-v`, `-vv`, `-vvv` control log verbosity
- [ ] `--quiet` suppresses non-error output
- [ ] `--no-color` disables colors
- [ ] `NO_COLOR` env var respected
- [ ] Completions work for bash, zsh, fish

---

## Deliverables

1. `main.rs` - Entry point
2. `cli.rs` - Argument definitions
3. `commands/completions.rs` - Shell completion generation
4. `output/mod.rs` - Color and formatting utilities
5. Unit tests for argument parsing

## Definition of Done

- [ ] All global flags implemented
- [ ] Completions generate valid scripts
- [ ] Help text is clear and accurate
- [ ] No clippy warnings
