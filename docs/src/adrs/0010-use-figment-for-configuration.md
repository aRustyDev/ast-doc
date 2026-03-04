---
number: 10
title: Use Figment for Configuration
status: accepted
date: 2026-03-04
---

# Use Figment for Configuration

## Context and Problem Statement

Configuration comes from multiple sources (YAML file, TOML file, pyproject.toml subsection, Cargo.toml subsection, environment variables, CLI flags) and must be merged with clear priority ordering. What library handles this best?

## Decision Drivers

* Composable providers with priority ordering
* Support for YAML, TOML, JSON, and environment variables
* Ability to extract subsections from larger files
* Integration with serde for typed deserialization

## Considered Options

* Figment
* config-rs
* Custom implementation

## Decision Outcome

Chosen option: "Figment", because it is designed exactly for layered configuration with composable providers, supports all needed formats, and is battle-tested in the Rocket web framework.

### Consequences

* Good, because figment supports composable providers with priority ordering
* Good, because native support for YAML, TOML, JSON, and env providers
* Good, because supports extracting subsections from pyproject.toml/Cargo.toml
* Good, because integrates with serde for typed deserialization
* Neutral, because figment's error messages can be opaque for complex merges

### Confirmation

Wrap figment errors with context about which provider caused the issue to improve error messages.

## More Information

Configuration priority (highest to lowest):
1. CLI flags
2. Environment variables (`AST_DOC_*`)
3. Project config file
4. User config file (`~/.config/ast-doc/config.yaml`)
5. Built-in defaults
