# SPEC: ast-doc

**Version:** 0.1.0-draft
**Date:** 2026-03-03
**Status:** Draft

---

## 1. Overview

`ast-doc` is a CLI tool that tracks documentation obligations against code using AST-level analysis. It detects when code changes make documentation potentially stale, and emits structured signals for humans, CI systems, and AI coding agents.

The tool operates in three layers:

1. **Detection layer:** Uses ast-grep (tree-sitter) to find code nodes that have documentation obligations — either by default rules (all public API surfaces) or explicit `@doc(...)` inline markers.
2. **Tracking layer:** Maintains a lockfile (`ast-doc.lock.json`) that records the content hash and obligation status of every tracked code node.
3. **Reporting layer:** Produces human-readable (TUI, terminal) and machine-readable (JSON) output describing which obligations are met, stale, or missing.

## 2. Core Concepts

### 2.1 Tracked Node

A **tracked node** is an AST node (class, function, struct, impl block, module-level binding) that has one or more documentation obligations. Tracked nodes are discovered by two mechanisms:

- **Default discovery:** ast-grep rules defined per language in the config file that match public API surfaces. Every node matched by default rules is tracked with the default KIND set.
- **Explicit marking:** An `@doc(...)` comment marker immediately preceding a code node. Explicit markers extend the default KIND set with additional obligations.

Every tracked node is identified by a **node path**: `<file_path>::<node_name>`. For nested items (methods inside classes), the path extends: `<file_path>::<ClassName>::<method_name>`. Node paths must be unique within a project.

### 2.2 KIND

A **KIND** is a named documentation obligation. Each KIND has:

- A `check` type: `structural` (can be verified by ast-grep rules) or `advisory` (verified by human/agent review)
- A set of per-language ast-grep rules (for structural checks)
- A prompt template (for agent output)

Built-in KINDs:

| KIND | Check Type | Description |
|------|-----------|-------------|
| `DOCSTRING` | structural | Docstring/doc-comment present and non-empty |
| `EXAMPLE` | advisory | Usage example exists (in docstring or linked) |
| `DOCTEST` | structural | Runnable doctest present (language-specific detection) |
| `TYPECHECK` | structural | Type annotations present on public interface |
| `CHANGELOG` | advisory | Change noted in changelog artifact |

Users may define custom KINDs in the config file.

### 2.3 Scope

A **scope** is a named routing target defined in the config file. Scopes map to external documentation locations (files, directories, URLs) and carry audience metadata. Code nodes reference scopes via the `scope:` tag prefix.

Scopes decouple code markers from documentation file paths. If a documentation file is renamed or restructured, only the scope definition in config needs updating — not every inline marker.

### 2.4 Tag

A **tag** is a freeform string attached to a tracked node for filtering and routing. Tags with a `:` are **prefixed tags** with special semantics:

- `scope:<name>` — references a scope defined in config
- All other prefixed tags are treated as key:value metadata but have no built-in behavior

Tags without a prefix are plain labels for human/consumer filtering.

### 2.5 Discovery Type

Every tracked node has a `discovery` field:

- `default` — discovered by the default scan rules
- `explicit` — has an inline `@doc(...)` marker
- `explicit+default` — matched by both (explicit marker on a node that would also be caught by defaults)

### 2.6 Obligation Status

Each KIND obligation on a tracked node has a status:

| Status | Meaning |
|--------|---------|
| `present` | Structural check passed (e.g., docstring exists) |
| `missing` | Structural check failed (e.g., no docstring) |
| `stale` | Content hash changed since last verification |
| `reviewed` | Advisory check verified by human/agent; hash recorded |
| `rejected` | Reviewed and deliberately left as-is; suppressed until next code change |
| `ignored` | Node marked with `@doc(ignore)`; all obligations suppressed |

Status transitions:

```
                    ┌─────────────────────────────────────┐
                    │          code changes                │
                    ▼                                      │
  ┌─────────┐   ┌───────┐   review    ┌──────────┐       │
  │ missing  │   │ stale │──accept───▶│ reviewed  │───────┘
  └─────────┘   └───────┘             └──────────┘
       │             │                      ▲
       │             │    review             │
       │             └──reject──▶┌──────────┐│
       │                         │ rejected ││code changes
       │                         └──────────┘│───────▶ stale
       │                                     
  (structural check runs on scan)
       │
       ▼
  ┌─────────┐
  │ present │───────code changes───────▶ stale
  └─────────┘
```

