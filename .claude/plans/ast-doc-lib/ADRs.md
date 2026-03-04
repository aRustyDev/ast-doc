# ADRs: ast-doc

**Date:** 2026-03-03

This document catalogues architectural decisions made during the design of ast-doc, and identifies unresolved decisions that require further research.

---

## Decided ADRs

### ADR-A01: Rust as Implementation Language

**Status:** Decided
**Decision:** Implement ast-doc in Rust.

**Context:** The tool needs to be fast (scan 50K LOC in <5 seconds), distribute as a single binary (no runtime dependencies), and integrate with tree-sitter natively. Python would be viable but adds a runtime dependency and is slower for AST traversal at scale.

**Rationale:**
- tree-sitter and ast-grep-core have first-class Rust APIs
- Single binary distribution simplifies installation and CI integration
- Performance for large codebases is important — AST parsing + hashing is CPU-bound
- ratatui (TUI) and gix (git) are mature Rust libraries
- Rust's type system helps enforce the lockfile schema and config validation at compile time

**Consequences:** Higher development cost than Python. Contributors must know Rust. Mitigated by clear module boundaries and the fact that the tool is not extremely complex.

---

### ADR-A02: ast-grep-core over Raw tree-sitter

**Status:** Decided
**Decision:** Use `ast-grep-core` as the primary AST query interface rather than raw `tree-sitter` bindings.

**Context:** Both options provide access to tree-sitter CSTs. ast-grep-core adds a pattern matching DSL (rules in YAML/code) on top of tree-sitter.

**Rationale:**
- ast-grep's rule system (`kind`, `follows`, `has`, `inside`, `regex`) maps directly to the matching we need (find comments that precede classes, check if a function has a docstring child)
- Rules can be defined in YAML config files, making them user-extensible without recompilation
- ast-grep handles the tree-sitter language grammar loading, reducing boilerplate
- The `SgNode` API provides convenient methods for node text extraction, sibling traversal, etc.

**Consequences:** Dependency on ast-grep-core's API stability. The crate is actively maintained but the API is still evolving. Pin to a specific version and abstract behind internal traits to insulate from API changes.

**Research context for future ADRs:** Evaluate whether `ast-grep-core`'s `follows` matcher reliably associates comments with code nodes across Python and Rust grammars. If edge cases are too frequent, consider a hybrid approach where marker association uses custom tree-sitter traversal while structural checks use ast-grep rules.

---

### ADR-A03: Figment for Configuration

**Status:** Decided
**Decision:** Use `figment` for layered configuration loading.

**Context:** Configuration comes from multiple sources (YAML file, TOML file, pyproject.toml subsection, Cargo.toml subsection, environment variables, CLI flags) and must be merged with clear priority ordering.

**Rationale:**
- figment is designed exactly for this: composable providers with priority ordering
- Native support for YAML, TOML, JSON, and environment variable providers
- Supports extracting subsections from larger files (necessary for pyproject.toml and Cargo.toml)
- Integrates with serde for typed deserialization
- Battle-tested in the Rocket web framework

**Consequences:** figment's error messages can be opaque for complex merge scenarios. Mitigation: wrap figment errors with context about which provider caused the issue.

---

### ADR-A04: Two-Hash Strategy (Content + AST)

**Status:** Decided
**Decision:** Compute both a content hash (raw text) and an AST hash (structural) per tracked node.

**Context:** Staleness detection needs to answer "did the code change?" But there are degrees of change: formatting-only changes (ran a formatter) vs. structural changes (added a parameter) vs. content changes (changed a string literal).

**Rationale:**
- Content hash is the primary staleness signal — any change triggers review
- AST hash distinguishes formatting changes from structural changes, which consumers can use for triage ("this is probably just a format change" vs. "the function signature changed")
- Computing both is cheap (one extra tree walk per node, sub-millisecond)

**Consequences:** Two hashes per node increases lockfile size by ~30%. Acceptable given the overall lockfile sizes (see Lock-API.md estimates).

