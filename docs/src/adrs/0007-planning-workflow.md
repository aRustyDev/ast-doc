---
number: 7
title: Planning Workflow
status: accepted
date: 2026-03-04
---

# Planning Workflow

## Context and Problem Statement

Complex features require structured planning before implementation. Plans need to be versioned, reviewable, and organized in a consistent manner.

## Decision Drivers

* Plans should be version controlled with code
* Multiple stakeholders need to review plans
* Plans evolve from drafts to detailed specifications
* Reference materials should be organized and accessible

## Decision Outcome

Plans are rooted at `.claude/plans/<title>/` with a standardized structure.

### Directory Structure

```
.claude/plans/<plan-title>/
├── README.md              # High-level description, goals, outcomes
├── PLAN.md                # Initial draft → becomes index to phase docs
├── PRD.md                 # Initial draft → becomes index to product docs
├── SPEC.md                # Initial draft → becomes index to spec docs
├── phase/
│   ├── 01-<title>.md      # Phase 1 plan
│   ├── 02-<title>.md      # Phase 2 plan
│   └── ...                # Additional phases as needed
├── references/
│   └── ...                # Reference materials (cross-referenced)
├── requirements/
│   └── ...                # Scoped requirement docs
└── analysis/
    └── ...                # Discovery results, reports, data files
```

### File Guidelines

| File | Purpose | Guidelines |
|------|---------|------------|
| `README.md` | Plan overview | Goals, desired outcomes, stakeholders |
| `PLAN.md` | Implementation plan | Starts as draft, becomes index |
| `PRD.md` | Product requirements | User needs, success criteria |
| `SPEC.md` | Technical specification | Architecture, APIs, data models |
| `phase/*.md` | Phase details | Keep under ~300 lines each |
| `references/*` | Source materials | All docs cross-reference here |
| `requirements/*` | Scoped requirements | Product/spec documents |
| `analysis/*` | Research outputs | Reports, data (yaml/toml/json) |

### Phase Documents

* Each phase roughly corresponds to a Feature or Story
* Keep phase documents under ~300 lines (soft cap)
* Number phases sequentially: `01-`, `02-`, etc.
* Phase title should describe the deliverable

### Cross-Referencing

* All documents should prefer cross-references to `references/`
* Use relative links: `[API Docs](../references/api-docs.md)`
* Avoid duplicating content across documents

### Plan Lifecycle

1. **Draft**: Create initial `PLAN.md`, `PRD.md`, `SPEC.md`
2. **Refine**: Break down into phase documents
3. **Review**: Stakeholder review and approval
4. **Execute**: Implement phases, update status
5. **Complete**: Archive or convert to documentation

### Consequences

* Good, because plans are version controlled
* Good, because structure is consistent across plans
* Good, because phase breakdown prevents overwhelming documents
* Good, because references are centralized
* Neutral, because requires discipline to maintain structure
* Bad, because initial setup overhead for small features

## More Information

* Plans directory: `.claude/plans/`
* Use `mkdir -p .claude/plans/<title>/{phase,references,requirements,analysis}` to scaffold