## 3. Inline Marker Syntax

### 3.1 Full Form

```
@doc(kinds: [KIND1 KIND2] tags: [tag1 scope:name key:value])
```

Both sections are optional:

```
@doc(kinds: [EXAMPLE DOCTEST])          # kinds only
@doc(tags: [scope:api-ref networking])  # tags only
@doc()                                  # bare marker: default kinds, no tags
@doc(ignore)                            # special: suppress all obligations
```

### 3.2 Language-Specific Comment Syntax

The marker is embedded in a comment using the language's comment syntax:

**Python:**
```python
# @doc(kinds: [EXAMPLE] tags: [scope:graph-schema chunk])
class Chunk(BaseModel):
    ...
```

**Rust:**
```rust
// @doc(kinds: [EXAMPLE] tags: [scope:api-ref])
pub struct Chunk {
    ...
}
```

### 3.3 Parsing Rules

1. The marker regex: `@doc\(\s*(?:ignore|((?:kinds:\s*\[[^\]]*\])?\s*(?:tags:\s*\[[^\]]*\])?))\s*\)`
2. The marker must appear in a comment node that is an immediate sibling preceding the code node in the tree-sitter CST.
3. If multiple `@doc(...)` markers precede the same node, they are merged (kinds unioned, tags unioned).
4. Whitespace inside brackets is the delimiter for list items. No commas.
5. Tags containing `:` are split into `prefix:value` at the first `:` only.

### 3.4 Marker-to-Node Association

ast-grep's `follows` matcher is used to associate markers with code nodes. The rule structure per language:

```yaml
# Python
rule:
  any:
    - kind: class_definition
    - kind: function_definition
  follows:
    kind: comment
    regex: "@doc\\("
```

**Known constraint:** If a non-comment node (blank line, decorator) intervenes between the marker comment and the code node, `follows` may not match. For Python, decorators are children of the `decorated_definition` node, so `@doc` comments before decorators work if the rule targets `decorated_definition`. This must be tested per language grammar.

## 4. Configuration

See Config-API.md for full schema. Summary of sections:

| Section | Purpose |
|---------|---------|
| `defaults` | Per-language default scan rules and default KINDs |
| `scopes` | Named routing targets with paths and audience metadata |
| `kinds` | KIND definitions with check types, rules, and descriptions |
| `markers` | Explicit marker definitions (Option C — config-defined markers) |
| `prompts` | Per-KIND prompt templates for agent output |
| `aliases` | Short names for documentation paths |
| `settings` | Tool behavior (lockfile path, difftastic path, output format) |

Configuration is loaded via `figment` with the following provider priority (highest wins):

1. CLI flags
2. Environment variables (`AST_DOC_*`)
3. Inline `@doc(...)` markers (for per-node overrides)
4. Project config file (`ast-doc.yaml` or `[tools.ast-doc]` in pyproject.toml / `[package.metadata.ast-doc]` in Cargo.toml)
5. User config file (`~/.config/ast-doc/config.yaml`)
6. Built-in defaults

## 5. Lockfile

See Lock-API.md for full schema. The lockfile (`ast-doc.lock.json`) is a committed artifact with one JSON entry per line (for diff-friendly merges) and sorted keys.

The lockfile records:

- Every tracked node's path, discovery type, content hash, AST hash
- Every obligation's KIND, check type, status, and hash-at-verification
- Tags associated with each node
- The commit hash at which the lockfile was last updated

The lockfile is the **code-side source of truth**. Consumer-side lockfiles (mdbook, Sphinx, etc.) maintain their own state and diff against `ast-doc.lock.json` to detect when their documentation sections need updating.

## 6. Content Hashing

Two hashes are computed per tracked node:

- **content_hash:** SHA-256 of the raw source text of the AST node (including whitespace, comments, string literals). Catches any change.
- **ast_hash:** SHA-256 of the normalized AST structure (node kinds and their tree structure, excluding whitespace and comments). Catches structural changes only.

