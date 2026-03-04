# Architecture Decision Records

This directory contains Architecture Decision Records (ADRs) for the ast-doc project.

ADRs are short documents that capture important architectural decisions made during the project, along with their context and consequences.

## Index

* [1. Record architecture decisions](0001-record-architecture-decisions.md)
* [2. Use justfile as Command Runner](0002-use-justfile-as-command-runner.md)
* [3. Testing Strategies](0003-testing-strategies.md)
* [4. Development Patterns](0004-development-patterns.md)
* [5. Prefer Crawl4AI over FireCrawl](0005-prefer-crawl4ai-over-firecrawl.md)
* [6. Use Beads for Issue Tracking](0006-use-beads-for-issue-tracking.md)
* [7. Planning Workflow](0007-planning-workflow.md)

## Creating New ADRs

```bash
adrs new --format madr "Your Decision Title" -C docs/src/adrs
```

## ADR Status

* **Proposed**: Under discussion
* **Accepted**: Decision made and in effect
* **Deprecated**: No longer applies
* **Superseded**: Replaced by another ADR
