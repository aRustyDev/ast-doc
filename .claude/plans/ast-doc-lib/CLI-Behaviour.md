# CLI Behaviour: ast-doc

**Version:** 0.1.0-draft
**Date:** 2026-03-03

---

## General Conventions

- All commands respect `--format` for output format (default: human-readable terminal)
- All commands respect `--quiet` (suppress non-error output) and `--verbose` (increase log level)
- Exit codes: `0` = success, `1` = staleness/issues detected (expected), `2` = error (unexpected)
- When stdout is not a TTY, output defaults to plain text (no colors, no TUI). Use `--format json` for structured machine output.
- Config file is auto-discovered by walking up from CWD: `ast-doc.yaml`, then `pyproject.toml` (`[tools.ast-doc]`), then `Cargo.toml` (`[package.metadata.ast-doc]`). Override with `--config <path>`.

---

## `ast-doc init`

**Purpose:** Scaffold a new ast-doc configuration file and optionally set up git integration.

### Usage

```
ast-doc init [--format <fmt>] [--lang <language>...] [--force]
```

### Flags

| Flag | Values | Default | Description |
|------|--------|---------|-------------|
| `--format` | `yaml`, `json`, `toml`, `pyproject`, `cargo`, `git` | `yaml` | Output format / target file |
| `--lang` | `python`, `rust` | auto-detect | Languages to include in default rules. Repeatable. |
| `--force` | — | false | Overwrite existing config without prompting |

### Behaviour by Format

**`--format yaml`**
Creates `ast-doc.yaml` in the current directory with:
- `defaults` section with scan rules for specified languages
- `kinds` section with built-in KIND definitions
- `scopes` section with a placeholder example
- `prompts` section with default prompt templates
- `settings` section with defaults

**`--format json`**
Same content as yaml, written as `ast-doc.json`.

**`--format toml`**
Same content as yaml, written as `ast-doc.toml`.

**`--format pyproject`**
Appends a `[tools.ast-doc]` section to the existing `pyproject.toml` in the current directory. If `pyproject.toml` does not exist, creates it with only the `[tools.ast-doc]` section. If `[tools.ast-doc]` already exists, exits with error unless `--force`.

**`--format cargo`**
Appends a `[package.metadata.ast-doc]` section to the existing `Cargo.toml`. Same create/error semantics as pyproject.

**`--format git`**
Does not create a config file. Instead:
1. Appends `ast-doc.lock.json merge=union` to `.gitattributes` (creates if missing)
2. Prints instructions for setting up a custom merge driver if desired
3. Adds `ast-doc.lock.json` to `.gitattributes` for diff display: `ast-doc.lock.json diff=json`

**Multiple formats can be combined:**
```bash
ast-doc init --format yaml --format git --lang python
```

### Auto-Detection

If `--lang` is not specified, `init` scans the current directory for:
- `*.py` files → adds Python defaults
- `*.rs` files or `Cargo.toml` → adds Rust defaults
- If no recognized files found, prompts the user (or defaults to Python if non-interactive)

### Example Session

```
$ ast-doc init --lang python --format yaml

Created ast-doc.yaml with:
  Languages: python
  Default kinds: DOCSTRING
  Scopes: (none configured — edit ast-doc.yaml to add scopes)

Next steps:
  1. Run `ast-doc scan` to discover tracked nodes
  2. Edit ast-doc.yaml to define scopes and custom markers
  3. Run `ast-doc init --format git` to set up git merge strategy
```

---

## `ast-doc scan`

**Purpose:** Discover tracked nodes, compute hashes, compare against lockfile, run structural checks, and report results.

### Usage

```
ast-doc scan [--update] [--ci] [--fix] [--format <fmt>] [--scope <scope>] [--kind <kind>]
```

### Flags

| Flag | Values | Default | Description |
|------|--------|---------|-------------|
| `--update` | — | false | Write updated lockfile after scan |
| `--ci` | — | false | CI mode: JSON output, exit code 1 on any issues |
| `--fix` | — | false | Attempt auto-fixes (v0.2: placeholder, reports fixable issues) |
| `--format` | `json`, `yaml`, `toml`, `text` | `text` | Output format |
| `--scope` | scope name | all | Filter results to nodes in the specified scope |
| `--kind` | KIND name | all | Filter results to nodes with the specified kind obligation |
| `--path` | file glob | all | Filter to files matching the glob |

### Behaviour

**Default (no flags):**
1. Load config
2. Discover all tracked nodes (default scan + inline markers)
3. Compute content_hash and ast_hash for each node
4. Load existing lockfile (if present)
5. Compare hashes → determine stale, new, removed nodes
6. Run structural checks for each node's KINDs
7. Print summary to stdout
8. Do NOT modify lockfile
9. Exit 0

**`--update`:**
Same as above, but after step 6:
- Write updated lockfile with current hashes and structural check results
- New nodes are added with status `new` (obligations unchecked for advisory kinds)
- Removed nodes are marked `status: removed` (not deleted from lockfile)
- Stale nodes have their `content_hash` updated but `hash_at_verify` is NOT updated (that requires `review --accept`)

