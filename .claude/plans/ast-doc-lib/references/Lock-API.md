# Lock API: ast-doc

**Version:** 0.1.0-draft
**Date:** 2026-03-03

---

## Overview

The lockfile (`ast-doc.lock.json`) is the code-side source of truth for documentation obligation tracking. It records every tracked code node, its content hash, and the status of each documentation obligation (KIND).

The lockfile is committed to version control. It is designed for minimal merge conflicts: one logical entry per line, sorted keys, deterministic output.

Consumer-side tools (mdbook backends, Sphinx plugins, CI pipelines) read the lockfile to determine which external documentation sections may need updating. They do not write to it.

## File Location

Default: `ast-doc.lock.json` in the project root.
Configurable via `settings.lockfile_path` in the config file or `AST_DOC_SETTINGS__LOCKFILE_PATH` env var.

## Format Constraints

- **JSON** — not YAML or TOML, because JSON has no ambiguity in parsing and is universally toolable.
- **Sorted keys** at every nesting level — deterministic output means identical input always produces identical output, reducing spurious diffs.
- **Compact entries** — each tracked node's entry is formatted for minimal vertical space while remaining readable. The top-level structure uses multi-line formatting; the entries within `nodes` aim for a balance between compactness and diffability.
- **Schema version** — the top-level `version` field enables forward-compatible migrations.

## Schema

### Top-Level Structure

```json
{
  "version": 1,
  "generated_at": "2026-03-03T14:00:00Z",
  "commit": "abc123f4567890abcdef1234567890abcdef1234",
  "tool_version": "0.1.0",
  "node_count": 12,
  "nodes": {
    "<node_path>": { ... },
    "<node_path>": { ... }
  }
}
```

| Field | Type | Description |
|-------|------|-------------|
| `version` | integer | Lockfile schema version. Currently `1`. |
| `generated_at` | ISO 8601 string | Timestamp of last lockfile write |
| `commit` | string or null | Git HEAD commit hash at generation time. Null if not a git repo. |
| `tool_version` | string | ast-doc version that generated this lockfile |
| `node_count` | integer | Number of entries in `nodes` (for quick validation) |
| `nodes` | map of string → NodeEntry | Tracked nodes, keyed by node path |

### NodeEntry

```json
{
  "src/graph/schema.py::Chunk": {
    "discovery": "explicit",
    "node_type": "class_definition",
    "file_path": "src/graph/schema.py",
    "line_start": 45,
    "line_end": 82,
    "content_hash": "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
    "ast_hash": "sha256:9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08",
    "marker_raw": "@doc(kinds: [DOCSTRING EXAMPLE] tags: [scope:graph-schema chunk neo4j])",
    "kinds": {
      "DOCSTRING": {
        "check": "structural",
        "status": "present",
        "hash_at_verify": "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
      },
      "EXAMPLE": {
        "check": "advisory",
        "status": "stale",
        "hash_at_verify": "sha256:7a3f1b2c4d5e6f7890abcdef1234567890abcdef1234567890abcdef12345678",
        "stale_since": "2026-03-02T09:00:00Z"
      }
    },
    "tags": ["scope:graph-schema", "chunk", "neo4j"]
  }
}
```

### NodeEntry Fields

| Field | Type | Description |
|-------|------|-------------|
| `discovery` | enum | `"default"`, `"explicit"`, `"explicit+default"` |
| `node_type` | string | tree-sitter node kind (e.g., `class_definition`) |
| `file_path` | string | File path relative to project root |
| `line_start` | integer | Starting line number (1-indexed) |
| `line_end` | integer | Ending line number (1-indexed, inclusive) |
| `content_hash` | string | `sha256:<hex>` of the raw source text of the node |
| `ast_hash` | string | `sha256:<hex>` of the normalized AST structure |
| `marker_raw` | string or null | Raw text of the inline `@doc(...)` marker, if present |
| `kinds` | map of string → ObligationEntry | Per-KIND obligation status |
| `tags` | list of strings | Tags from marker and/or config (sorted) |

### ObligationEntry Fields

| Field | Type | Description |
|-------|------|-------------|
| `check` | enum | `"structural"` or `"advisory"` |
| `status` | enum | See status values below |
| `hash_at_verify` | string or null | Content hash at the time this obligation was last verified/accepted. Null if never verified. |
| `stale_since` | ISO 8601 string or null | Timestamp when staleness was first detected. Null if not stale. |

### Status Values

