---
number: 4
title: Development Patterns
status: accepted
date: 2026-03-04
---

# Development Patterns

## Context and Problem Statement

Consistent development patterns help teams work effectively together and produce quality software. Different patterns apply at different levels of abstraction.

## Decision Drivers

* Need clear guidance for developers at each level of work
* Patterns should reduce ambiguity and rework
* Quality should be built in, not bolted on
* Patterns should scale from individual tasks to large features

## Decision Outcome

We adopt different development patterns at different levels of the work hierarchy:

### Pattern by Level

| Level | Pattern | Focus |
|-------|---------|-------|
| Task | TDD (Test-Driven Development) | Implementation correctness |
| Planning | FDD (Feature-Driven Development) | Feature scoping |
| Epic/Section | BDD (Behavior-Driven Development) | User behavior |
| Story | ATDD (Acceptance Test-Driven Development) | Acceptance criteria |

### TDD at Task Level

When implementing individual tasks:

1. Write a failing test that describes expected behavior
2. Write minimal code to make the test pass
3. Refactor while keeping tests green
4. Commit with test and implementation together

### FDD during Planning Stages

During feature planning:

1. Develop an overall model
2. Build a feature list
3. Plan by feature
4. Design by feature
5. Build by feature

### BDD at Epic/Section Levels

For epics and sections:

1. Define behaviors in Given-When-Then format
2. Behaviors describe user-observable outcomes
3. Use ubiquitous language from the domain
4. Behaviors become living documentation

Example:
```gherkin
Given a codebase with documented functions
When a function signature changes
Then ast-doc reports the documentation gap
```

### ATDD at Story Levels

For user stories:

1. Define acceptance criteria before implementation
2. Criteria are testable and specific
3. All criteria must pass for story completion
4. Criteria drive the definition of done

### Consequences

* Good, because tests exist before code is written
* Good, because acceptance criteria are clear upfront
* Good, because behaviors document system capabilities
* Neutral, because requires upfront planning investment
* Bad, because overhead may feel heavy for small changes

## More Information

* [TDD By Example](https://www.amazon.com/Test-Driven-Development-Kent-Beck/dp/0321146530)
* [BDD Introduction](https://cucumber.io/docs/bdd/)
* [ATDD Overview](https://www.agilealliance.org/glossary/atdd/)
