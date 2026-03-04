---
number: 19
title: Lockfile Merge Driver
status: proposed
date: 2026-03-04
---

# Lockfile Merge Driver

## Context and Problem Statement

The `.gitattributes merge=union` strategy works for most cases but can produce duplicate entries when both sides of a merge modify the same node's entry. Should ast-doc provide a custom git merge driver?

## Current Approach

`ast-doc scan --update` post-merge cleans up duplicates, but requires developers to remember the extra step.

## Research Plan

1. Simulate 10 realistic merge scenarios
2. Measure how often `merge=union` produces valid JSON
3. Measure how often `ast-doc scan --update` correctly resolves post-union state
4. If insufficient, prototype custom JSON-aware merge driver
5. Evaluate complexity and maintenance cost

## Decision Criteria

- If union + scan resolves >95% of merge scenarios: defer custom driver to v0.2+
- If <95%: implement custom driver for v0.1

## Options Under Consideration

* `merge=union` + post-merge `scan --update` (current)
* Custom JSON-aware merge driver
* JSON patch-based merging

## Consequences

Deferred to v0.2 pending research results.