| Status | Meaning | Set By |
|--------|---------|--------|
| `"present"` | Structural check passed | `scan` (automatic) |
| `"missing"` | Structural check failed | `scan` (automatic) |
| `"stale"` | Content hash changed since last verification | `scan` (automatic) |
| `"reviewed"` | Advisory obligation verified by human/agent | `review --accept` (manual) |
| `"rejected"` | Reviewed and deliberately left as-is | `review --reject` (manual) |
| `"ignored"` | Node has `@doc(ignore)` marker | `scan` (automatic) |
| `"new"` | Node exists in scan but not in previous lockfile | `scan --update` (automatic) |
| `"removed"` | Node exists in lockfile but not in current scan | `scan --update` (automatic) |

### Status Transition Rules

```
Structural obligations:
  scan detects docstring present     → status = "present"
  scan detects docstring missing     → status = "missing"
  content_hash != hash_at_verify     → status = "stale"
  @doc(ignore) on node               → status = "ignored"

Advisory obligations:
  initial state (never reviewed)     → status = "new"
  content_hash != hash_at_verify     → status = "stale"
  user runs `review --accept`        → status = "reviewed", hash_at_verify updated
  user runs `review --reject`        → status = "rejected", hash_at_verify NOT updated
  code changes after reject          → status = "stale" (rejection expires on code change)
  @doc(ignore) on node               → status = "ignored"
```

Key rule: **`rejected` expires when code changes.** If a developer rejects a staleness warning, the rejection is suppressed until the code changes again. This prevents permanent suppression while allowing developers to signal that a trivial change doesn't warrant doc updates.

## Example: Full Lockfile

```json
{
  "version": 1,
  "generated_at": "2026-03-03T14:00:00Z",
  "commit": "abc123f4567890abcdef1234567890abcdef1234",
  "tool_version": "0.1.0",
  "node_count": 4,
  "nodes": {
    "src/graph/connection.py::Neo4jConnection": {
      "ast_hash": "sha256:f1d2e3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2",
      "content_hash": "sha256:f1d2e3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2",
      "discovery": "default",
      "file_path": "src/graph/connection.py",
      "kinds": {
        "DOCSTRING": {
          "check": "structural",
          "hash_at_verify": null,
          "stale_since": null,
          "status": "missing"
        }
      },
      "line_end": 45,
      "line_start": 12,
      "marker_raw": null,
      "node_type": "class_definition",
      "tags": []
    },
    "src/graph/schema.py::Chunk": {
      "ast_hash": "sha256:9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08",
      "content_hash": "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
      "discovery": "explicit+default",
      "file_path": "src/graph/schema.py",
      "kinds": {
        "DOCSTRING": {
          "check": "structural",
          "hash_at_verify": "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
          "stale_since": null,
          "status": "present"
        },
        "EXAMPLE": {
          "check": "advisory",
          "hash_at_verify": "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
          "stale_since": null,
          "status": "reviewed"
        }
      },
      "line_end": 82,
      "line_start": 45,
      "marker_raw": "@doc(kinds: [DOCSTRING EXAMPLE] tags: [scope:graph-schema chunk neo4j])",
      "node_type": "class_definition",
      "tags": ["chunk", "neo4j", "scope:graph-schema"]
    },
    "src/graph/schema.py::Entity": {
      "ast_hash": "sha256:a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2",
      "content_hash": "sha256:b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2c3",
      "discovery": "explicit",
      "file_path": "src/graph/schema.py",
      "kinds": {
        "DOCSTRING": {
          "check": "structural",
          "hash_at_verify": "sha256:7a3f1b2c4d5e6f7890abcdef1234567890abcdef1234567890abcdef12345678",
          "stale_since": "2026-03-02T09:00:00Z",
          "status": "stale"
        },
        "EXAMPLE": {
          "check": "advisory",
          "hash_at_verify": "sha256:7a3f1b2c4d5e6f7890abcdef1234567890abcdef1234567890abcdef12345678",
          "stale_since": "2026-03-02T09:00:00Z",
          "status": "stale"
        }
      },
      "line_end": 55,
      "line_start": 30,
      "marker_raw": "@doc(kinds: [DOCSTRING EXAMPLE DOCTEST] tags: [scope:graph-schema entity])",
      "node_type": "class_definition",
      "tags": ["entity", "scope:graph-schema"]
    },
    "src/utils/internal.py::_helper": {
      "ast_hash": "sha256:deadbeef",
      "content_hash": "sha256:deadbeef",
      "discovery": "explicit",
      "file_path": "src/utils/internal.py",
      "kinds": {},
      "line_end": 20,
      "line_start": 15,
      "marker_raw": "@doc(ignore)",
      "node_type": "function_definition",
      "tags": []
    }
  }
}
```

