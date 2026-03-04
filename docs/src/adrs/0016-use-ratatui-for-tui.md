---
number: 16
title: Use ratatui for TUI
status: accepted
date: 2026-03-04
---

# Use ratatui for TUI

## Context and Problem Statement

The `review` command needs to display node metadata, diff output, and action prompts. Should this use plain terminal output or a TUI framework?

## Decision Drivers

* Need to display potentially long diffs alongside metadata
* Structured layout (panels, scrolling) improves UX
* Non-interactive alternatives needed for CI/scripting
* TUI is confined to one command, not whole tool

## Considered Options

* Plain terminal output
* ratatui TUI framework
* crossterm direct usage

## Decision Outcome

Chosen option: "ratatui TUI framework", because the review workflow involves displaying long diffs alongside metadata, and a structured layout with panels and scrolling is significantly better than linear terminal output.

### Consequences

* Good, because structured layout improves review UX
* Good, because ratatui is the de facto Rust TUI framework
* Good, because TUI is confined to `review` command only
* Good, because non-interactive alternatives exist (`--accept-all`, `--reject-all`)
* Neutral, because adds dependency and development complexity
* Bad, because must handle terminal resize, colors, Ctrl-C gracefully

### Confirmation

The TUI correctly handles terminal resize, detects color capability, and exits gracefully on Ctrl-C.

## More Information

TUI layout:
- Top panel: node info + prompt
- Middle panel: diff display
- Bottom panel: action keys `[a]ccept [r]eject [s]kip [q]uit`
