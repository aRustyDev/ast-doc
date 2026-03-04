---
number: 15
title: Scopes as Indirection Layer
status: accepted
date: 2026-03-04
---

# Scopes as Indirection Layer

## Context and Problem Statement

Code markers need to reference where their documentation lives. Should markers use direct file paths or named indirection?

## Decision Drivers

* Documentation file paths may change during reorganization
* Markers should be short and readable
* Scopes can carry metadata (audience, sections)
* Consumer-side tools filter by logical grouping, not file paths

## Considered Options

* Direct file paths in markers (`owner:docs/graph-schema.md`)
* Named scopes defined in config (`scope:graph-schema`)

## Decision Outcome

Chosen option: "Named scopes defined in config", because scopes decouple code markers from doc file paths — rename once in config, not in every source file.

### Consequences

* Good, because decouples code from documentation file structure
* Good, because scopes carry metadata (audience, sections)
* Good, because scope names are short and readable in markers
* Good, because consumer tools filter by scope, not file path
* Neutral, because adds indirection (must look up config for path)

### Confirmation

ast-doc can resolve and display scope targets in its output, mitigating the indirection cost.

## More Information

Example scope definition:
```yaml
scopes:
  graph-schema:
    path: "docs/graph-schema.md"
    sections: ["chunk-node", "entity-node"]
    audience: [internal, contributors]
```

Usage in code:
```python
# @doc(tags: [scope:graph-schema chunk])
class Chunk:
    ...
```