**`--ci`:**
Same as default, but:
- Output is JSON (regardless of `--format`)
- Exit code 1 if any node has `status: missing` or `status: stale`
- Exit code 0 if all obligations are met
- Exit code 2 on error
- No interactive prompts, no color, no progress bars

**`--fix`:**
(v0.1: reports fixable issues only. v0.2+: auto-fixes where possible.)
Fixable issues in v0.2 scope:
- Missing DOCSTRING: generate a stub docstring from function signature
- Missing TYPECHECK: add `-> None` return type annotation to functions without return statements

### Output Format (text, default)

```
$ ast-doc scan

ast-doc scan — 3 files, 12 tracked nodes

  ✓ src/graph/schema.py::Chunk          DOCSTRING: present  EXAMPLE: reviewed
  ✗ src/graph/schema.py::Entity         DOCSTRING: present  EXAMPLE: stale (since 2026-03-02)
  ✗ src/graph/connection.py::connect     DOCSTRING: missing
  ○ src/graph/queries.py::get_chunks    DOCSTRING: present  (new — not in lockfile)
  ⊘ src/utils/internal.py::_helper      (ignored)

Summary: 12 tracked | 1 stale | 1 missing | 1 new | 1 ignored | 8 ok
```

### Output Format (JSON, `--ci` or `--format json`)

```json
{
  "version": 1,
  "timestamp": "2026-03-03T14:00:00Z",
  "commit": "abc123f",
  "summary": {
    "tracked": 12,
    "stale": 1,
    "missing": 1,
    "new": 1,
    "ignored": 1,
    "ok": 8
  },
  "nodes": [
    {
      "path": "src/graph/schema.py::Entity",
      "node_type": "class_definition",
      "line_range": [30, 55],
      "discovery": "explicit",
      "obligations": [
        {
          "kind": "DOCSTRING",
          "status": "present"
        },
        {
          "kind": "EXAMPLE",
          "status": "stale",
          "stale_since": "2026-03-02T09:00:00Z",
          "prompt": "Review the usage example for `Entity` — implementation has changed."
        }
      ],
      "tags": ["scope:graph-schema", "entity"]
    }
  ]
}
```

---

## `ast-doc review`

**Purpose:** Interactively review stale nodes, inspect diffs, and accept or reject changes.

### Usage

```
ast-doc review [<node_path>] [--all] [--scope <scope>] [--kind <kind>] [--accept-all]
```

### Flags

| Flag | Values | Default | Description |
|------|--------|---------|-------------|
| `<node_path>` | e.g. `src/foo.py::Bar` | — | Review a specific node |
| `--all` | — | true (if no node_path) | Review all stale nodes |
| `--scope` | scope name | all | Filter to stale nodes in scope |
| `--kind` | KIND name | all | Filter to stale nodes for a specific kind |
| `--accept-all` | — | false | Non-interactive: accept all stale nodes |
| `--reject-all` | — | false | Non-interactive: reject all stale nodes |

### Interactive TUI Behaviour

When reviewing interactively (no `--accept-all` / `--reject-all`), ast-doc launches a ratatui TUI:

```
╭─ Review: src/graph/schema.py::Entity ──────────────────────────╮
│  Node: class Entity (lines 30–55)                              │
│  Kind: EXAMPLE                                                 │
│  Status: stale since 2026-03-02                                │
│  Scope: graph-schema                                           │
│  Tags: entity                                                  │
│                                                                │
│  Prompt: Review the usage example for `Entity` —               │
│          implementation has changed.                            │
╰────────────────────────────────────────────────────────────────╯
╭─ Diff (difftastic) ───────────────────────────────────────────╮
│  class Entity:                    class Entity:                │
│      id: str                          id: str                  │
│      name: str                        name: str                │
│      type: str                        type: str                │
│                                       canonical_name: str  [+] │
│      confidence: float                confidence: float        │
│      source: str                      source: str              │
╰────────────────────────────────────────────────────────────────╯
╭────────────────────────────────────────────────────────────────╮
│  [a] Accept  [r] Reject  [s] Skip  [q] Quit     (1 of 3)     │
╰────────────────────────────────────────────────────────────────╯
```

### Actions

| Key | Action | Lockfile Effect |
|-----|--------|-----------------|
| `a` | Accept | `hash_at_verify` ← current `content_hash`; `status` ← `reviewed` |
| `r` | Reject | `status` ← `rejected`; suppressed until next code change |
| `s` | Skip | No lockfile change; will appear again on next review |
| `q` | Quit | Save any accept/reject changes made so far, exit |

### Non-Interactive Mode

```bash
# Accept all stale — useful in CI after human batch-approves
ast-doc review --accept-all

# Reject all stale for a specific kind
ast-doc review --kind CHANGELOG --reject-all
```

### Fallback When Difftastic Not Found

