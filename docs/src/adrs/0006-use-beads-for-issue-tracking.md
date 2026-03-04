---
number: 6
title: Use Beads for Issue Tracking
status: accepted
date: 2026-03-04
---

# Use Beads for Issue Tracking

## Context and Problem Statement

Projects need structured issue tracking that integrates well with local development workflows and supports hierarchical work breakdown structures.

## Decision Drivers

* Need offline-capable issue tracking
* Hierarchical work breakdown support
* Integration with git workflows
* Clear labeling and prioritization system

## Decision Outcome

Chosen option: "Beads", because it provides local-first issue tracking with excellent CLI support and hierarchical issue organization.

### Issue Hierarchy

| Level | Description | Typical Duration |
|-------|-------------|------------------|
| **Theme** | Strategic direction | Quarters/Years |
| **Initiative** | Major business goal | Months |
| **Epic** | Large feature area | Weeks/Months |
| **Feature** | Deliverable capability | Days/Weeks |
| **Story** | User-facing work item | Days |
| **Task** | Implementation unit | Hours/Days |
| **Sub-Task** | Atomic work item | Hours |

### Label Patterns

Labels follow the pattern `category:value`:

| Category | Examples | Purpose |
|----------|----------|---------|
| `type:` | `type:bug`, `type:feature`, `type:chore` | Work classification |
| `priority:` | `priority:critical`, `priority:high`, `priority:medium`, `priority:low` | Urgency |
| `scope:` | `scope:cli`, `scope:tui`, `scope:lib` | Affected component |
| `status:` | `status:blocked`, `status:review`, `status:ready` | Workflow state |
| `effort:` | `effort:xs`, `effort:s`, `effort:m`, `effort:l`, `effort:xl` | Size estimate |

### Priority Scale

| Priority | Response Time | Description |
|----------|--------------|-------------|
| **Critical** | Immediate | Production down, security issue |
| **High** | Same day | Blocking work, important bugs |
| **Medium** | This sprint | Normal feature work |
| **Low** | Backlog | Nice-to-have, minor improvements |

### Consequences

* Good, because issues live with the code
* Good, because hierarchical structure matches agile practices
* Good, because works offline
* Good, because CLI integrates with development workflow
* Neutral, because requires learning beads conventions
* Bad, because less visual than web-based trackers

## More Information

* Run `beads --help` for CLI documentation
* Issues stored in `.beads/` directory
