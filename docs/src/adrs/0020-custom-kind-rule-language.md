---
number: 20
title: Custom KIND Rule Language
status: proposed
date: 2026-03-04
---

# Custom KIND Rule Language

## Context and Problem Statement

Built-in KINDs (DOCSTRING, DOCTEST, TYPECHECK) have hardcoded ast-grep rules. How should users define structural checks for custom KINDs?

## Options Under Consideration

### Option 1: ast-grep YAML rules in config

Users write ast-grep rule YAML directly in `kinds.<NAME>.rules.<language>` config section.

* Good, because powerful and flexible
* Bad, because requires understanding ast-grep rule syntax

### Option 2: Simplified check DSL

Higher-level language (e.g., `has_child: docstring`, `matches_regex: "TODO"`) that compiles to ast-grep rules.

* Good, because more accessible
* Bad, because less flexible

### Option 3: External rule files

Users provide `.yml` rule files that ast-doc loads.

* Good, because keeps config file cleaner
* Neutral, because same complexity as Option 1

## Research Plan

1. Identify 5 realistic custom KINDs (e.g., `HAS_TESTS`, `HAS_LOGGING`, `NO_UNWRAP`)
2. Express each as ast-grep YAML rule — evaluate complexity
3. Determine if simplified DSL could cover 80% of use cases
4. Prototype Option 1 and test with 5 custom KINDs
5. Gather feedback on usability

## Decision Criteria

If ast-grep YAML rules are understandable by developers who haven't used ast-grep before (with documentation), use Option 1. Otherwise, implement Option 2 as a layer on top.

## Consequences

Deferred to post-v0.1 pending research.
