# Features List: ast-doc

**Version:** 0.1.0-draft
**Date:** 2026-03-03
**Methodology:** Feature-Driven Development (FDD)

---

## Feature Dependency Graph

```
F01 ──▶ F02 ──▶ F04 ──▶ F07 ──▶ F10 ──▶ F14
 │        │       │       │        │
 │        ▼       │       ▼        ▼
 │       F03      │      F08     F15
 │        │       │       │
 │        ▼       ▼       ▼
 │       F05 ──▶ F09    F11 ──▶ F13
 │        │               │
 │        ▼               ▼
 │       F06             F12
 │
 └──▶ F16 (independent, parallel track)
 └──▶ F17 (independent, parallel track)
```

## Development Phases

### Phase 0: Foundation (F01, F16, F17)

These features have no dependencies and establish the base the rest builds on.

---

#### F01: Tree-Sitter AST Parsing Core

**Priority:** P0 — Everything depends on this
**Dependencies:** None
**Estimated Effort:** Medium

Parse source files into tree-sitter CSTs for supported languages (Python, Rust). Provide an abstraction layer that other features consume for node traversal, node text extraction, and comment association.

**Acceptance Criteria:**
- Parse Python and Rust source files into tree-sitter CSTs
- Extract node text (with and without surrounding whitespace/comments)
- Identify comment nodes and their sibling relationships to code nodes
- Handle parse errors gracefully (skip unparseable files with warning)
- Abstraction trait that is language-agnostic for consumer code

**Implementation Notes:**
- Use `ast-grep-core` for tree-sitter integration
- Define a `Language` enum and `LanguageConfig` struct per supported language
- The ast-grep `Pattern` and `Rule` types are the primary query interface

---

#### F16: Configuration Loading (Figment)

**Priority:** P0 — Nearly everything reads config
**Dependencies:** None (but consumed by F02, F03, F04, F05, F07, F10)
**Estimated Effort:** Medium

Load and merge configuration from multiple sources using figment. Produce a validated, typed config struct (`AstDocConfig`) that all other features consume.

**Acceptance Criteria:**
- Load from `ast-doc.yaml` (standalone)
- Load from `pyproject.toml` under `[tools.ast-doc]`
- Load from `Cargo.toml` under `[package.metadata.ast-doc]`
- Load from `~/.config/ast-doc/config.yaml` (user-level defaults)
- Environment variable overrides (`AST_DOC_*`)
- CLI flag overrides (highest priority)
- Produce typed `AstDocConfig` validated with serde + schemars
- Generate JSON Schema from config struct (`ast-doc schema`)
- Error messages point to the exact source and line of invalid config

**Implementation Notes:**
- figment providers: `Yaml`, `Toml` (with path extraction for pyproject/cargo), `Env`, `Serialized` (for CLI overrides)
- Use `schemars::JsonSchema` derive on config structs for schema generation
- Config struct must be `Clone + Send + Sync` for potential async use

---

#### F17: Structured Logging and Observability

**Priority:** P0 — All features emit logs
**Dependencies:** None
**Estimated Effort:** Small

Initialize tracing subscriber with structured output. Optional OpenTelemetry export.

**Acceptance Criteria:**
- `tracing` subscriber initialized at CLI entry point
- JSON structured output when `--format json` is active
- Human-readable output (with colors) for interactive terminal use
- Optional OTLP export when `OTEL_EXPORTER_OTLP_ENDPOINT` is set
- Span-per-command with attributes (file count, node count, duration)
- `--verbose` / `--quiet` flags control log level

**Implementation Notes:**
- `tracing-subscriber` with `fmt` layer (terminal) + optional `tracing-opentelemetry` layer
- Use `tracing::instrument` on key functions for automatic span creation

---

### Phase 1: Detection (F02, F03)

With AST parsing and config in place, build the two node discovery mechanisms.

---

#### F02: Default Scan Rules Engine

**Priority:** P0
**Dependencies:** F01 (AST parsing), F16 (config for rule definitions)
**Estimated Effort:** Medium

Scan source files and discover public API surfaces using per-language ast-grep rules defined in config. Produce a list of tracked nodes with their default KIND obligations.

