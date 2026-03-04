# Config API: ast-doc

**Version:** 0.1.0-draft
**Date:** 2026-03-03

---

## Configuration Sources (Priority Order)

Figment loads configuration from multiple sources. Higher priority sources override lower ones:

| Priority | Source | Description |
|----------|--------|-------------|
| 1 (highest) | CLI flags | `--config`, `--lockfile`, `--verbose` etc. |
| 2 | Environment variables | `AST_DOC_*` prefix, `__` for nesting |
| 3 | Project config file | `ast-doc.yaml`, `pyproject.toml`, `Cargo.toml` (first found) |
| 4 | User config file | `~/.config/ast-doc/config.yaml` (via `dirs::config_dir`) |
| 5 (lowest) | Built-in defaults | Compiled into the binary |

Inline `@doc(...)` markers are not part of the figment stack. They are parsed separately and merged with config-defined markers at the scanner level. Inline markers **extend** config-defined markers (kinds are unioned, tags are unioned). They do not replace them.

## Config File Discovery

When no `--config` flag is provided, ast-doc searches upward from the current working directory for:

1. `ast-doc.yaml`
2. `ast-doc.toml`
3. `ast-doc.json`
4. `pyproject.toml` (checks for `[tools.ast-doc]` section)
5. `Cargo.toml` (checks for `[package.metadata.ast-doc]` section)

The first match wins. If no config is found, ast-doc uses built-in defaults and emits a warning suggesting `ast-doc init`.

## Full Schema

### Top-Level Structure

```yaml
# ast-doc.yaml
version: 1                    # Schema version (required)

settings: { ... }             # Tool behavior settings
defaults: { ... }             # Per-language default scan rules
kinds: { ... }                # KIND definitions
scopes: { ... }               # Named routing targets
markers: { ... }              # Config-defined markers (Option C)
prompts: { ... }              # Per-KIND prompt templates
aliases: { ... }              # Short names for paths
```

---

### `settings`

```yaml
settings:
  lockfile_path: "ast-doc.lock.json"     # Relative to project root
  difftastic_path: null                  # null = auto-detect via PATH
  output_format: "text"                  # Default output format: text | json | yaml
  fail_on_stale: false                   # If true, scan exits 1 on any stale node
  fail_on_missing: true                  # If true, scan exits 1 on any missing obligation
  ignore_patterns:                       # Glob patterns to exclude from scanning
    - "tests/**"
    - "**/__pycache__/**"
    - "**/target/**"
  discovery_mode: "default+explicit"     # "default+explicit" | "explicit-only" | "default-only"
```

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `lockfile_path` | string | `"ast-doc.lock.json"` | Path to lockfile relative to project root |
| `difftastic_path` | string or null | null | Explicit path to difftastic binary; null means search PATH |
| `output_format` | enum | `"text"` | Default output format for all commands |
| `fail_on_stale` | bool | false | Whether `scan` exits 1 on stale nodes |
| `fail_on_missing` | bool | true | Whether `scan` exits 1 on missing structural obligations |
| `ignore_patterns` | list of strings | `[]` | Glob patterns for files/dirs to skip during scanning |
| `discovery_mode` | enum | `"default+explicit"` | Controls which discovery mechanisms are active |

**`discovery_mode` values:**
- `default+explicit`: Both default scan rules and inline markers are active (recommended)
- `explicit-only`: Only nodes with `@doc(...)` markers are tracked
- `default-only`: Only default scan rules apply; inline markers are ignored

---

### `defaults`

Per-language default scan rules and default KIND obligations.

```yaml
defaults:
  python:
    file_extensions: [".py"]
    match:
      - kind: class_definition
        visibility: public          # name does not start with _
      - kind: function_definition
        visibility: public
    kinds: [DOCSTRING]              # Default obligations for matched nodes
    exclude_names:                  # Name patterns to skip even if public
      - "__init__"                  # optional: skip __init__ by default
      - "main"

  rust:
    file_extensions: [".rs"]
    match:
      - kind: function_item
        has_modifier: pub
      - kind: struct_item
        has_modifier: pub
      - kind: enum_item
        has_modifier: pub
      - kind: trait_item
        has_modifier: pub
    kinds: [DOCSTRING]
    exclude_names: []
```