**Open question:** Should the `@doc()` marker comment be included in or excluded from the content hash? Currently excluded (changes to the marker itself should not trigger code staleness). This means renaming a scope tag does not make the code "stale" from the lockfile's perspective — only changing the documented code does.

---

### ADR-A05: Difftastic as External Binary

**Status:** Decided
**Decision:** Invoke difftastic as a subprocess rather than linking as a library.

**Context:** Difftastic provides structural diffs that are superior to unified diffs for code review. However, difftastic is distributed as a standalone binary and does not publish a stable library API.

**Rationale:**
- Difftastic's internal API is not designed for library use and is not semver-stable
- Subprocess invocation is simple and reliable
- The diff display is only used in the interactive `review` command, not in the hot path
- Fallback to unified diff (via `similar` crate) when difftastic is not installed

**Consequences:** Users must install difftastic separately. The `ast-doc init` output should suggest installing difftastic. The `review` command should detect its absence and degrade gracefully with a message.

**Research hint:** Monitor the difftastic repository for any movement toward a library API. If one emerges, evaluate switching from subprocess to library for better integration (capture parsed diff structure, not just terminal output).

---

### ADR-A06: Lockfile Committed to Git

**Status:** Decided
**Decision:** The lockfile is committed to version control, not treated as a build artifact.

**Context:** The lockfile records review decisions (`reviewed`, `rejected`) that are team-shared state. If the lockfile were gitignored, these decisions would be lost and every CI run would start fresh.

**Rationale:**
- `review --accept` and `review --reject` are team decisions that must persist
- CI should be able to diff the lockfile against the current code state without running a full scan
- The one-per-line, sorted-keys format minimizes merge conflicts
- `.gitattributes merge=union` provides a reasonable default merge strategy

**Consequences:** Merge conflicts are possible when multiple developers change documented code simultaneously. Mitigation: `ast-doc scan --update` after merge normalizes the lockfile. A custom merge driver could be provided in v0.2.

---

### ADR-A07: Inline Markers Extend, Don't Replace

**Status:** Decided
**Decision:** Inline `@doc(...)` markers extend the default KIND obligations; they do not replace them.

**Context:** If a node matches default scan rules (e.g., public class → DOCSTRING obligation) and also has an inline marker (e.g., `@doc(kinds: [EXAMPLE])`), what are its total obligations?

**Rationale:**
- Extension (union) is safer: you can never accidentally remove the default DOCSTRING obligation by adding an inline marker
- The mental model is "markers add more requirements, never fewer"
- To opt out entirely, use `@doc(ignore)` — an explicit, visible action
- Override semantics would require a negation syntax (`kinds: [!DOCSTRING]`) which adds complexity for marginal benefit

**Consequences:** There is no way to have a node with a custom marker but without the default DOCSTRING obligation (other than `@doc(ignore)` which removes all obligations). If a user wants EXAMPLE without DOCSTRING, they must either set `discovery_mode: explicit-only` or remove the node from default scan rules via `exclude_names`.

**Open question:** Should a future version support explicit override syntax? The `kinds: [=EXAMPLE]` (replace) or `kinds: [-DOCSTRING EXAMPLE]` (remove + add) patterns are plausible but add parser complexity. Defer until there's user demand.

---

### ADR-A08: Scopes as Indirection Layer

**Status:** Decided
**Decision:** Documentation routing targets are named scopes defined in config, not direct file paths in markers.

**Context:** Code markers need to reference where their documentation lives. Direct file paths (`owner:docs/graph-schema.md`) couple code to doc structure. If docs are reorganized, every marker must be updated.

**Rationale:**
- Scopes decouple code markers from doc file paths — rename once in config, not in every source file
- Scopes carry metadata (audience, sections) that raw paths don't
- Scope names are short and readable in inline markers (`scope:graph-schema` vs `owner:docs/graph-schema.md#chunk-node`)
- Consumer-side tools filter by scope, not by file path — this abstraction is what they need

**Consequences:** Adds indirection — you must look up the config to know where `scope:graph-schema` points. Mitigated by `ast-doc` being able to resolve and display scope targets in its output.

