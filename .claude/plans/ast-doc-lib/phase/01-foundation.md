# Phase 1: Foundation

**Features:** F01 (AST Parsing), F16 (Configuration), F17 (Logging)
**Dependencies:** None
**Estimated Effort:** 1 sprint

---

## Overview

This phase establishes the foundational infrastructure that all other features depend on: AST parsing via ast-grep, configuration loading via figment, and structured logging via tracing.

## F01: Tree-Sitter AST Parsing Core

### Objective

Parse source files into tree-sitter CSTs for Python and Rust. Provide an abstraction layer for node traversal, text extraction, and comment association.

### Implementation

```rust
// crates/ast-doc/src/parser/mod.rs
pub mod language;
pub mod node;
pub mod marker;

// crates/ast-doc/src/parser/language.rs
use ast_grep_core::{Language as AstGrepLang, Pattern};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Language {
    Python,
    Rust,
}

pub trait LanguageParser: Send + Sync {
    fn language_id(&self) -> AstGrepLang;
    fn file_extensions(&self) -> &[&str];
    fn comment_kinds(&self) -> &[&str];
    fn is_public_by_convention(&self, name: &str) -> bool;
}
```

### Acceptance Criteria

- [ ] Parse Python files into tree-sitter CST
- [ ] Parse Rust files into tree-sitter CST
- [ ] Extract node source text (with byte ranges)
- [ ] Identify comment nodes and sibling relationships
- [ ] Handle parse errors gracefully (skip with warning)
- [ ] `Language` trait is generic enough for future languages

### Test Cases

| Test | Input | Expected |
|------|-------|----------|
| Parse simple Python class | `class Foo: pass` | CST with class_definition node |
| Parse Rust struct | `pub struct Bar {}` | CST with struct_item node |
| Handle syntax error | `def broken(` | Warning logged, None returned |
| Extract node text | class node | Exact source text bytes |

---

## F16: Configuration Loading (Figment)

### Objective

Load and merge configuration from multiple sources with clear priority ordering. Produce a validated `AstDocConfig` struct.

### Implementation

```rust
// crates/ast-doc/src/config/mod.rs
use figment::{Figment, providers::{Env, Yaml, Toml, Serialized}};
use serde::{Deserialize, Serialize};
use schemars::JsonSchema;

#[derive(Debug, Clone, Deserialize, Serialize, JsonSchema)]
pub struct AstDocConfig {
    pub version: u32,
    pub settings: SettingsConfig,
    pub defaults: HashMap<Language, LanguageDefaults>,
    pub kinds: HashMap<String, KindConfig>,
    pub scopes: HashMap<String, ScopeConfig>,
    pub prompts: HashMap<String, PromptConfig>,
}

pub fn load_config(cli_path: Option<&Path>) -> Result<AstDocConfig, ConfigError> {
    let figment = Figment::new()
        .merge(Serialized::defaults(AstDocConfig::default()))
        .merge(find_project_config()?)
        .merge(Env::prefixed("AST_DOC_").split("__"));

    figment.extract().map_err(ConfigError::from)
}
```

### Config Discovery Order

1. CLI `--config` flag (explicit path)
2. `ast-doc.yaml` in current directory
3. `ast-doc.toml` in current directory
4. `pyproject.toml` `[tools.ast-doc]` section
5. `Cargo.toml` `[package.metadata.ast-doc]` section
6. `~/.config/ast-doc/config.yaml` (user defaults)
7. Built-in defaults

### Acceptance Criteria

- [ ] Load from standalone YAML/TOML/JSON
- [ ] Load from pyproject.toml subsection
- [ ] Load from Cargo.toml subsection
- [ ] Environment variable overrides work
- [ ] Validation errors include source location
- [ ] JSON Schema generation via schemars

### Test Cases

| Test | Config Source | Expected |
|------|--------------|----------|
| Load minimal YAML | `version: 1` | Valid config with defaults |
| Load from pyproject.toml | `[tools.ast-doc]` | Extracted and parsed |
| Env override | `AST_DOC_SETTINGS__LOCKFILE_PATH` | Overrides file value |
| Invalid version | `version: 99` | ConfigError with details |

---

## F17: Structured Logging and Observability

### Objective

Initialize tracing subscriber with structured output. Support JSON format for CI and human-readable format for terminals.

### Implementation

```rust
// crates/ast-doc/src/observability/mod.rs
use tracing_subscriber::{fmt, EnvFilter, layer::SubscriberExt};

pub struct LoggingConfig {
    pub level: tracing::Level,
    pub json_output: bool,
    pub otel_endpoint: Option<String>,
}

pub fn init_logging(config: &LoggingConfig) -> Result<(), SetupError> {
    let filter = EnvFilter::try_from_default_env()
        .unwrap_or_else(|_| EnvFilter::new(config.level.to_string()));

    let subscriber = tracing_subscriber::registry()
        .with(filter)
        .with(if config.json_output {
            fmt::layer().json().boxed()
        } else {
            fmt::layer().pretty().boxed()
        });

    tracing::subscriber::set_global_default(subscriber)?;
    Ok(())
}
```

### Acceptance Criteria

- [ ] Tracing subscriber initialized at library entry
- [ ] JSON output when configured
- [ ] Human-readable output with colors for TTY
- [ ] Log level configurable via env/config
- [ ] Key functions instrumented with spans

### Log Levels

| Level | Usage |
|-------|-------|
| ERROR | Unrecoverable failures |
| WARN | Recoverable issues (malformed markers) |
| INFO | High-level operations (scan started) |
| DEBUG | Per-node processing |
| TRACE | AST matching internals |

---

## Deliverables

1. `crates/ast-doc/src/parser/` module with Language trait and implementations
2. `crates/ast-doc/src/config/` module with figment integration
3. `crates/ast-doc/src/observability/` module with tracing setup
4. Unit tests for all modules
5. Integration test: load config + parse file + log output

## Definition of Done

- [ ] All acceptance criteria met
- [ ] Unit test coverage >80%
- [ ] Rustdoc on all public items
- [ ] No clippy warnings