**Acceptance Criteria:**
- Python: discover public classes, public functions (no leading `_`)
- Rust: discover `pub fn`, `pub struct`, `pub enum`, `pub trait`, `pub` methods in `impl` blocks
- Each discovered node produces a `TrackedNode` struct with: node path, file path, line range, node kind, source text, discovery type `default`
- Configurable: users can add/modify/disable default rules in config
- Performance: scan 50K LOC in <5 seconds

**Implementation Notes:**
- ast-grep `Rule` definitions loaded from config `defaults.<language>.match` section
- Visibility detection is language-specific: Python uses name convention; Rust uses ast-grep rule matching on `visibility_modifier`
- Return `Vec<TrackedNode>` for the tracking layer to consume

---

#### F03: Inline Marker Parser

**Priority:** P0
**Dependencies:** F01 (AST parsing), F16 (config for scope resolution)
**Estimated Effort:** Medium

Parse `@doc(...)` comment markers and associate them with their adjacent code nodes. Resolve scope references against config. Merge inline marker data with default-discovered nodes.

**Acceptance Criteria:**
- Parse full marker syntax: `@doc(kinds: [K1 K2] tags: [t1 scope:name])`
- Parse bare markers: `@doc()`, `@doc(ignore)`
- Parse partial markers: kinds-only, tags-only
- Associate marker with immediately following code node via tree-sitter sibling relationship
- Merge with default discovery: if a node has both a marker and matches default rules, discovery type is `explicit+default`, kinds are unioned
- Warn on malformed markers (log + skip, don't fail)
- Resolve `scope:` tags against config scopes section

**Implementation Notes:**
- Two-pass approach: (1) find all comment nodes matching `@doc(` regex, (2) for each, find the next sibling code node
- Marker parsing is regex-based (not a full parser — the syntax is simple enough)
- Scope resolution failure (scope name not in config) is a warning, not an error

---

### Phase 2: Tracking (F04, F05, F06)

With detection producing tracked nodes, build the hashing and lockfile infrastructure.

---

#### F04: Content Hashing

**Priority:** P0
**Dependencies:** F01 (extracts node source text)
**Estimated Effort:** Small

Compute content_hash and ast_hash for tracked nodes.

**Acceptance Criteria:**
- `content_hash`: SHA-256 of raw source text of the AST node span (inclusive of comments within the node body, exclusive of the `@doc()` marker itself)
- `ast_hash`: SHA-256 of the serialized node kind tree (kinds + structure only, no text content, no whitespace)
- Both hashes are deterministic for identical input
- Hashing is fast: <1ms per node for typical function/class sizes

**Implementation Notes:**
- Content hash: extract byte range from source file, SHA-256
- AST hash: walk the subtree, emit `(kind depth)` tuples, serialize, SHA-256
- The `@doc()` marker comment itself must be excluded from the content hash — otherwise editing the marker triggers staleness on the code

---

#### F05: Lockfile Read/Write

**Priority:** P0
**Dependencies:** F04 (hashes to store), F03 (marker data), F02 (discovered nodes)
**Estimated Effort:** Medium

Read and write the `ast-doc.lock.json` lockfile. Maintain the one-entry-per-line, sorted-keys format for git-friendly diffs.

**Acceptance Criteria:**
- Write lockfile with deterministic output (sorted keys, consistent formatting)
- One JSON entry per tracked node per line (JSONL-like within a JSON structure — see Lock-API.md for exact format)
- Read existing lockfile and deserialize into typed structs
- Detect lockfile corruption (invalid JSON, schema version mismatch)
- Atomic writes (write to temp file, rename) to prevent corruption on crash
- Lockfile schema version field for forward compatibility

**Implementation Notes:**
- serde serialization with custom serializer for one-per-line format
- `schemars` for lockfile JSON Schema generation
- File locking (advisory) to prevent concurrent writes from parallel CI

---

#### F06: Staleness Detection

**Priority:** P0
**Dependencies:** F05 (reads lockfile), F04 (computes current hashes)
**Estimated Effort:** Small

Compare current content hashes against lockfile hashes to determine which nodes are stale.

**Acceptance Criteria:**
- Node is `stale` if `content_hash` differs from `hash_at_verify` in lockfile
- Node is `new` if it exists in current scan but not in lockfile
- Node is `removed` if it exists in lockfile but not in current scan
- Structural checks (DOCSTRING present, etc.) are re-evaluated on each scan regardless of staleness
- Output: a `ScanResult` struct with lists of stale, new, removed, and unchanged nodes

**Implementation Notes:**
- This is a pure comparison operation — no AST work, just hash diffing
- `removed` nodes should remain in the lockfile with a `status: removed` flag rather than being silently deleted (allows downstream tools to detect deletions)

---

### Phase 3: Structural Checks (F07, F08)

---

#### F07: Structural KIND Checks (Python)

**Priority:** P1
**Dependencies:** F01 (AST parsing), F02/F03 (tracked nodes with KINDs), F16 (rule definitions)
**Estimated Effort:** Medium

Implement ast-grep rules for structural KINDs in Python.

**Acceptance Criteria:**
- `DOCSTRING`: Detect presence of docstring as first expression statement in class/function body
- `DOCTEST`: Detect `>>>` lines within docstrings
- `TYPECHECK`: Detect type annotations on function parameters and return type
- Each check returns `present` or `missing`
- False positive rate <5% on a test corpus of real Python projects

**Implementation Notes:**
- DOCSTRING rule: match `function_definition > block > expression_statement > string` at position 0
- DOCTEST rule: regex match within the docstring string node
- TYPECHECK rule: match `parameters > (typed_parameter | typed_default_parameter)` and `return_type` on the function node

---

#### F08: Structural KIND Checks (Rust)

**Priority:** P1
**Dependencies:** F01, F02/F03, F16
**Estimated Effort:** Medium

Implement ast-grep rules for structural KINDs in Rust.

**Acceptance Criteria:**
- `DOC_COMMENT` (maps to DOCSTRING kind): Detect `///` or `/** */` doc comments preceding the code node
- `DOCTEST`: Detect ` ```rust` or ` ``` ` code blocks within doc comments (Rust doctest convention)
- TYPECHECK: Always `present` for Rust (type system enforces this)

**Implementation Notes:**
- Rust doc comments are `line_comment` nodes starting with `///` — they are siblings, not children, of the documented node
- Multiple consecutive `///` comments should be treated as a single doc comment block

---

### Phase 4: CLI & UX (F09, F10, F11, F12, F13)

---

#### F09: CLI Framework and `init` Command

**Priority:** P1
**Dependencies:** F16 (config), F17 (logging)
**Estimated Effort:** Medium

Set up the CLI entry point and implement `ast-doc init`.

**Acceptance Criteria:**
- CLI argument parsing (explore docopt via the `docopt` crate, fall back to `clap` if docopt is insufficient)
- `ast-doc init --lang python --format yaml` scaffolds a config file
- `ast-doc init --format pyproject` appends `[tools.ast-doc]` section to existing pyproject.toml
- `ast-doc init --format cargo` appends `[package.metadata.ast-doc]` section to existing Cargo.toml
- `ast-doc init --format git` creates a `.gitattributes` entry for lockfile merge strategy
- Detect existing config and warn before overwriting
- `--format json` generates a JSON config (for programmatic consumption)
- `--format toml` generates standalone TOML config

**Implementation Notes:**
- Explore `docopt` crate for CLI parsing; evaluate against `clap` for completeness of flag handling, subcommand support, and shell completion generation
- `init` reads language defaults from compiled-in templates, not from network

---

#### F10: `scan` Command

**Priority:** P1
**Dependencies:** F02, F03, F04, F05, F06, F07/F08
**Estimated Effort:** Medium

Implement the primary scan workflow.

**Acceptance Criteria:**
- `ast-doc scan`: scan, report stale/new/removed/missing, do not modify lockfile
- `ast-doc scan --update`: scan and write updated lockfile
- `ast-doc scan --ci`: scan, exit code 1 if any stale/missing obligations, JSON output
- `ast-doc scan --fix`: run structural checks and auto-fix where possible (placeholder for v0.2 — initially just reports)
- `ast-doc scan --format json`: structured JSON output for agent consumption
- Summary output: counts of tracked, stale, missing, new, removed
- Per-node output: node path, stale kinds, prompt text

**Implementation Notes:**
- The scan pipeline: discover nodes → compute hashes → load lockfile → diff → run structural checks → report
- `--ci` mode should be fast: skip TUI formatting, skip difftastic, pure JSON to stdout
- Exit codes: 0 = all clear, 1 = staleness detected, 2 = error

---

#### F11: `review` Command (TUI)

**Priority:** P1
**Dependencies:** F06 (staleness info), F05 (lockfile write for accept/reject), gix (git history for diff)
**Estimated Effort:** Large

Interactive TUI for reviewing stale nodes.

**Acceptance Criteria:**
- `ast-doc review`: review all stale nodes interactively
- `ast-doc review path/to/file.py::ClassName`: review specific node
- `ast-doc review --scope graph-schema`: review all stale nodes in scope
- `ast-doc review --kind DOCSTRING`: review all stale nodes for a specific kind
- TUI (ratatui) shows: node path, stale kinds, diff (difftastic or unified), prompt text
- Actions: `[a]ccept` (update hash, set reviewed), `[r]eject` (set rejected, suppress until next change), `[s]kip` (no change), `[q]uit`
- Batch mode: cycle through stale nodes one by one
- Non-interactive mode: `ast-doc review --accept-all` (for scripting)

**Implementation Notes:**
- ratatui for TUI rendering
- Difftastic invoked as subprocess: extract old version via `gix` (file at `hash_at_verify` commit), current version from filesystem, diff the extracted node spans
- If difftastic binary is not found, fall back to `similar` crate unified diff
- TUI layout: top panel = node info + prompt, middle panel = diff, bottom panel = actions

---

#### F12: Difftastic Integration

**Priority:** P2
**Dependencies:** F11 (review command consumes diffs), gix (extract historical file versions)
**Estimated Effort:** Medium

Extract node text at two points in time and display structural diff via difftastic.

**Acceptance Criteria:**
- Extract node source at `hash_at_verify` commit using gix
- Extract node source at current working tree
- Invoke difftastic as subprocess with temp files
- Capture and parse difftastic output for TUI display
- Fall back to unified diff if difftastic is not installed
- Detect difftastic version and warn if too old

**Implementation Notes:**
- Difftastic is not a library — it must be invoked as a binary
- `which difft` or `dirs::executable_dir` to locate binary
- Temp files created in system temp dir, cleaned up after display
- Difftastic supports `--display inline` for narrow terminals — detect terminal width and choose display mode

---

#### F13: `export` Command

**Priority:** P2
**Dependencies:** F02, F03, F16 (to read current state from source + config)
**Estimated Effort:** Small

Export inline markers and current tracked state to a config-file format.

**Acceptance Criteria:**
- `ast-doc export` outputs config YAML to stdout
- `ast-doc export --format yaml|toml|json` controls output format
- Export includes: all discovered markers (inline + default), their kinds, tags, and current status
- Export can be redirected to file: `ast-doc export > ast-doc.exported.yaml`
- Export output is valid config that can be merged into `ast-doc.yaml`

**Implementation Notes:**
- Export reads the current scan state (not the lockfile) — it reflects what the code looks like right now
- The exported config does not include defaults or scopes — only the `markers` section
- Merging exported config into existing config is a manual step (v0.2 may add `ast-doc merge`)

---

### Phase 5: Agent Integration (F14, F15)

---

#### F14: Agent Prompt Generation

**Priority:** P1
**Dependencies:** F10 (scan results), F16 (prompt templates from config)
**Estimated Effort:** Small

Generate templated, actionable prompt text for AI coding agents from scan results.

**Acceptance Criteria:**
- Each stale/missing obligation produces a prompt string from the config template
- Template variables: `{node_type}`, `{name}`, `{path}`, `{line_start}`, `{line_end}`, `{kind}`, `{stale_since}`, `{custom_prompt}`, `{scope}`
- `{custom_prompt}` comes from per-marker config (if defined)
- Output format: JSON array of `{node_path, kind, status, prompt}` objects
- Prompts are concise and actionable (one sentence describing what to do)

**Implementation Notes:**
- Template rendering: simple string substitution (no need for a full template engine)
- `custom_prompt` is optional — if not defined, use the KIND-level prompt template

---

#### F15: Claude Code Hook Output

**Priority:** P1
**Dependencies:** F14 (prompt generation), F10 (scan)
**Estimated Effort:** Small

Format scan results specifically for Claude Code hook consumption.

**Acceptance Criteria:**
- `ast-doc scan --ci --format json` produces output parseable by a `.claude/hooks/` script
- Output includes: list of stale nodes with prompts, summary counts, exit code
- Hook script template provided in documentation
- Warning-only: the hook informs the agent, it does not block operations

**Implementation Notes:**
- The hook script is a thin shell wrapper: `ast-doc scan --ci --format json`
- Claude Code hooks read stdout — the JSON must be valid and self-contained
- Include a sample `.claude/hooks/pre-commit/ast-doc-check.sh` in the repo

---

### Phase 6: Git Integration (F16 already covered, continuing with git-specific)

---

#### F16b: Git State Integration (gix)

**Priority:** P1
**Dependencies:** F01 (file discovery), F05 (lockfile includes commit hash)
**Estimated Effort:** Medium

Use gix for git repository integration.

**Acceptance Criteria:**
- Read HEAD commit hash for lockfile `commit` field
- Detect if tracked files have unstaged changes (fast-path skip for unchanged files)
- Extract file content at a specific commit (for review diff display)
- Read `.gitignore` and exclude ignored files from scan
- Graceful degradation: if not in a git repo, all git features are disabled with a warning
- `ast-doc init --format git` writes `.gitattributes` merge strategy for lockfile

**Implementation Notes:**
- gix for all git operations (no shelling out to `git`)
- `gix::open(".")` to discover repo; handle `NotARepository` error gracefully
- For file-at-commit extraction: `repo.find_commit(oid)?.tree()?.lookup_entry_by_path(path)?`
- `.gitattributes` entry: `ast-doc.lock.json merge=union` (or a custom merge driver)

---

## Feature Summary Table

| ID | Feature | Phase | Priority | Dependencies | Effort |
|----|---------|-------|----------|-------------|--------|
| F01 | Tree-Sitter AST Parsing Core | 0 | P0 | None | Medium |
| F16 | Configuration Loading (Figment) | 0 | P0 | None | Medium |
| F17 | Structured Logging (tracing + OTel) | 0 | P0 | None | Small |
| F02 | Default Scan Rules Engine | 1 | P0 | F01, F16 | Medium |
| F03 | Inline Marker Parser | 1 | P0 | F01, F16 | Medium |
| F04 | Content Hashing | 2 | P0 | F01 | Small |
| F05 | Lockfile Read/Write | 2 | P0 | F04, F03, F02 | Medium |
| F06 | Staleness Detection | 2 | P0 | F05, F04 | Small |
| F07 | Structural KIND Checks (Python) | 3 | P1 | F01, F02, F16 | Medium |
| F08 | Structural KIND Checks (Rust) | 3 | P1 | F01, F02, F16 | Medium |
| F09 | CLI Framework + `init` | 4 | P1 | F16, F17 | Medium |
| F10 | `scan` Command | 4 | P1 | F02–F08 | Medium |
| F11 | `review` Command (TUI) | 4 | P1 | F06, F05, gix | Large |
| F12 | Difftastic Integration | 4 | P2 | F11, gix | Medium |
| F13 | `export` Command | 4 | P2 | F02, F03, F16 | Small |
| F14 | Agent Prompt Generation | 5 | P1 | F10, F16 | Small |
| F15 | Claude Code Hook Output | 5 | P1 | F14, F10 | Small |
| F16b | Git State Integration (gix) | 6 | P1 | F01, F05 | Medium |

## Suggested Development Order

```
Sprint 1: F01 → F16 → F17           (foundation: parse, configure, log)
Sprint 2: F02 → F03 → F04           (detection: find nodes, parse markers, hash them)
Sprint 3: F05 → F06                  (tracking: lockfile, staleness)
Sprint 4: F07 → F08 → F09 → F10     (checks + CLI: structural rules, init, scan)
Sprint 5: F14 → F15                  (agent: prompts, hook output)
Sprint 6: F16b → F11 → F12          (git + TUI: review workflow)
Sprint 7: F13                        (export)
```

Sprints 1–3 produce a functional core (scan and detect staleness). Sprint 4 adds the CLI. Sprint 5 adds agent integration (high value, low effort). Sprint 6 adds the interactive review workflow (highest effort). Sprint 7 is cleanup.
