# Phase 2: Detection

**Features:** F02 (Default Scan), F03 (Markers), F04 (Hashing)
**Dependencies:** Phase 1 (F01, F16)
**Estimated Effort:** 1 sprint

---

## Overview

This phase implements the two node discovery mechanisms (default rules and inline markers) plus content hashing. Together they produce a complete list of tracked nodes with their obligations and hashes.

## F02: Default Scan Rules Engine

### Objective

Scan source files and discover public API surfaces using per-language ast-grep rules. Produce `TrackedNode` structs with default KIND obligations.

### Implementation

```rust
// crates/ast-doc/src/scanner/discovery.rs
use crate::parser::{Language, LanguageParser};
use crate::config::LanguageDefaults;

pub struct TrackedNode {
    pub path: NodePath,
    pub file_path: PathBuf,
    pub line_range: (usize, usize),
    pub node_kind: String,
    pub source_text: String,
    pub discovery: DiscoveryType,
    pub kinds: HashSet<String>,
    pub tags: Vec<String>,
}

#[derive(Debug, Clone, Copy)]
pub enum DiscoveryType {
    Default,
    Explicit,
    ExplicitPlusDefault,
}

pub fn discover_default_nodes(
    files: &[PathBuf],
    config: &AstDocConfig,
) -> Result<Vec<TrackedNode>, ScanError> {
    // For each file:
    // 1. Determine language from extension
    // 2. Parse with tree-sitter
    // 3. Run default scan rules
    // 4. Create TrackedNode for each match
}
```

### Default Scan Rules

**Python:**
```yaml
- kind: class_definition
  filter: name does not start with "_"
- kind: function_definition
  filter: name does not start with "_"
```

**Rust:**
```yaml
- kind: function_item
  has_modifier: pub
- kind: struct_item
  has_modifier: pub
- kind: enum_item
  has_modifier: pub
- kind: trait_item
  has_modifier: pub
```

### Acceptance Criteria

- [ ] Discover public Python classes and functions
- [ ] Discover pub Rust items (fn, struct, enum, trait)
- [ ] Apply `exclude_names` filter from config
- [ ] Create TrackedNode with correct discovery type
- [ ] Performance: scan 50K LOC in <5 seconds

---

## F03: Inline Marker Parser

### Objective

Parse `@doc(...)` comment markers and associate them with adjacent code nodes. Merge with default-discovered nodes.

### Implementation

```rust
// crates/ast-doc/src/parser/marker.rs
use regex::Regex;

lazy_static! {
    static ref MARKER_REGEX: Regex = Regex::new(
        r"@doc\(\s*(?:ignore|((?:kinds:\s*\[[^\]]*\])?\s*(?:tags:\s*\[[^\]]*\])?))\s*\)"
    ).unwrap();
}

#[derive(Debug, Clone)]
pub struct ParsedMarker {
    pub kinds: Vec<String>,
    pub tags: Vec<String>,
    pub is_ignore: bool,
    pub raw_text: String,
}

pub fn parse_marker(comment_text: &str) -> Option<ParsedMarker> {
    // 1. Match regex
    // 2. Extract kinds list
    // 3. Extract tags list
    // 4. Handle @doc(ignore) special case
}

pub fn associate_markers_with_nodes(
    source: &str,
    tree: &Tree,
) -> HashMap<NodePath, ParsedMarker> {
    // 1. Find all comment nodes matching @doc(
    // 2. For each, find next sibling code node
    // 3. Build mapping
}
```

### Marker Syntax

```
@doc(kinds: [KIND1 KIND2] tags: [tag1 scope:name])
@doc(kinds: [EXAMPLE])           # kinds only
@doc(tags: [scope:api-ref])      # tags only
@doc()                           # bare marker
@doc(ignore)                     # suppress all
```

### Acceptance Criteria

- [ ] Parse full marker syntax correctly
- [ ] Parse partial markers (kinds-only, tags-only)
- [ ] Handle `@doc(ignore)` special case
- [ ] Associate markers with following code nodes
- [ ] Warn on malformed markers (don't fail)
- [ ] Merge with default discovery (union kinds, union tags)

### Test Cases

| Marker | Parsed Result |
|--------|---------------|
| `@doc(kinds: [EXAMPLE DOCTEST])` | kinds: [EXAMPLE, DOCTEST], tags: [] |
| `@doc(tags: [scope:api internal])` | kinds: [], tags: [scope:api, internal] |
| `@doc(ignore)` | is_ignore: true |
| `@doc(malformed` | Warning logged, None returned |

---

## F04: Content Hashing

### Objective

Compute `content_hash` and `ast_hash` for tracked nodes.

### Implementation

```rust
// crates/ast-doc/src/hasher/mod.rs
use sha2::{Sha256, Digest};

pub fn content_hash(source_text: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(source_text.as_bytes());
    format!("sha256:{:x}", hasher.finalize())
}

pub fn ast_hash(node: &SgNode) -> String {
    // Walk subtree, collect (kind, depth) tuples
    // Serialize and hash
    let structure = collect_structure(node);
    let mut hasher = Sha256::new();
    hasher.update(structure.as_bytes());
    format!("sha256:{:x}", hasher.finalize())
}

fn collect_structure(node: &SgNode) -> String {
    let mut result = String::new();
    fn walk(node: &SgNode, depth: usize, out: &mut String) {
        write!(out, "{}:{} ", node.kind(), depth).unwrap();
        for child in node.children() {
            walk(&child, depth + 1, out);
        }
    }
    walk(node, 0, &mut result);
    result
}
```

### Hash Exclusions

The `@doc()` marker comment itself is **excluded** from the content hash. This prevents marker edits from triggering code staleness.

### Acceptance Criteria

- [ ] content_hash is SHA-256 of raw source text
- [ ] ast_hash is SHA-256 of normalized structure
- [ ] Hashes are deterministic
- [ ] Marker comments excluded from content_hash
- [ ] Performance: <1ms per node

---

## Integration: Scanner Orchestration

```rust
// crates/ast-doc/src/scanner/mod.rs
pub fn scan(config: &AstDocConfig, files: &[PathBuf]) -> Result<ScanResult, ScanError> {
    // 1. Discover default nodes
    let default_nodes = discovery::discover_default_nodes(files, config)?;

    // 2. Find and parse markers
    let marker_nodes = marker::discover_explicit_nodes(files, config)?;

    // 3. Merge default + explicit
    let merged = merge::merge_nodes(default_nodes, marker_nodes)?;

    // 4. Compute hashes
    let hashed = merged.into_iter()
        .map(|n| {
            n.content_hash = hasher::content_hash(&n.source_text);
            n.ast_hash = hasher::ast_hash(&n.ast_node);
            n
        })
        .collect();

    Ok(ScanResult { nodes: hashed })
}
```

---

## Deliverables

1. `scanner/discovery.rs` - Default scan rules
2. `parser/marker.rs` - Marker parsing and association
3. `scanner/merge.rs` - Node merging logic
4. `hasher/` - Content and AST hashing
5. Unit tests for each component
6. Integration test: full scan pipeline

## Definition of Done

- [ ] All acceptance criteria met
- [ ] Test fixtures cover edge cases (decorators, nested classes)
- [ ] Performance benchmark passes
- [ ] No clippy warnings
