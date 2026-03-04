---
number: 13
title: Lockfile Committed to Git
status: accepted
date: 2026-03-04
---

# Lockfile Committed to Git

## Context and Problem Statement

The lockfile records review decisions (`reviewed`, `rejected`) that are team-shared state. Should the lockfile be committed to version control or treated as a build artifact?

## Decision Drivers

* Review decisions must persist across team members
* CI should diff lockfile against current code without full scan
* Merge conflicts should be minimized
* Team workflows should be simple

## Considered Options

* Commit lockfile to git
* Gitignore lockfile (regenerate on each CI run)

## Decision Outcome

Chosen option: "Commit lockfile to git", because `review --accept` and `review --reject` are team decisions that must persist, and CI should be able to diff against the lockfile without running a full scan.

### Consequences

* Good, because review decisions persist across team
* Good, because CI can diff without full scan
* Good, because one-per-line, sorted-keys format minimizes conflicts
* Neutral, because `.gitattributes merge=union` provides reasonable merge strategy
* Bad, because merge conflicts possible with simultaneous documentation changes

### Confirmation

`ast-doc scan --update` after merge normalizes the lockfile. A custom merge driver could be provided in v0.2.

## More Information

Recommended `.gitattributes` entry:
```
ast-doc.lock.json merge=union
```
