---
number: 11
title: Two-Hash Strategy for Staleness Detection
status: accepted
date: 2026-03-04
---

# Two-Hash Strategy for Staleness Detection

## Context and Problem Statement

Staleness detection needs to answer "did the code change?" But there are degrees of change: formatting-only changes vs. structural changes vs. content changes. How do we distinguish between these?

## Decision Drivers

* Need primary staleness signal that catches any change
* Want to distinguish formatting changes from structural changes
* Computing hashes must be cheap (sub-millisecond per node)
* Lockfile size should remain manageable

## Considered Options

* Content hash only
* AST hash only
* Both content hash and AST hash

## Decision Outcome

Chosen option: "Both content hash and AST hash", because content hash provides the primary staleness signal while AST hash enables triage ("probably just formatting" vs "signature changed").

### Consequences

* Good, because content hash catches any change
* Good, because AST hash distinguishes formatting from structural changes
* Good, because computing both is cheap (one extra tree walk, sub-millisecond)
* Neutral, because two hashes increases lockfile size by ~30%
* Neutral, because consumers must understand both hash semantics

### Confirmation

Acceptable given overall lockfile sizes (see Lock-API.md estimates).

## More Information

Open question: The `@doc()` marker comment is currently **excluded** from the content hash. This means editing the marker itself does not trigger code staleness — only changing the documented code does.