| Field | Type | Description |
|-------|------|-------------|
| `file_extensions` | list of strings | File extensions for this language |
| `match` | list of match rules | ast-grep node kinds + conditions that define "public API" |
| `kinds` | list of KIND names | Default obligations applied to every matched node |
| `exclude_names` | list of strings | Node names to skip even if matched (glob patterns) |

**Match rule fields:**

| Field | Type | Description |
|-------|------|-------------|
| `kind` | string | tree-sitter node kind (e.g., `class_definition`, `function_item`) |
| `visibility` | `public` or `any` | Filter by visibility convention |
| `has_modifier` | string | Required modifier keyword (e.g., `pub` for Rust) |
| `parent_kind` | string (optional) | Only match if parent node is this kind (e.g., `impl_item` for methods) |

---

### `kinds`

KIND definitions with check types and per-language structural rules.

```yaml
kinds:
  DOCSTRING:
    check: structural
    description: "Docstring or doc-comment present and non-empty"
    rules:
      python:
        # ast-grep rule: function/class body's first statement is a string expression
        rule:
          kind: expression_statement
          inside:
            kind: block
            inside:
              any:
                - kind: class_definition
                - kind: function_definition
          nth_child: 0
          has:
            kind: string
      rust:
        # Doc comments are siblings preceding the node
        rule:
          kind: line_comment
          regex: "^///"
          follows: false    # the doc comment PRECEDES the code node

  EXAMPLE:
    check: advisory
    description: "Usage example exists in docstring or linked documentation"

  DOCTEST:
    check: structural
    description: "Runnable doctest present"
    rules:
      python:
        # Docstring contains >>> lines
        rule:
          kind: string
          regex: ">>>"
          inside:
            kind: expression_statement
            inside:
              kind: block
      rust:
        # Doc comment contains ```rust or ``` code block
        rule:
          kind: line_comment
          regex: "```"

  TYPECHECK:
    check: structural
    description: "Type annotations present on public interface"
    rules:
      python:
        rule:
          kind: function_definition
          has:
            kind: return_type
      rust:
        # Always passes — Rust enforces types
        always: true

  CHANGELOG:
    check: advisory
    description: "Change noted in changelog or release notes"

  # User-defined custom KIND example:
  API_SPEC:
    check: advisory
    description: "OpenAPI spec updated to reflect endpoint changes"
```

| Field | Type | Description |
|-------|------|-------------|
| `check` | `structural` or `advisory` | Whether the check can be verified by AST rule or requires human review |
| `description` | string | Human-readable description of the obligation |
| `rules` | map of language → ast-grep rule | Structural check rules per language |
| `always` | bool (optional) | If true, check always passes for this language (e.g., TYPECHECK for Rust) |

**Custom KINDs:** Users add entries to the `kinds` section. Advisory KINDs require no rules. Structural KINDs require per-language ast-grep rule definitions.

---

### `scopes`

Named routing targets that decouple code markers from documentation file paths.

```yaml
scopes:
  graph-schema:
    path: "docs/graph-schema.md"
    sections: ["chunk-node", "entity-node", "edge-types"]
    audience: [internal, contributors]
    description: "Neo4j graph schema documentation"

  api-reference:
    path: "docs/api/"
    audience: [external, users]
    description: "Public API reference documentation"

  changelog:
    path: "CHANGELOG.md"
    audience: [external]
    description: "Release changelog"

  internal-notes:
    path: "docs/internal/"
    audience: [internal]
    description: "Team-internal design notes"
```

| Field | Type | Description |
|-------|------|-------------|
| `path` | string | File or directory path (relative to project root) where this scope's docs live |
| `sections` | list of strings (optional) | Named sections within the document (for more granular tracking) |
| `audience` | list of strings | Who this documentation is for; consumers filter by audience |
| `description` | string (optional) | Human-readable description |

Scopes are referenced in code via `scope:<name>` tags:

```python
# @doc(tags: [scope:graph-schema chunk])
class Chunk:
    ...
