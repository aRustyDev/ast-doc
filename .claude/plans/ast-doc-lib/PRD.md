# PRD: ast-doc

**Version:** 0.1.0-draft
**Date:** 2026-03-03
**Status:** Draft

---

## Problem Statement

Documentation rot is one of the most common and insidious problems in software projects. Code changes, but the comments, docstrings, examples, and external documentation that describe it do not get updated. The result is documentation that is actively misleading — worse than no documentation at all.

Existing tools address narrow slices of this problem: linters check that docstrings exist, CI checks that doctests pass, and doc generators produce API references. But no tool connects code changes to documentation obligations in a structured, language-agnostic way that both humans and AI agents can act on.

## Product Vision

`ast-doc` is a language-agnostic documentation obligation tracker that uses AST-level analysis to detect when code changes make documentation potentially stale, and emits structured, actionable signals for humans, CI systems, and AI coding agents.

It does **not** generate documentation. It tracks whether documentation obligations are met, detects when code changes invalidate prior verification, and provides structured output that downstream tools (mdbook backends, CI pipelines, Claude Code hooks, editor plugins) can consume.

## Target Users

**Primary: Individual developers and small teams** who maintain codebases with documentation requirements (open source projects, internal tools with onboarding docs, course material pipelines).

**Secondary: AI coding agents** (Claude Code, Cursor, Copilot Workspace) that modify code and need structured signals about documentation obligations they may have introduced or invalidated.

**Tertiary: Documentation platform maintainers** (mdbook, Sphinx, Docusaurus plugin authors) who want to integrate staleness detection into their build pipelines.

## Core Value Proposition

1. **Code is the source of truth.** Documentation obligations are defined at or near the code they describe, tracked via AST analysis, not string matching.
2. **Staleness is detected, not guessed.** Content hashing at the AST node level means formatting changes don't trigger false positives; substantive changes don't go unnoticed.
3. **Language-agnostic by design.** tree-sitter grammars provide the AST; ast-grep rules provide the pattern matching. Adding a new language means adding rules, not rewriting the tool.
4. **Agent-friendly output.** The lockfile and CLI output are structured (JSON) with templated prompts, so AI agents receive actionable instructions, not vague warnings.
5. **Two-lockfile bridge.** The code-side lockfile (`ast-doc.lock.json`) is the authority. Consumer-side lockfiles (e.g., `mdbook.lock.json`) diff against it to detect when external docs need updating.

## Scope

### In Scope (v0.1)

- Default scanning of public API surfaces (Python, Rust)
- Inline marker syntax (`@doc(...)`) for explicit obligation declaration
- Config file (`ast-doc.yaml` or `[tools.ast-doc]` in pyproject.toml / Cargo.toml) for marker definitions, scopes, kind rules, and prompt templates
- Lockfile generation and diffing (`ast-doc.lock.json`)
- CLI commands: `init`, `scan`, `review`, `export`
- Structural checks for DOCSTRING (Python, Rust)
- Advisory checks for EXAMPLE, DOCTEST, TYPECHECK
- Difftastic-based diff display in `review` command
- TUI via ratatui for `review` interactive mode
- JSON output for CI and agent consumption
- Claude Code hook integration (warning-only)

### In Scope (v0.2+)

- Additional languages (TypeScript, Go, Java)
- mdbook backend plugin
- `ast-doc merge` command for config consolidation
- Editor LSP integration (diagnostics for stale markers)
- Custom KIND definitions with user-supplied ast-grep rules
- OpenTelemetry export for documentation health metrics

### Out of Scope

- Documentation generation (use Sphinx, rustdoc, mkdocs for that)
- Spell checking or prose quality analysis
- Runtime doctest execution (ast-doc detects presence, not correctness)
- Git blame / authorship tracking (use git for that)

## Success Metrics

- **Adoption:** >50 GitHub stars within 3 months of public release
- **Accuracy:** <5% false positive rate on staleness detection across test corpora
- **Performance:** Full scan of a 50K LOC codebase completes in <5 seconds
- **Agent integration:** Claude Code hook successfully flags stale documentation in >90% of cases where code changes affect documented sections

## Risks

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| tree-sitter grammar inconsistencies across languages cause comment association failures | Medium | High | Extensive rule testing per language; document known grammar quirks |
| Developers blanket `@doc(ignore)` to suppress warnings | Medium | Medium | Make default rules conservative; provide `review --reject` to suppress without ignoring |
| Lockfile merge conflicts in team workflows | High | Low | One-entry-per-line format; sorted keys; document merge strategy |
| Difftastic as external binary causes distribution complexity | Medium | Medium | Make difftastic optional; fall back to unified diff |
| ast-grep Rust crate API instability | Low | High | Pin to specific version; abstract behind internal trait |

## Dependencies

| Dependency | Role | Risk Level |
|------------|------|------------|
| `ast-grep-core` | AST pattern matching engine | Low (active, well-maintained) |
| `tree-sitter` + language grammars | AST parsing | Low (industry standard) |
| `figment` | Layered configuration (YAML, TOML, env, pyproject.toml) | Low |
| `serde` / `schemars` | Serialization + JSON Schema generation | Low |
| `ratatui` | TUI for review command | Low |
| `gix` | Git integration (commit hashes, staged file detection) | Medium (large dependency) |
| `difftastic` | Structural diff display | Medium (external binary, not a library) |
| `tracing` + `opentelemetry` | Structured logging and observability | Low |
| `dirs` | Platform-appropriate config/cache directories | Low |

## References

- See SPEC.md for technical specification
- See CLI-Behaviour.md for command interface design
- See Config-API.md for configuration format
- See Lock-API.md for lockfile format
- See Features-List.md for development ordering
- See ADRs.md for architectural decisions