---

### ADR-A09: ratatui for TUI

**Status:** Decided
**Decision:** Use ratatui for the interactive `review` command TUI.

**Context:** The `review` command needs to display: node metadata, diff output, and action prompts. This could be done with plain terminal output or a TUI framework.

**Rationale:**
- The review workflow involves displaying potentially long diffs alongside metadata — a structured layout (panels, scrolling) is significantly better than linear terminal output
- ratatui is the de facto Rust TUI framework, actively maintained, with good documentation
- The TUI is confined to one command (`review`) — it does not affect the rest of the tool's architecture
- Non-interactive alternatives (`--accept-all`, `--reject-all`) exist for CI/scripting

**Consequences:** ratatui adds a dependency and development complexity for the review command. The TUI must handle terminal resize, color capability detection, and graceful exit on Ctrl-C.

---

### ADR-A10: Explore docopt for CLI Parsing

**Status:** Decided (to explore; clap as fallback)
**Decision:** Evaluate the `docopt` crate for CLI argument parsing. Fall back to `clap` if docopt is insufficient.

**Context:** docopt generates parsers from usage strings, which is elegant and self-documenting. clap uses derive macros or builder patterns, which are more flexible but more verbose.

**Rationale for exploring docopt:**
- docopt usage strings double as help text — single source of truth
- The CLI interface is relatively simple (4 subcommands, each with a handful of flags)
- docopt's philosophy of "the help text IS the spec" aligns with ast-doc's documentation-centric design

**Rationale for clap fallback:**
- docopt's Rust crate is less actively maintained than clap
- docopt has limited support for shell completions, which clap provides out of the box
- Complex subcommand nesting or mutually exclusive flag groups may be awkward in docopt

**Decision criteria:** If docopt handles the full CLI spec from CLI-Behaviour.md without workarounds, use it. If subcommand parsing, shell completions, or flag validation requires hacks, use clap.

**Research plan:** Implement the CLI spec from CLI-Behaviour.md in both docopt and clap. Compare: code size, error message quality, shell completion support, ease of adding new subcommands. Decide based on this comparison.

---

## Unresolved ADRs

### ADR-U01: Comment-to-Node Association Reliability

**Status:** Unresolved — requires empirical testing
**Question:** How reliably does ast-grep's `follows` matcher associate `@doc()` comment markers with their adjacent code nodes across Python and Rust grammars?

**Context:** The marker-to-node association assumes that a comment immediately preceding a class/function definition is a sibling node in the tree-sitter CST. This is true in many cases but may break when:
- A decorator (`@decorator`) intervenes between the comment and the class (Python)
- A blank line separates the comment from the code
- Multiple comments precede the node (only one is the `@doc()` marker)
- The `@doc()` comment is inside a block comment, not a line comment

**Impact:** If association fails silently, markers are ignored — the node is tracked by defaults only, losing its explicit obligations and tags.

**Research plan:**
1. Create a test fixture set with 20+ edge cases per language (decorators, blank lines, multiple comments, block comments, nested classes, trait impls)
2. Run ast-grep `follows` rules against each fixture
3. Measure association success rate
4. For failure cases, determine if alternative matchers (`inside`, custom traversal) work
5. Document known limitations and workarounds in the SPEC

**Decision criteria:** If association success rate is >95% for both Python and Rust, accept `follows` as the primary mechanism with documented edge cases. If <95%, implement a custom tree-sitter traversal for marker association (more code, but more reliable).

---

### ADR-U02: Lockfile Merge Driver

**Status:** Unresolved — defer to v0.2
**Question:** Should ast-doc provide a custom git merge driver for the lockfile?

**Context:** The `.gitattributes merge=union` strategy works for most cases but can produce duplicate entries when both sides of a merge modify the same node's entry. `ast-doc scan --update` post-merge cleans this up, but it requires developers to remember the extra step.

