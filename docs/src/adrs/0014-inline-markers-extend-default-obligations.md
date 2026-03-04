---
number: 14
title: Inline Markers Extend Default Obligations
status: accepted
date: 2026-03-04
---

# Inline Markers Extend Default Obligations

## Context and Problem Statement

If a node matches default scan rules (e.g., public class → DOCSTRING obligation) and also has an inline marker (e.g., `@doc(kinds: [EXAMPLE])`), what are its total obligations? Should the marker replace or extend the defaults?

## Decision Drivers

* Safety: avoid accidentally removing default obligations
* Simple mental model for users
* Explicit opt-out should be visible
* Avoid complex negation syntax

## Considered Options

* Markers extend (union) default obligations
* Markers replace default obligations
* Support both via syntax

## Decision Outcome

Chosen option: "Markers extend (union) default obligations", because you can never accidentally remove the default DOCSTRING obligation by adding an inline marker. The mental model is "markers add more requirements, never fewer."

### Consequences

* Good, because safer — can't accidentally remove defaults
* Good, because simple mental model
* Good, because `@doc(ignore)` provides explicit, visible opt-out
* Neutral, because no way to have custom marker without defaults (except ignore)
* Bad, because override syntax would require complex negation patterns

### Confirmation

If a user wants EXAMPLE without DOCSTRING, they must either:
- Set `discovery_mode: explicit-only` in config
- Remove the node from default scan rules via `exclude_names`

## More Information

Open question: Should a future version support explicit override syntax? Patterns like `kinds: [=EXAMPLE]` (replace) or `kinds: [-DOCSTRING EXAMPLE]` (remove + add) are plausible but add parser complexity. Defer until user demand.
