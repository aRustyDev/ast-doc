# Module Structure: ast-doc (Rust)

**Version:** 0.1.0-draft
**Date:** 2026-03-03

---

## Crate Layout

```
ast-doc/
├── Cargo.toml
├── Cargo.lock
├── README.md
├── LICENSE
├── ast-doc.schema.json             # Generated JSON Schema for config
├── lockfile.schema.json            # Generated JSON Schema for lockfile
│
├── src/
│   ├── main.rs                     # Entry point: CLI parsing, tracing init, dispatch
│   │
│   ├── cli/
│   │   ├── mod.rs                  # CLI module root, subcommand dispatch
│   │   ├── init.rs                 # `ast-doc init` implementation
│   │   ├── scan.rs                 # `ast-doc scan` implementation
│   │   ├── review.rs              # `ast-doc review` implementation
│   │   ├── export.rs              # `ast-doc export` implementation
│   │   └── completions.rs         # Shell completion generation
│   │
│   ├── config/
│   │   ├── mod.rs                  # Config module root, AstDocConfig struct
│   │   ├── figment_providers.rs    # Figment provider setup (yaml, toml, pyproject, cargo, env)
│   │   ├── defaults.rs             # Built-in default config values
│   │   ├── schema.rs               # Schemars JSON Schema generation
│   │   ├── kinds.rs                # KIND enum and custom KIND definitions
│   │   ├── scopes.rs               # Scope definitions and resolution
│   │   └── prompts.rs              # Prompt template definitions and rendering
│   │
│   ├── parser/
│   │   ├── mod.rs                  # Parser module root, Language trait
│   │   ├── language.rs             # Language enum, LanguageConfig
│   │   ├── python.rs               # Python-specific tree-sitter/ast-grep rules
│   │   ├── rust_lang.rs            # Rust-specific rules (rust.rs conflicts with keyword)
│   │   ├── node.rs                 # TrackedNode struct, NodePath
│   │   └── marker.rs              # @doc(...) marker parsing, regex, association
│   │
│   ├── scanner/
│   │   ├── mod.rs                  # Scanner module root, orchestrates discovery
│   │   ├── discovery.rs            # Default scan rule execution
│   │   ├── merge.rs                # Merge default-discovered + explicit-marked nodes
│   │   └── filter.rs               # Scope/kind/path filtering
│   │
│   ├── hasher/
│   │   ├── mod.rs                  # Hashing module root
│   │   ├── content.rs              # content_hash: SHA-256 of raw source span
│   │   └── ast.rs                  # ast_hash: SHA-256 of normalized AST structure
│   │
│   ├── checks/
│   │   ├── mod.rs                  # Structural checks module root, CheckResult
│   │   ├── registry.rs             # Check registry: maps KIND + Language → check function
│   │   ├── docstring.rs            # DOCSTRING check implementations
│   │   ├── doctest.rs              # DOCTEST check implementations
│   │   └── typecheck.rs            # TYPECHECK check implementations
│   │
│   ├── lockfile/
│   │   ├── mod.rs                  # Lockfile module root
│   │   ├── schema.rs               # Lockfile data structures (serde + schemars)
│   │   ├── reader.rs               # Lockfile deserialization + validation
│   │   ├── writer.rs               # Lockfile serialization (sorted keys, one-per-line)
│   │   └── diff.rs                 # Staleness detection: compare current state vs lockfile
│   │
│   ├── git/
│   │   ├── mod.rs                  # Git integration module root
│   │   ├── repo.rs                 # gix repo discovery, HEAD resolution
│   │   ├── history.rs              # Extract file content at commit (for review diffs)
│   │   ├── status.rs               # Detect staged/unstaged changes (fast-path)
│   │   └── ignore.rs               # .gitignore pattern matching
│   │
│   ├── diff/
│   │   ├── mod.rs                  # Diff module root
│   │   ├── difftastic.rs           # Difftastic subprocess invocation + output capture
│   │   └── unified.rs              # Fallback unified diff (using `similar` crate)
│   │
│   ├── tui/
│   │   ├── mod.rs                  # TUI module root (ratatui)
│   │   ├── app.rs                  # Application state, event loop
│   │   ├── review_view.rs          # Review screen layout (node info + diff + actions)
│   │   ├── scan_view.rs            # Scan results display (optional — scan mostly uses text output)
│   │   └── widgets.rs              # Reusable TUI widgets (diff panel, status badges)
│   │
│   ├── output/
│   │   ├── mod.rs                  # Output formatting module root
│   │   ├── text.rs                 # Human-readable terminal output (colors, symbols)
│   │   ├── json.rs                 # JSON structured output
│   │   ├── yaml.rs                 # YAML output (for export command)
│   │   └── agent.rs                # Agent-specific prompt generation and formatting
│   │
│   ├── observability/
│   │   ├── mod.rs                  # Tracing + OTel setup
│   │   └── setup.rs                # Subscriber initialization, layer composition
│   │
│   └── errors.rs                   # Error types (thiserror), Result type alias
│
├── rules/
│   ├── python/
│   │   ├── default_scan.yml        # Default scan rules for Python
│   │   ├── docstring_check.yml     # DOCSTRING structural check rule
│   │   ├── doctest_check.yml       # DOCTEST structural check rule
│   │   └── typecheck.yml           # TYPECHECK structural check rule
│   └── rust/
│       ├── default_scan.yml        # Default scan rules for Rust
│       ├── doc_comment_check.yml   # DOC_COMMENT (DOCSTRING) structural check rule
│       └── doctest_check.yml       # DOCTEST structural check rule
│
├── templates/
│   ├── init_yaml.toml              # Template for `ast-doc init --format yaml`
│   ├── init_toml.toml              # Template for `ast-doc init --format toml`
│   ├── init_pyproject.toml         # Template for pyproject.toml section
│   ├── init_cargo.toml             # Template for Cargo.toml section
│   └── gitattributes.txt           # Template for .gitattributes entries
│
├── tests/
│   ├── fixtures/
│   │   ├── python/
│   │   │   ├── simple_class.py          # Class with docstring
│   │   │   ├── no_docstring.py          # Class without docstring
│   │   │   ├── marked_class.py          # Class with @doc() marker
│   │   │   ├── ignore_marker.py         # Class with @doc(ignore)
│   │   │   ├── complex_markers.py       # Multiple markers, various syntax
│   │   │   └── nested.py               # Nested classes/functions
│   │   ├── rust/
│   │   │   ├── simple_struct.rs         # Struct with doc comment
│   │   │   ├── no_doc.rs               # Struct without doc comment
│   │   │   ├── marked_struct.rs         # Struct with @doc() marker
│   │   │   └── impl_block.rs           # Impl with pub methods
│   │   ├── configs/
│   │   │   ├── minimal.yaml             # Minimal valid config
│   │   │   ├── full.yaml                # Full config with all sections
│   │   │   ├── pyproject.toml           # Config in pyproject.toml
│   │   │   └── cargo.toml               # Config in Cargo.toml
│   │   └── lockfiles/
│   │       ├── valid.lock.json          # Valid lockfile
│   │       ├── stale_entries.lock.json  # Lockfile with known stale entries
│   │       └── corrupted.lock.json      # Intentionally malformed
│   │
│   ├── integration/
│   │   ├── test_init.rs                 # init command integration tests
│   │   ├── test_scan.rs                 # scan command integration tests
│   │   ├── test_review.rs              # review command integration tests
│   │   └── test_export.rs              # export command integration tests
│   │
│   └── unit/
│       ├── test_marker_parse.rs         # Marker syntax parsing
│       ├── test_hashing.rs              # Content and AST hashing
│       ├── test_staleness.rs            # Staleness detection logic
│       ├── test_checks.rs               # Structural check rules
│       ├── test_config.rs               # Config loading and merging
│       └── test_lockfile.rs             # Lockfile read/write round-trip
│
└── benches/
    ├── bench_scan.rs                    # Scan performance on large fixture corpus
    └── bench_hash.rs                    # Hashing throughput
```