**Research plan:**
1. Simulate 10 realistic merge scenarios (both sides add nodes, both modify same node, one removes while other modifies)
2. Measure how often `merge=union` produces valid JSON
3. Measure how often `ast-doc scan --update` correctly resolves post-union state
4. If union + scan is insufficient, prototype a custom merge driver that does JSON-aware merging
5. Evaluate the complexity and maintenance cost of the custom driver

**Decision criteria:** If union + scan resolves >95% of merge scenarios correctly, defer the custom driver to v0.2 or later. If <95%, implement for v0.1.

---

### ADR-U03: Custom KIND Rule Language

**Status:** Unresolved — defer to post-v0.1
**Question:** How should users define structural checks for custom KINDs?

**Context:** Built-in KINDs (DOCSTRING, DOCTEST, TYPECHECK) have hardcoded ast-grep rules. Users defining custom KINDs need a way to express their structural checks.

**Options:**
1. **ast-grep YAML rules in config:** Users write ast-grep rule YAML directly in the `kinds.<NAME>.rules.<language>` config section. Powerful but requires understanding ast-grep's rule syntax.
2. **Simplified check DSL:** A higher-level language (e.g., `has_child: docstring`, `matches_regex: "TODO"`) that compiles to ast-grep rules. More accessible but less flexible.
3. **External rule files:** Users provide `.yml` rule files that ast-doc loads. Same as option 1 but keeps config file cleaner.

**Research plan:**
1. Identify 5 realistic custom KINDs users might define (e.g., `HAS_TESTS`, `HAS_LOGGING`, `NO_UNWRAP`)
2. Express each as an ast-grep YAML rule — evaluate complexity and readability
3. Determine if a simplified DSL could cover 80% of use cases
4. Prototype option 1 (ast-grep YAML in config) and test with the 5 custom KINDs
5. Gather feedback on usability

**Decision criteria:** If ast-grep YAML rules are understandable by developers who haven't used ast-grep before (with documentation), use option 1. If they require too much ast-grep expertise, implement option 2 as a layer on top.

---

### ADR-U04: Performance at Scale (>100K LOC)

**Status:** Unresolved — requires benchmarking
**Question:** Does the scan pipeline meet the <5 second target for codebases larger than 50K LOC?

**Context:** The scan pipeline: walk files → parse ASTs → run rules → compute hashes → load lockfile → diff → report. Each step has different scaling characteristics. tree-sitter parsing is fast, but ast-grep rule matching against large CSTs may have non-obvious performance cliffs.

**Research plan:**
1. Create synthetic test corpora at 10K, 50K, 100K, and 500K LOC (Python and Rust)
2. Benchmark each pipeline stage independently
3. Profile with `perf` / `flamegraph` to identify bottlenecks
4. Test with varying numbers of tracked nodes (100, 1000, 5000)
5. Evaluate parallelization: file-level parallelism with rayon for parsing + hashing

**Decision criteria:** If scan completes in <5s at 50K LOC and <30s at 500K LOC on a modern developer machine, the architecture is sufficient. If bottlenecks are identified, evaluate: (a) file-level parallelism, (b) incremental scanning (only re-parse changed files using git status), (c) caching parsed ASTs.

---

### ADR-U05: Incremental Scanning

**Status:** Unresolved — defer to v0.2
**Question:** Should ast-doc support incremental scanning (only re-scan files that changed since the last scan)?

**Context:** For large codebases, scanning every file on every invocation is wasteful if most files haven't changed. Git provides the information needed to determine which files changed.

**Options:**
1. **Full scan every time:** Simple, no state beyond the lockfile. Acceptable if performance is within budget.
2. **Git-status-based incremental:** Only re-scan files that `gix` reports as modified/added. Fall back to full scan if git is unavailable.
3. **File mtime-based incremental:** Check file modification times against lockfile `generated_at`. Unreliable (mtime can be reset by `git checkout`).
4. **Content-addressable cache:** Store per-file parse results in a cache directory, keyed by file content hash. Avoids re-parsing unchanged files even after git operations.