The primary staleness signal is `content_hash`. `ast_hash` is secondary metadata that consumers can use to distinguish "formatting-only change" (content_hash changed, ast_hash didn't) from "structural change" (both changed).

## 7. Default Scan Rules

The default scan discovers public API surfaces per language:

**Python:**
- `class_definition` where the class name does not start with `_`
- `function_definition` where the function name does not start with `_`
- Module-level `assignment` with `__all__` export list (tracks exported names)

**Rust:**
- `function_item` with `pub` visibility modifier
- `struct_item` with `pub` visibility modifier
- `enum_item` with `pub` visibility modifier
- `trait_item` with `pub` visibility modifier
- `impl_item` for public types (methods within are individually tracked)

Default-discovered nodes receive the default KIND set for their language (typically `[DOCSTRING]`). Explicit markers extend this set.

## 8. Structural Checks

Structural checks are ast-grep rules that verify a KIND obligation is met without human review.

**DOCSTRING (Python):** The first child statement of the function/class body is an `expression_statement` containing a `string` node (the docstring convention).

**DOCSTRING (Rust):** The code node is immediately preceded by one or more `line_comment` nodes starting with `///` or a `block_comment` starting with `/**`.

**DOCTEST (Python):** The docstring (if present) contains at least one line matching `^\s*>>>`.

**TYPECHECK (Python):** All parameters in the function signature have `type` annotations (the `:` annotation syntax), and the function has a `return_type` annotation.

**TYPECHECK (Rust):** Always passes (Rust requires types). This KIND is a no-op for Rust and should be excluded from Rust defaults.

## 9. Difftastic Integration

Difftastic is invoked as an external binary (not a library) for the `review` command. The integration:

1. Extract the tracked node's source text at `hash_at_verify` (from git, using `gix`) into a temp file.
2. Extract the tracked node's current source text into a second temp file.
3. Invoke `difft --display side-by-side <old_file> <new_file>` and capture output.
4. Display output within the ratatui TUI.

If difftastic is not installed, fall back to a unified diff (`similar` crate or built-in).

The `review` command does not use difftastic for staleness *detection* — that's content hashing. Difftastic is purely for the human-facing *display* of what changed.

## 10. Git Integration

`gix` is used for:

- Reading the current HEAD commit hash (stored in lockfile)
- Detecting unstaged changes to tracked files (fast-path: if no changes since last commit, skip re-scan)
- Extracting file content at a specific commit (for `review` diff display)
- Reading `.gitignore` patterns (to skip ignored files during scan)

`ast-doc` does not modify git state. It reads only.

## 11. Observability

`tracing` is used for structured logging throughout the tool. Log levels:

- `ERROR`: Unrecoverable failures (config parse errors, lockfile corruption)
- `WARN`: Recoverable issues (marker syntax errors, missing difftastic binary)
- `INFO`: High-level operations (scan started, N nodes found, lockfile updated)
- `DEBUG`: Per-node processing details
- `TRACE`: AST matching internals, hash computations

OpenTelemetry export is optional and configured via `OTEL_EXPORTER_OTLP_ENDPOINT`. When enabled, each `scan` and `review` operation emits a span with attributes for node count, stale count, and duration. This enables teams to track documentation health over time in their observability platform.

## 12. Error Handling

- **Config errors:** Fatal. Tool exits with error message and non-zero exit code. Suggest `ast-doc init` if no config found.
- **Marker parse errors:** Warning. The malformed marker is logged and skipped; the node is treated as if it has no marker (default rules still apply).
- **AST parse errors:** Warning per file. Files that tree-sitter cannot parse are skipped with a warning. Scan continues.
- **Lockfile corruption:** Fatal. Suggest `ast-doc scan --update --force` to regenerate.
- **Git errors:** Non-fatal. If gix fails (not a git repo, detached HEAD), the tool operates without git integration (no commit hashes, no fast-path, no diff display in review).
- **Difftastic not found:** Non-fatal. `review` falls back to unified diff.

## References

- CLI-Behaviour.md: Command interface specification
- Config-API.md: Configuration schema
- Lock-API.md: Lockfile schema
- Module-Structure.md: Rust module layout
- ADRs.md: Architectural decisions