## Module Responsibilities

### `main.rs`

Entry point. Responsibilities:
1. Initialize tracing subscriber (via `observability::setup`)
2. Parse CLI arguments
3. Discover and load config (via `config::figment_providers`)
4. Dispatch to the appropriate `cli::*` subcommand handler
5. Handle top-level errors, set exit code

Minimal logic — just wiring.

### `cli/`

Each subcommand is a function that receives the parsed config and CLI args, orchestrates the pipeline, and returns a `Result`. The CLI module owns the "what to do" logic; the domain modules (`scanner`, `lockfile`, `checks`) own the "how to do it" logic.

```rust
// cli/scan.rs (sketch)
pub fn run_scan(config: &AstDocConfig, args: &ScanArgs) -> Result<ExitCode> {
    let nodes = scanner::discover(config)?;
    let hashes = hasher::compute_all(&nodes)?;
    let lockfile = lockfile::reader::load(&config.settings.lockfile_path)?;
    let diff = lockfile::diff::compare(&hashes, &lockfile)?;
    let check_results = checks::run_all(config, &nodes)?;

    let report = ScanReport::new(diff, check_results);

    if args.update {
        lockfile::writer::write(&report, &config.settings.lockfile_path)?;
    }

    output::render(&report, args.format)?;

    Ok(report.exit_code())
}
```

