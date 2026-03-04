---
number: 22
title: Incremental Scanning
status: proposed
date: 2026-03-04
---

# Incremental Scanning

## Context and Problem Statement

For large codebases, scanning every file on every invocation is wasteful if most files haven't changed. Should ast-doc support incremental scanning?

## Options Under Consideration

### Option 1: Full scan every time

* Good, because simple, no state beyond lockfile
* Bad, because wasteful for large codebases

### Option 2: Git-status-based incremental

Only re-scan files that `gix` reports as modified/added. Fall back to full scan if git unavailable.

* Good, because leverages existing git state
* Good, because correct (git tracks real changes)
* Neutral, because requires git integration

### Option 3: File mtime-based incremental

Check file modification times against lockfile `generated_at`.

* Bad, because unreliable (mtime reset by `git checkout`)

### Option 4: Content-addressable cache

Store per-file parse results in cache directory, keyed by file content hash.

* Good, because avoids re-parsing even after git operations
* Bad, because cache invalidation is complex

## Research Plan

1. Benchmark full scan on 100K LOC codebase
2. If <5s, incremental scanning unnecessary for v0.1
3. If too slow, prototype Option 2 and measure speedup
4. Evaluate Option 4 for correctness

## Decision Criteria

Implement incremental scanning only if full scan exceeds performance target. Git-status-based (Option 2) is simplest correct approach.

## Consequences

Deferred to v0.2 pending performance benchmarks.
