# Architecture Decision Records

This directory contains Architecture Decision Records (ADRs) for the ast-doc project.

ADRs are short documents that capture important architectural decisions made during the project, along with their context and consequences.

## Index

### Project Infrastructure (1-7)

* [1. Record architecture decisions](0001-record-architecture-decisions.md)
* [2. Use justfile as Command Runner](0002-use-justfile-as-command-runner.md)
* [3. Testing Strategies](0003-testing-strategies.md)
* [4. Development Patterns](0004-development-patterns.md)
* [5. Prefer Crawl4AI over FireCrawl](0005-prefer-crawl4ai-over-firecrawl.md)
* [6. Use Beads for Issue Tracking](0006-use-beads-for-issue-tracking.md)
* [7. Planning Workflow](0007-planning-workflow.md)

### Core Architecture - Accepted (8-16)

* [8. Rust as Implementation Language](0008-rust-as-implementation-language.md)
* [9. Use ast-grep-core over Raw tree-sitter](0009-use-ast-grep-core-over-raw-tree-sitter.md)
* [10. Use Figment for Configuration](0010-use-figment-for-configuration.md)
* [11. Two-Hash Strategy for Staleness Detection](0011-two-hash-strategy-for-staleness-detection.md)
* [12. Difftastic as External Binary](0012-difftastic-as-external-binary.md)
* [13. Lockfile Committed to Git](0013-lockfile-committed-to-git.md)
* [14. Inline Markers Extend Default Obligations](0014-inline-markers-extend-default-obligations.md)
* [15. Scopes as Indirection Layer](0015-scopes-as-indirection-layer.md)
* [16. Use ratatui for TUI](0016-use-ratatui-for-tui.md)

### Proposed / Under Research (17-24)

* [17. Evaluate docopt vs clap for CLI Parsing](0017-evaluate-docopt-vs-clap-for-cli-parsing.md)
* [18. Comment-to-Node Association Reliability](0018-comment-to-node-association-reliability.md)
* [19. Lockfile Merge Driver](0019-lockfile-merge-driver.md)
* [20. Custom KIND Rule Language](0020-custom-kind-rule-language.md)
* [21. Performance at Scale](0021-performance-at-scale.md)
* [22. Incremental Scanning](0022-incremental-scanning.md)
* [23. Language Plugin System](0023-language-plugin-system.md)
* [24. OpenTelemetry Span Design](0024-opentelemetry-span-design.md)

## Creating New ADRs

```bash
adrs new --format madr "Your Decision Title" -C docs/src/adrs
```

## ADR Status

* **Proposed**: Under discussion or requires research
* **Accepted**: Decision made and in effect
* **Deprecated**: No longer applies
* **Superseded**: Replaced by another ADR