### `config/`

Configuration is loaded once at startup and passed immutably to all other modules. Key types:

```rust
#[derive(Debug, Clone, Deserialize, Serialize, JsonSchema)]
pub struct AstDocConfig {
    pub defaults: HashMap<Language, LanguageDefaults>,
    pub scopes: HashMap<String, ScopeConfig>,
    pub kinds: HashMap<String, KindConfig>,
    pub markers: HashMap<String, MarkerConfig>,   // keyed by node path
    pub prompts: HashMap<String, PromptConfig>,    // keyed by KIND name
    pub aliases: HashMap<String, String>,
    pub settings: SettingsConfig,
}
```

`figment_providers.rs` builds the figment stack:

```rust
pub fn build_figment(cli_config_path: Option<&Path>) -> Figment {
    Figment::new()
        .merge(Serialized::defaults(AstDocConfig::default()))
        .merge(find_and_load_config(cli_config_path))  // yaml, pyproject, cargo
        .merge(Env::prefixed("AST_DOC_").split("__"))
        // CLI overrides applied separately via Serialized
}
```

### `parser/`

Owns tree-sitter/ast-grep interaction. The `Language` trait defines per-language behavior:

```rust
pub trait LanguageParser {
    fn language_id(&self) -> ast_grep_core::Language;
    fn file_extensions(&self) -> &[&str];
    fn is_public(&self, node: &Node) -> bool;
    fn marker_comment_kind(&self) -> &str;  // "comment" for Python, "line_comment" for Rust
    fn default_scan_rule(&self) -> Rule;
}
```

`marker.rs` handles the `@doc(...)` regex parsing and marker-to-node association logic.

### `scanner/`

Orchestrates discovery by combining default scan results and inline marker results. The merge logic handles the three discovery types (`default`, `explicit`, `explicit+default`).

### `hasher/`

Pure functions: take a node's source text (or AST subtree) and return a hash. No side effects, no file I/O.

### `checks/`

Registry pattern: each KIND registers a check function per language.

```rust
pub type CheckFn = fn(node: &TrackedNode, source: &str) -> CheckResult;

pub struct CheckRegistry {
    checks: HashMap<(KindName, Language), CheckFn>,
}
```

Built-in checks are registered at initialization. User-defined checks (v0.2) would be loaded from config-specified ast-grep rule files.

### `lockfile/`

Owns the lockfile schema, serialization format (sorted keys, one-per-line), and the diff operation. The `diff.rs` module compares current `TrackedNode` state against the lockfile and produces a `ScanDiff`:

```rust
pub struct ScanDiff {
    pub stale: Vec<StaleDiff>,
    pub new: Vec<TrackedNode>,
    pub removed: Vec<LockfileEntry>,
    pub unchanged: Vec<NodePath>,
}
```

### `git/`

Optional integration. All git functions return `Result<T>` where the error case is handled as a degraded-mode warning, not a fatal error.