**Research plan:**
1. Benchmark full scan on a 100K LOC codebase — if it's <5s, incremental scanning is unnecessary for v0.1
2. If full scan is too slow, prototype option 2 (git-status-based) and measure speedup
3. Evaluate option 4 for correctness (cache invalidation is the hard part)

**Decision criteria:** Implement incremental scanning only if full scan exceeds the performance target. Git-status-based (option 2) is the simplest correct approach.

---

### ADR-U06: Language Plugin System

**Status:** Unresolved — future consideration
**Question:** How should new languages be added to ast-doc beyond the initial Python and Rust support?

**Context:** ast-doc's value proposition includes language-agnosticism. Adding a new language currently requires: (a) a tree-sitter grammar, (b) ast-grep rules for default scan, (c) structural check rules for each KIND, (d) comment syntax definition. This is all configuration, not code changes — except for the `LanguageParser` trait implementation.

**Options:**
1. **Config-only:** All language definitions live in config YAML. No Rust code changes needed. Requires the config schema to be expressive enough to define visibility rules, comment syntax, and structural checks.
2. **Plugin crate:** Each language is a separate Rust crate that implements the `LanguageParser` trait. Loaded at compile time (features) or runtime (dynamic libraries).
3. **WASM plugins:** Language definitions as WASM modules. Maximum flexibility but high implementation cost.

**Research plan:**
1. Attempt to add TypeScript support using config-only (option 1)
2. Identify which parts require code changes vs. config changes
3. If config-only is >80% sufficient, defer plugins to a future version
4. If code changes are needed for each language, design the plugin trait interface

**Decision criteria:** If TypeScript can be fully supported via config-only (with the existing `LanguageParser` trait defaults handling the Rust-side), config-only is the path for v0.1. Plugin architecture is deferred until 3+ community-requested languages can't be expressed in config.

---

### ADR-U07: OpenTelemetry Span Design

**Status:** Unresolved — low priority
**Question:** What attributes and span structure should ast-doc export for observability?

**Context:** ast-doc optionally exports tracing spans via OpenTelemetry. The span design determines what teams can visualize in their observability platform (documentation health over time, scan duration trends, stale node counts).

**Research plan:**
1. Define 3 user stories for observability (e.g., "as a team lead, I want to see a dashboard of documentation health over time")
2. Map user stories to span attributes (e.g., `ast_doc.scan.stale_count`, `ast_doc.scan.duration_ms`)
3. Prototype a Grafana dashboard consuming these spans
4. Evaluate whether spans-only is sufficient or if metrics (counters, gauges) should also be exported

**Decision criteria:** Ship with minimal span attributes (command name, duration, node counts, stale counts) in v0.1. Expand based on user feedback.

---

## ADR Index

| ID | Title | Status | Impact |
|----|-------|--------|--------|
| A01 | Rust as implementation language | Decided | Foundational |
| A02 | ast-grep-core over raw tree-sitter | Decided | Core architecture |
| A03 | Figment for configuration | Decided | Config layer |
| A04 | Two-hash strategy | Decided | Tracking layer |
| A05 | Difftastic as external binary | Decided | UX (review command) |
| A06 | Lockfile committed to git | Decided | Workflow |
| A07 | Inline markers extend, don't replace | Decided | Marker semantics |
| A08 | Scopes as indirection layer | Decided | Config / routing |
| A09 | ratatui for TUI | Decided | UX (review command) |
| A10 | Explore docopt for CLI | Decided (to explore) | CLI |
| U01 | Comment-to-node association reliability | Unresolved | Core risk |
| U02 | Lockfile merge driver | Unresolved (defer v0.2) | Workflow |
| U03 | Custom KIND rule language | Unresolved (defer post-v0.1) | Extensibility |
| U04 | Performance at scale | Unresolved (benchmark needed) | Performance |
| U05 | Incremental scanning | Unresolved (defer v0.2) | Performance |
| U06 | Language plugin system | Unresolved (future) | Extensibility |
| U07 | OpenTelemetry span design | Unresolved (low priority) | Observability |
