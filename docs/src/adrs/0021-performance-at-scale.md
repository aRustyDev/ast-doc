---
number: 21
title: Performance at Scale
status: proposed
date: 2026-03-04
---

# Performance at Scale

## Context and Problem Statement

Does the scan pipeline meet the <5 second target for codebases larger than 50K LOC? The pipeline involves: walk files → parse ASTs → run rules → compute hashes → load lockfile → diff → report.

## Performance Targets

| Codebase Size | Target Time |
|---------------|-------------|
| 50K LOC | <5 seconds |
| 100K LOC | <15 seconds |
| 500K LOC | <30 seconds |

## Research Plan

1. Create synthetic test corpora at 10K, 50K, 100K, and 500K LOC
2. Benchmark each pipeline stage independently
3. Profile with `perf` / `flamegraph` to identify bottlenecks
4. Test with varying tracked node counts (100, 1000, 5000)
5. Evaluate parallelization: file-level parallelism with rayon

## Decision Criteria

If scan completes within targets on a modern developer machine, the architecture is sufficient. If bottlenecks are identified, evaluate:

* File-level parallelism with rayon
* Incremental scanning (only re-parse changed files)
* Caching parsed ASTs

## Options Under Consideration

* Serial processing (current baseline)
* Parallel file processing with rayon
* Incremental scanning with git status
* AST cache with content-addressable storage

## Consequences

Requires benchmarking before decision. Parallelization is likely needed for 100K+ LOC.