```rust
pub struct GitContext {
    repo: Option<gix::Repository>,
}

impl GitContext {
    pub fn discover() -> Self {
        match gix::discover(".") {
            Ok(repo) => Self { repo: Some(repo.into()) },
            Err(_) => Self { repo: None },  // not a git repo, degrade gracefully
        }
    }
}
```

### `diff/`

Two implementations behind a trait:

```rust
pub trait DiffEngine {
    fn diff(&self, old: &str, new: &str, language: Language) -> Result<DiffOutput>;
}

pub struct DifftasticEngine { binary_path: PathBuf }
pub struct UnifiedDiffEngine;  // fallback, uses `similar` crate
```

`DifftasticEngine` shells out to `difft`. `UnifiedDiffEngine` is pure Rust.

### `tui/`

ratatui application for the `review` command. Owns the event loop, screen layout, and user input handling. Receives data from `cli/review.rs` — it does not call domain logic directly.

```rust
pub struct ReviewApp {
    nodes: Vec<ReviewItem>,  // stale nodes with their diffs pre-computed
    current: usize,
    actions_taken: Vec<ReviewAction>,
}
```

### `output/`

Formatting layer. All commands produce a typed report struct; the output module renders it to the requested format.

```rust
pub fn render(report: &ScanReport, format: OutputFormat) -> Result<()> {
    match format {
        OutputFormat::Text => text::render(report),
        OutputFormat::Json => json::render(report),
        OutputFormat::Yaml => yaml::render(report),
    }
}
```

### `errors.rs`

Centralized error types using `thiserror`:

```rust
#[derive(Debug, thiserror::Error)]
pub enum AstDocError {
    #[error("Config error: {0}")]
    Config(#[from] figment::Error),

    #[error("Lockfile error: {0}")]
    Lockfile(String),

    #[error("Parse error in {path}: {message}")]
    Parse { path: PathBuf, message: String },

    #[error("Git error: {0}")]
    Git(String),

    #[error("IO error: {0}")]
    Io(#[from] std::io::Error),
}
```

## Dependency Map

```
main.rs
  ├── cli/*         → config, scanner, lockfile, checks, output, tui, git
  ├── config/*      → figment, serde, schemars, dirs
  ├── parser/*      → ast-grep-core, tree-sitter
  ├── scanner/*     → parser, config
  ├── hasher/*      → sha2 (or ring)
  ├── checks/*      → parser, config
  ├── lockfile/*    → serde, schemars, hasher
  ├── git/*         → gix
  ├── diff/*        → similar (fallback), std::process (difftastic)
  ├── tui/*         → ratatui, crossterm
  ├── output/*      → serde_json, serde_yaml
  └── observability → tracing, tracing-subscriber, tracing-opentelemetry
```

## Cargo.toml Dependencies (draft)

```toml
[package]
name = "ast-doc"
version = "0.1.0"
edition = "2021"
description = "AST-based documentation obligation tracker"
license = "MIT OR Apache-2.0"

[dependencies]
# AST parsing
ast-grep-core = "0.x"     # pin to specific version after evaluation

# Configuration
figment = { version = "0.10", features = ["yaml", "toml", "env"] }
serde = { version = "1", features = ["derive"] }
serde_json = "1"
serde_yaml = "0.9"
toml = "0.8"
schemars = "0.8"

# CLI
# docopt = "1"             # evaluate against clap
clap = { version = "4", features = ["derive"] }  # fallback if docopt insufficient

# Git
gix = { version = "0.x", default-features = false, features = ["max-performance"] }

# TUI
ratatui = "0.x"
crossterm = "0.x"

# Diff
similar = "2"              # unified diff fallback

# Hashing
sha2 = "0.10"

# Observability
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter", "json"] }
tracing-opentelemetry = "0.x"
opentelemetry = "0.x"
opentelemetry-otlp = "0.x"

# Filesystem
dirs = "5"

# Error handling
thiserror = "1"
anyhow = "1"               # for CLI-level error propagation

# Misc
regex = "1"
walkdir = "2"
```
