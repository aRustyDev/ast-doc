---
number: 18
title: Comment-to-Node Association Reliability
status: proposed
date: 2026-03-04
---

# Comment-to-Node Association Reliability

## Context and Problem Statement

How reliably does ast-grep's `follows` matcher associate `@doc()` comment markers with their adjacent code nodes across Python and Rust grammars?

## Known Edge Cases

The marker-to-node association assumes a comment immediately preceding a class/function is a sibling node in the tree-sitter CST. This may break when:

- A decorator (`@decorator`) intervenes between comment and class (Python)
- A blank line separates the comment from the code
- Multiple comments precede the node (only one is the `@doc()` marker)
- The `@doc()` comment is inside a block comment, not a line comment

## Impact

If association fails silently, markers are ignored — the node is tracked by defaults only, losing its explicit obligations and tags.

## Research Plan

1. Create test fixture set with 20+ edge cases per language
2. Run ast-grep `follows` rules against each fixture
3. Measure association success rate
4. For failures, determine if alternative matchers work
5. Document known limitations and workarounds in SPEC

## Decision Criteria

- If association success rate is >95% for Python and Rust: accept `follows` as primary mechanism with documented edge cases
- If <95%: implement custom tree-sitter traversal for marker association

## Options Under Consideration

* ast-grep `follows` matcher (current approach)
* Custom tree-sitter sibling traversal
* Hybrid: `follows` for structural checks, custom for markers