```
╭─ Diff (unified — install difftastic for structural diff) ─────╮
│  @@ -30,6 +30,7 @@                                            │
│   class Entity:                                                │
│       id: str                                                  │
│       name: str                                                │
│       type: str                                                │
│  +    canonical_name: str                                      │
│       confidence: float                                        │
│       source: str                                              │
╰────────────────────────────────────────────────────────────────╯
```

### Edge Cases

- **No stale nodes:** Prints "No stale nodes to review." and exits 0.
- **Node path not found:** Prints "Node `<path>` not found in lockfile." and exits 2.
- **Lockfile doesn't exist:** Prints "No lockfile found. Run `ast-doc scan --update` first." and exits 2.
- **Not a git repo:** Diff display is unavailable (no historical version to compare against). Shows current source text only with a note: "Git history unavailable — showing current source only."

---

## `ast-doc export`

**Purpose:** Export the current state of inline markers and discovered nodes as a config-file fragment.

### Usage

```
ast-doc export [--format <fmt>]
```

### Flags

| Flag | Values | Default | Description |
|------|--------|---------|-------------|
| `--format` | `yaml`, `json`, `toml` | `yaml` | Output format |

### Behaviour

1. Scan source files for inline `@doc(...)` markers
2. Scan source files for default-discovered nodes
3. For each tracked node, produce a config `markers` entry with: kinds, tags, current status
4. Output to stdout

**Does NOT include:** `defaults`, `scopes`, `kinds`, `prompts`, or `settings` sections. Export produces only the `markers` section — a snapshot of what's currently tracked.

### Example Output

```yaml
# ast-doc export — generated 2026-03-03T14:00:00Z
markers:
  src/graph/schema.py::Chunk:
    kinds: [DOCSTRING, EXAMPLE]
    tags: [scope:graph-schema, chunk, neo4j]
  src/graph/schema.py::Entity:
    kinds: [DOCSTRING, EXAMPLE, DOCTEST]
    tags: [scope:graph-schema, entity]
  src/graph/connection.py::Neo4jConnection:
    kinds: [DOCSTRING]
    tags: []
```

### Use Case

The primary workflow is consolidation: a developer has added inline markers to several files and wants to move them into the config file for centralized management.

```bash
# Export current markers
ast-doc export > markers-fragment.yaml

# Manually merge into ast-doc.yaml
# (v0.2 may provide `ast-doc merge`)

# Optionally remove inline markers from source (manual step)
```

---

## Global Flags

These flags apply to all commands:

| Flag | Description |
|------|-------------|
| `--config <path>` | Path to config file (overrides auto-discovery) |
| `--lockfile <path>` | Path to lockfile (overrides config setting) |
| `--verbose`, `-v` | Increase log verbosity. Repeatable (`-vv` for trace). |
| `--quiet`, `-q` | Suppress non-error output |
| `--no-color` | Disable colored output |
| `--version` | Print version and exit |
| `--help`, `-h` | Print help and exit |

---

## Exit Codes

| Code | Meaning | Commands |
|------|---------|----------|
| 0 | Success / no issues | All |
| 1 | Issues detected (stale, missing) — expected, not an error | `scan`, `scan --ci` |
| 2 | Error (config invalid, lockfile corrupt, node not found) | All |

---

## Shell Completion

ast-doc should generate shell completions for bash, zsh, fish, and PowerShell. If using `clap`, this is built-in via `clap_complete`. If using `docopt`, completion generation may require a separate approach.

```bash
ast-doc completions bash > /etc/bash_completion.d/ast-doc
ast-doc completions zsh > ~/.zfunc/_ast-doc
ast-doc completions fish > ~/.config/fish/completions/ast-doc.fish
```

---

## Environment Variables

| Variable | Maps To | Description |
|----------|---------|-------------|
| `AST_DOC_CONFIG` | `--config` | Config file path |
| `AST_DOC_LOCKFILE` | `--lockfile` | Lockfile path |
| `AST_DOC_LOG_LEVEL` | `--verbose`/`--quiet` | Log level: `error`, `warn`, `info`, `debug`, `trace` |
| `AST_DOC_NO_COLOR` | `--no-color` | Disable color: `1`, `true` |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | — | OpenTelemetry collector endpoint (enables tracing export) |
| `NO_COLOR` | `--no-color` | Respects the no-color.org standard |

---

## Claude Code Hook Integration

A sample hook for Claude Code (warning-only):

```bash
#!/bin/bash
# .claude/hooks/pre-commit/ast-doc-check.sh
OUTPUT=$(ast-doc scan --ci --format json 2>/dev/null)
EXIT=$?

if [ $EXIT -eq 1 ]; then
    echo "ast-doc: Documentation obligations need attention"
    echo "$OUTPUT"
fi

# Always exit 0 — warning only, don't block commits
exit 0
```

The hook outputs structured JSON that Claude Code can parse and act on. The `prompt` field in each stale node provides the agent with specific remediation instructions.