Note: keys within `nodes` are sorted alphabetically by node path. Keys within each node entry are sorted alphabetically. This ensures deterministic output for clean diffs.

## Consumer-Side Lockfile Bridge

External documentation tools maintain their own state and diff against `ast-doc.lock.json`. The pattern:

### mdbook Backend Example

The mdbook backend maintains `mdbook.lock.json`:

```json
{
  "synced_to_commit": "abc123f4567890abcdef1234567890abcdef1234",
  "synced_to_generated_at": "2026-03-03T14:00:00Z",
  "sections": {
    "graph-schema.md#chunk-node": {
      "source_scope": "graph-schema",
      "source_nodes": ["src/graph/schema.py::Chunk"],
      "last_synced_content_hashes": {
        "src/graph/schema.py::Chunk": "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
      },
      "status": "synced"
    }
  }
}
```

On mdbook build, the backend:

1. Loads `ast-doc.lock.json`
2. For each section in `mdbook.lock.json`, checks if any `source_nodes` have a different `content_hash` than `last_synced_content_hashes`
3. If hashes differ: section is stale. Backend can warn, inject a banner, or fail the build.
4. After successful doc update: developer runs a sync command that updates `mdbook.lock.json` with current hashes.

### Query Patterns for Consumers

Consumers typically filter the lockfile by scope or tag:

```python
# Python consumer example: find all stale nodes in a scope
import json

with open("ast-doc.lock.json") as f:
    lockfile = json.load(f)

stale_in_scope = []
for path, node in lockfile["nodes"].items():
    if "scope:graph-schema" in node["tags"]:
        for kind, obligation in node["kinds"].items():
            if obligation["status"] in ("stale", "missing"):
                stale_in_scope.append({
                    "node": path,
                    "kind": kind,
                    "status": obligation["status"],
                    "since": obligation.get("stale_since"),
                })
```

## Merge Strategy

The lockfile is committed to git. Merge conflicts are handled by:

1. **`.gitattributes` entry:** `ast-doc.lock.json merge=union` — git's union merge strategy appends both sides, which may produce duplicate entries.
2. **Post-merge validation:** `ast-doc scan --update` after merge resolves any duplicates or inconsistencies by regenerating from current source.
3. **Recommended workflow:** After any merge that touches the lockfile, run `ast-doc scan --update` to normalize.

A custom merge driver (v0.2) could provide smarter JSON-aware merging, but the union + regenerate approach is sufficient for v0.1.

## Lockfile Size Estimates

| Project Size | Tracked Nodes | Lockfile Size |
|-------------|--------------|---------------|
| Small (1K LOC) | ~20 | ~10 KB |
| Medium (10K LOC) | ~200 | ~100 KB |
| Large (50K LOC) | ~1,000 | ~500 KB |
| Very large (200K LOC) | ~5,000 | ~2.5 MB |

At these sizes, the lockfile is fast to parse (< 100ms even at 5,000 entries) and manageable for git.

## Constraints and Considerations

**Atomicity:** Lockfile writes must be atomic (write to temp file, rename). A partial write due to crash or interrupt must not corrupt the lockfile.

**Encoding:** The lockfile is always UTF-8. Non-UTF-8 content in source files is hashed as raw bytes but any text fields in the lockfile (e.g., `marker_raw`) use lossy UTF-8 conversion.

**Hash stability:** SHA-256 is the fixed hash algorithm. Changing the algorithm requires a schema version bump and full lockfile regeneration.

**Line endings:** Content hashes are computed on the raw bytes of the source file as read from disk. This means the same file with different line endings (LF vs CRLF) produces different hashes. This is intentional — `.gitattributes` `text=auto` normalization should handle line ending consistency, and if a file's line endings change, that is a real change.

**Removed nodes:** When a tracked node is deleted from the source, `scan --update` marks it as `status: removed` rather than deleting the entry. This allows consumer-side tools to detect that a previously-documented code section no longer exists. Removed entries can be purged with `ast-doc scan --update --prune` (removes all `status: removed` entries).

**Clock skew:** `generated_at` and `stale_since` use the local system clock. In CI environments where builds run across machines, timestamps may not be perfectly consistent. This is acceptable — timestamps are informational, not used for staleness detection (content hashing is the authority).
