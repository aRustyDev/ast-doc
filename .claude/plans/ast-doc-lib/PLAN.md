# Implementation Plan: ast-doc-lib

**Version:** 0.1.0
**Status:** Draft
**Last Updated:** 2026-03-04

---

## Phase Overview

The library implementation follows the Feature-Driven Development approach outlined in the Features-List.md reference document. Implementation is organized into 6 phases with clear dependencies.

| Phase | Focus | Features | Estimated Effort |
|-------|-------|----------|------------------|
| 1 | Foundation | F01, F16, F17 | 1 sprint |
| 2 | Detection | F02, F03, F04 | 1 sprint |
| 3 | Tracking | F05, F06 | 0.5 sprint |
| 4 | Structural Checks | F07, F08 | 1 sprint |
| 5 | Output & Prompts | F14 | 0.5 sprint |
| 6 | Git Integration | F16b | 0.5 sprint |

## Phase Documents

- [Phase 1: Foundation](./phase/01-foundation.md) - AST parsing, config, logging
- [Phase 2: Detection](./phase/02-detection.md) - Scan rules, markers, hashing
- [Phase 3: Tracking](./phase/03-tracking.md) - Lockfile, staleness detection
- [Phase 4: Structural Checks](./phase/04-structural-checks.md) - Python/Rust KIND checks
- [Phase 5: Output](./phase/05-output.md) - Agent prompts, JSON formatting
- [Phase 6: Git Integration](./phase/06-git-integration.md) - gix integration

## Critical Path

```
F01 (AST) ──┬──▶ F02 (Default Scan) ──┬──▶ F05 (Lockfile) ──▶ F06 (Staleness)
            │                          │
F16 (Config)┘                          └──▶ F04 (Hashing)
            │
            └──▶ F03 (Markers) ────────────▶ F07/F08 (Checks)
                                                    │
F17 (Logging) ─────────────────────────────────────┘
```

## Module Structure

See [references/Module-Structure.md](./references/Module-Structure.md) for detailed module layout.

```
crates/ast-doc/src/
├── lib.rs              # Public API re-exports
├── config/             # Configuration loading (figment)
├── parser/             # AST parsing, language support
├── scanner/            # Node discovery orchestration
├── hasher/             # Content and AST hashing
├── checks/             # Structural KIND checks
├── lockfile/           # Lockfile read/write/diff
├── git/                # Git integration (gix)
├── output/             # Output formatting
└── errors.rs           # Error types
```

## Dependencies

Core dependencies for the library:

| Crate | Purpose | Version |
|-------|---------|---------|
| `ast-grep-core` | AST pattern matching | TBD |
| `figment` | Layered configuration | 0.10.x |
| `serde` | Serialization | 1.x |
| `schemars` | JSON Schema generation | 0.8.x |
| `sha2` | Content hashing | 0.10.x |
| `gix` | Git integration | TBD |
| `tracing` | Structured logging | 0.1.x |
| `thiserror` | Error types | 1.x |

## Risk Mitigations

| Risk | Mitigation |
|------|------------|
| ast-grep API instability | Pin version, abstract behind traits |
| Comment-to-node association failures | Extensive test fixtures per language |
| Performance at scale | Benchmark early, parallelize if needed |
| Lockfile merge conflicts | One-per-line format, sorted keys |

## Definition of Done

- [ ] All phases implemented with tests
- [ ] Public API documented with rustdoc
- [ ] Integration tests cover Python and Rust codebases
- [ ] Performance benchmark passes (<5s for 50K LOC)
- [ ] JSON Schema generated for config and lockfile
