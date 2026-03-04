# Phase 3: Tracking

**Features:** F05 (Lockfile), F06 (Staleness Detection)
**Dependencies:** Phase 2 (F04 hashes, F02/F03 nodes)
**Estimated Effort:** 0.5 sprint

---

## Overview

This phase implements the lockfile read/write operations and staleness detection by comparing current hashes against stored hashes.

## F05: Lockfile Read/Write

### Objective

Read and write `ast-doc.lock.json` with deterministic, git-friendly output.

### Implementation

```rust
// crates/ast-doc/src/lockfile/schema.rs
use serde::{Deserialize, Serialize};
use schemars::JsonSchema;

#[derive(Debug, Clone, Serialize, Deserialize, JsonSchema)]
pub struct Lockfile {
    pub version: u32,
    pub generated_at: String,
    pub commit: Option<String>,
    pub tool_version: String,
    pub node_count: usize,
    pub nodes: BTreeMap<String, NodeEntry>,  // BTreeMap for sorted keys
}

#[derive(Debug, Clone, Serialize, Deserialize, JsonSchema)]
pub struct NodeEntry {
    pub discovery: String,
    pub node_type: String,
    pub file_path: String,
    pub line_start: usize,
    pub line_end: usize,
    pub content_hash: String,
    pub ast_hash: String,
    pub marker_raw: Option<String>,
    pub kinds: BTreeMap<String, ObligationEntry>,
    pub tags: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize, JsonSchema)]
pub struct ObligationEntry {
    pub check: String,  // "structural" | "advisory"
    pub status: String,
    pub hash_at_verify: Option<String>,
    pub stale_since: Option<String>,
}
```

### Writer Implementation

```rust
// crates/ast-doc/src/lockfile/writer.rs
use std::fs::{File, rename};
use std::io::Write;

pub fn write_lockfile(lockfile: &Lockfile, path: &Path) -> Result<(), LockfileError> {
    // Atomic write: temp file + rename
    let temp_path = path.with_extension("lock.json.tmp");

    let json = serde_json::to_string_pretty(lockfile)?;

    let mut file = File::create(&temp_path)?;
    file.write_all(json.as_bytes())?;
    file.sync_all()?;

    rename(&temp_path, path)?;
    Ok(())
}
```

### Acceptance Criteria

- [ ] Write lockfile with sorted keys at all levels
- [ ] Deterministic output (same input → same output)
- [ ] Atomic writes (temp file + rename)
- [ ] Read existing lockfile and deserialize
- [ ] Detect corruption (invalid JSON, schema mismatch)
- [ ] Schema version field for migrations

---

## F06: Staleness Detection

### Objective

Compare current scan results against lockfile to determine which nodes are stale, new, or removed.

### Implementation

```rust
// crates/ast-doc/src/lockfile/diff.rs

#[derive(Debug)]
pub struct ScanDiff {
    pub stale: Vec<StaleNode>,
    pub new: Vec<TrackedNode>,
    pub removed: Vec<String>,  // node paths
    pub unchanged: Vec<String>,
}

#[derive(Debug)]
pub struct StaleNode {
    pub path: String,
    pub current_hash: String,
    pub previous_hash: String,
    pub stale_kinds: Vec<String>,
}

pub fn compare(
    current: &[TrackedNode],
    lockfile: &Lockfile,
) -> ScanDiff {
    let mut stale = Vec::new();
    let mut new = Vec::new();
    let mut unchanged = Vec::new();

    let current_paths: HashSet<_> = current.iter()
        .map(|n| n.path.to_string())
        .collect();

    for node in current {
        let path = node.path.to_string();

        if let Some(entry) = lockfile.nodes.get(&path) {
            // Node exists in lockfile - check staleness
            if node.content_hash != entry.content_hash {
                stale.push(StaleNode {
                    path: path.clone(),
                    current_hash: node.content_hash.clone(),
                    previous_hash: entry.content_hash.clone(),
                    stale_kinds: find_stale_kinds(node, entry),
                });
            } else {
                unchanged.push(path);
            }
        } else {
            // Node is new
            new.push(node.clone());
        }
    }

    // Find removed nodes
    let removed: Vec<_> = lockfile.nodes.keys()
        .filter(|p| !current_paths.contains(*p))
        .filter(|p| lockfile.nodes[*p].status != "removed")
        .cloned()
        .collect();

    ScanDiff { stale, new, removed, unchanged }
}
```

### Status Transitions

```
Structural:
  scan finds check passes     → status = "present"
  scan finds check fails      → status = "missing"
  content_hash changed        → status = "stale"

Advisory:
  never reviewed              → status = "new"
  content_hash changed        → status = "stale"
  review --accept             → status = "reviewed"
  review --reject             → status = "rejected"
  code changes after reject   → status = "stale"
```

### Acceptance Criteria

- [ ] Detect stale nodes (hash mismatch)
- [ ] Detect new nodes (not in lockfile)
- [ ] Detect removed nodes (in lockfile, not in scan)
- [ ] Track which KINDs are stale per node
- [ ] Record `stale_since` timestamp on first detection

---

## Integration

```rust
// crates/ast-doc/src/lib.rs
pub fn scan_with_diff(
    config: &AstDocConfig,
    files: &[PathBuf],
) -> Result<(ScanResult, ScanDiff), Error> {
    let scan_result = scanner::scan(config, files)?;

    let lockfile = lockfile::reader::load(&config.settings.lockfile_path)
        .unwrap_or_else(|_| Lockfile::empty());

    let diff = lockfile::diff::compare(&scan_result.nodes, &lockfile);

    Ok((scan_result, diff))
}
```

---

## Deliverables

1. `lockfile/schema.rs` - Data structures with serde/schemars
2. `lockfile/reader.rs` - Lockfile deserialization
3. `lockfile/writer.rs` - Atomic lockfile writing
4. `lockfile/diff.rs` - Staleness detection
5. Unit tests for read/write round-trip
6. Test fixtures for various staleness scenarios

## Definition of Done

- [ ] Lockfile round-trip is deterministic
- [ ] Staleness detection covers all status transitions
- [ ] Atomic writes prevent corruption
- [ ] Schema validation catches version mismatches
- [ ] No clippy warnings
