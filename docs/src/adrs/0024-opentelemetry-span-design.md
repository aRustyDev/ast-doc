---
number: 24
title: OpenTelemetry Span Design
status: proposed
date: 2026-03-04
---

# OpenTelemetry Span Design

## Context and Problem Statement

ast-doc optionally exports tracing spans via OpenTelemetry. What attributes and span structure should be exported for observability?

## User Stories

1. As a team lead, I want to see documentation health over time
2. As a developer, I want to track scan duration trends
3. As a platform engineer, I want to alert on stale node count spikes

## Proposed Span Attributes

| Attribute | Type | Description |
|-----------|------|-------------|
| `ast_doc.command` | string | Command name (scan, review) |
| `ast_doc.scan.duration_ms` | int | Scan duration in milliseconds |
| `ast_doc.scan.file_count` | int | Number of files scanned |
| `ast_doc.scan.node_count` | int | Number of tracked nodes |
| `ast_doc.scan.stale_count` | int | Number of stale nodes |
| `ast_doc.scan.missing_count` | int | Number of missing obligations |

## Research Plan

1. Define 3 user stories for observability
2. Map user stories to span attributes
3. Prototype a Grafana dashboard consuming spans
4. Evaluate spans-only vs. adding metrics (counters, gauges)

## Decision Criteria

Ship with minimal span attributes in v0.1. Expand based on user feedback.

## Options Under Consideration

* Spans only (current plan)
* Spans + Prometheus metrics
* Spans + custom metrics endpoint

## Consequences

Low priority. Implement minimal spans first, iterate based on feedback.
