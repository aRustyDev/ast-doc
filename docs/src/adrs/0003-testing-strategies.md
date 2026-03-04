---
number: 3
title: Testing Strategies
status: accepted
date: 2026-03-04
---

# Testing Strategies

## Context and Problem Statement

A comprehensive testing strategy ensures code quality and prevents regressions. Different types of tests serve different purposes and should be used appropriately.

## Decision Drivers

* Tests should provide confidence in code correctness
* Different abstraction levels need different testing approaches
* Test execution time impacts developer productivity
* Tests should be maintainable and not brittle

## Decision Outcome

We adopt a multi-layered testing strategy with clear responsibilities for each test type:

### Test Types

| Test Type | Scope | Location | Runner |
|-----------|-------|----------|--------|
| **Unit Tests** | Single function/module | `src/*.rs` (inline) | `cargo test` |
| **Component Tests** | Module interactions | `tests/component/` | `cargo test` |
| **Integration Tests** | External system interactions | `tests/integration/` | `cargo test` |
| **E2E Tests** | Full user workflows | `tests/e2e/` | Custom harness |
| **Visual Tests** | TUI rendering | `tests/visual/` | Snapshot comparison |

### Unit Tests

* Test individual functions in isolation
* Use mocking for external dependencies
* Located inline with code using `#[cfg(test)]`
* Should be fast (<1ms per test)

### Component Tests

* Test interactions between modules
* May use test doubles for external systems
* Focus on contracts between components

### Mocking Strategy

* Prefer trait-based dependency injection
* Use `mockall` crate for mock generation
* Mock at boundaries, not internal implementation

### Integration Tests

* Test actual external system interactions
* Use test containers or fixtures
* May be slower; run separately in CI

### E2E Tests

* Test complete user workflows
* Use the CLI/TUI as a user would
* Validate real AST-Grep rule processing

### Visual Tests

* Snapshot-based testing for TUI rendering
* Compare terminal output against golden files
* Run on consistent terminal dimensions

### Consequences

* Good, because clear ownership of what each test type validates
* Good, because fast unit tests enable rapid development
* Good, because integration tests catch system boundary issues
* Neutral, because requires discipline to categorize tests correctly
* Bad, because more test infrastructure to maintain

## More Information

* [Testing Rust Programs](https://doc.rust-lang.org/book/ch11-00-testing.html)
* [mockall crate](https://docs.rs/mockall)
