---
number: 12
title: Difftastic as External Binary
status: accepted
date: 2026-03-04
---

# Difftastic as External Binary

## Context and Problem Statement

Difftastic provides structural diffs that are superior to unified diffs for code review. However, difftastic is distributed as a standalone binary and does not publish a stable library API. How should we integrate it?

## Decision Drivers

* Difftastic's internal API is not designed for library use
* Diff display is only used in interactive `review` command
* Need fallback when difftastic is not installed
* Subprocess invocation is simple and reliable

## Considered Options

* Link difftastic as a library
* Invoke difftastic as a subprocess
* Use unified diff only (no difftastic)

## Decision Outcome

Chosen option: "Invoke difftastic as a subprocess", because it's simple, reliable, and difftastic lacks a stable library API. Fall back to unified diff via `similar` crate when difftastic is not installed.

### Consequences

* Good, because subprocess invocation is simple and reliable
* Good, because fallback to unified diff degrades gracefully
* Good, because difftastic is only used in review command, not hot path
* Neutral, because users must install difftastic separately
* Bad, because less control over diff output format

### Confirmation

The `ast-doc init` output suggests installing difftastic. The `review` command detects absence and degrades gracefully with a message.

## More Information

Research hint: Monitor the difftastic repository for any movement toward a library API. If one emerges, evaluate switching from subprocess to library for better integration.