```

If a `scope:` tag references a scope name not defined in config, ast-doc emits a warning but still tracks the node. The unresolved scope name is preserved in the lockfile as-is.

---

### `markers`

Config-defined markers (Option C). These define obligations for specific code nodes without requiring inline `@doc(...)` comments in the source.

```yaml
markers:
  "src/graph/schema.py::Chunk":
    kinds: [EXAMPLE]                    # Extends default kinds
    tags: [scope:graph-schema, chunk, neo4j]
    prompt: "Ensure the Chunk class docstring reflects all current fields and their Neo4j storage semantics."

  "src/graph/schema.py::Entity":
    kinds: [EXAMPLE, DOCTEST]
    tags: [scope:graph-schema, entity]

  "src/graph/connection.py::*":          # Wildcard: all public nodes in this file
    kinds: [DOCSTRING]
    tags: [scope:api-reference]
```

| Field | Type | Description |
|-------|------|-------------|
| (key) | node path or glob | `file_path::NodeName` or `file_path::*` for all nodes in file |
| `kinds` | list of KIND names | Obligations for this node (extends defaults) |
| `tags` | list of strings | Tags including `scope:` references |
| `prompt` | string (optional) | Custom prompt text for this specific marker, used in agent output |

**Merge semantics:** If a node has both a config marker and an inline `@doc(...)` marker, kinds are unioned and tags are unioned. The more specific `prompt` (inline custom_prompt if present, else config prompt) takes precedence.

**Glob patterns:** `::*` matches all tracked nodes in the file. `src/graph/**::*` matches all tracked nodes in all files under `src/graph/`. Glob matching uses the same engine as `ignore_patterns`.

---

### `prompts`

Per-KIND prompt templates used for agent output generation.

```yaml
prompts:
  DOCSTRING:
    missing: "Add a docstring to {node_type} `{name}` at {path}:{line_start}. Describe its purpose, parameters, and return value."
    stale: "The docstring for {node_type} `{name}` at {path}:{line_start} may be outdated. The implementation changed on {stale_since}. Review and update if needed."

  EXAMPLE:
    missing: "Add a usage example for {node_type} `{name}` at {path}:{line_start}."
    stale: "Review the usage example for `{name}` — the implementation has changed since the example was last verified."

  DOCTEST:
    missing: "Add a runnable doctest for `{name}` at {path}:{line_start}."
    stale: "Run and verify the doctest for `{name}` — the implementation may have changed."

  TYPECHECK:
    missing: "Add type annotations to `{name}` at {path}:{line_start}. Annotate all parameters and the return type."
    stale: "Verify type annotations for `{name}` — the function signature may have changed."

  CHANGELOG:
    missing: "Note the changes to `{name}` in the changelog."
    stale: "The changelog entry for `{name}` may need updating."
```

**Template variables:**

| Variable | Source | Description |
|----------|--------|-------------|
| `{node_type}` | AST | tree-sitter node kind (e.g., `class_definition`, `function_item`) |
| `{name}` | AST | Node name (e.g., `Chunk`, `connect`) |
| `{path}` | Filesystem | File path relative to project root |
| `{line_start}` | AST | Starting line number of the node |
| `{line_end}` | AST | Ending line number of the node |
| `{kind}` | Obligation | The KIND name (e.g., `DOCSTRING`) |
| `{stale_since}` | Lockfile | ISO timestamp when staleness was first detected |
| `{scope}` | Tags | Resolved scope name (if `scope:` tag present) |
| `{custom_prompt}` | Config marker | Per-marker custom prompt text |

If a template variable is not available (e.g., no `{scope}` for a node without a scope tag), it is replaced with an empty string.

---

### `aliases`

Short names for documentation paths. Used by `scope.path` resolution and for human convenience.

```yaml
aliases:
  graph-schema: "docs/graph-schema.md"
  pipeline-adr: "docs/adrs/ADR-001-pipeline-workflow.md"
  api-docs: "docs/api/"
```

When a scope's `path` matches an alias key, it resolves to the alias value. Aliases are also available in prompt templates via `{alias:<name>}`.

---

## pyproject.toml Format

```toml
[tools.ast-doc]
version = 1

[tools.ast-doc.settings]
lockfile_path = "ast-doc.lock.json"
fail_on_missing = true
ignore_patterns = ["tests/**", "**/__pycache__/**"]

[tools.ast-doc.defaults.python]
file_extensions = [".py"]
kinds = ["DOCSTRING"]

[[tools.ast-doc.defaults.python.match]]
kind = "class_definition"
visibility = "public"

[[tools.ast-doc.defaults.python.match]]
kind = "function_definition"
visibility = "public"

[tools.ast-doc.scopes.graph-schema]
path = "docs/graph-schema.md"
audience = ["internal", "contributors"]

[tools.ast-doc.kinds.DOCSTRING]
check = "structural"
description = "Docstring present and non-empty"

[tools.ast-doc.kinds.EXAMPLE]
check = "advisory"
description = "Usage example exists"

[tools.ast-doc.markers."src/graph/schema.py::Chunk"]
kinds = ["EXAMPLE"]
tags = ["scope:graph-schema", "chunk"]
```

**Figment TOML extraction:** When loading from `pyproject.toml`, figment's TOML provider extracts the `tools.ast-doc` subtree and treats it as the root config. The `[tools]` and `[tools.ast-doc]` nesting is stripped during loading.

## Cargo.toml Format

```toml
[package.metadata.ast-doc]
version = 1

[package.metadata.ast-doc.settings]
lockfile_path = "ast-doc.lock.json"

[package.metadata.ast-doc.defaults.rust]
file_extensions = [".rs"]
kinds = ["DOCSTRING"]

[[package.metadata.ast-doc.defaults.rust.match]]
kind = "function_item"
has_modifier = "pub"
```

Same extraction semantics: `package.metadata.ast-doc` subtree becomes the config root.

## Environment Variable Mapping

Environment variables use the `AST_DOC_` prefix and `__` for nesting:

| Variable | Config Path |
|----------|-------------|
| `AST_DOC_SETTINGS__LOCKFILE_PATH` | `settings.lockfile_path` |
| `AST_DOC_SETTINGS__FAIL_ON_MISSING` | `settings.fail_on_missing` |
| `AST_DOC_SETTINGS__OUTPUT_FORMAT` | `settings.output_format` |

Environment variables can only override scalar values. Complex structures (lists, nested maps) cannot be set via env vars — use a config file for those.

## Validation and Error Reporting

Config validation occurs immediately after loading. Errors include:

| Error | Message |
|-------|---------|
| Missing `version` field | `Config error: missing required field 'version'` |
| Unknown KIND referenced in markers | `Config warning: marker 'src/foo.py::Bar' references unknown kind 'UNKNOWN_KIND'` |
| Unknown scope referenced in defaults | `Config warning: scope 'nonexistent' referenced but not defined in scopes section` |
| Invalid ast-grep rule syntax | `Config error: invalid rule in kinds.DOCSTRING.rules.python: {details}` |
| Conflicting glob patterns in markers | `Config warning: markers 'src/graph/**::*' and 'src/graph/schema.py::Chunk' overlap — explicit path takes precedence` |

Warnings do not prevent execution. Errors cause exit with code 2.

## JSON Schema Generation

`ast-doc` can generate a JSON Schema for its config format:

```bash
ast-doc schema --target config > ast-doc.schema.json
ast-doc schema --target lockfile > lockfile.schema.json
```

This uses `schemars` derive macros on the config and lockfile structs. The generated schema can be used by editors (VS Code, IntelliJ) for config file validation and autocompletion.

## Considerations and Constraints

**Config file size:** For large projects with many markers, the config file can grow large. Glob patterns in the `markers` section (`src/graph/**::*`) reduce verbosity. If config exceeds ~500 lines, consider splitting into multiple files with figment's merge capabilities (v0.2 feature).

**Config file conflicts in teams:** Multiple developers editing `ast-doc.yaml` simultaneously will cause merge conflicts, especially in the `markers` section. Mitigation: encourage inline markers for per-node config (Option A) and reserve the config file for shared settings (scopes, kinds, prompts). The `markers` section should primarily use glob patterns, not per-node entries.

**Figment provider ordering:** The provider stack is built at startup and is not modifiable at runtime. If a user has both `ast-doc.yaml` and a `[tools.ast-doc]` section in `pyproject.toml`, only the first-discovered config file is loaded. This is a deliberate simplification — merging configs from multiple project-level files would create confusion about which value wins.

**TOML limitations:** TOML's array-of-tables syntax (`[[tools.ast-doc.defaults.python.match]]`) is more verbose than YAML's list syntax. This is an inherent TOML limitation. For complex configs, YAML is recommended.
