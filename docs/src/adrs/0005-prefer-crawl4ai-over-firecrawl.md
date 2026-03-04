---
number: 5
title: Prefer Crawl4AI over FireCrawl
status: accepted
date: 2026-03-04
---

# Prefer Crawl4AI over FireCrawl

## Context and Problem Statement

When AI agents need to fetch and process web content for documentation research or reference gathering, we need a reliable web crawling tool. Multiple options exist in the MCP ecosystem.

## Decision Drivers

* Reliability of content extraction
* Cost considerations (API vs self-hosted)
* Quality of markdown conversion
* Integration with AI workflows
* Rate limiting and usage constraints

## Considered Options

* Crawl4AI (MCP server)
* FireCrawl (MCP server)
* Custom web fetching solution
* WebFetch tool (built-in)

## Decision Outcome

Chosen option: "Crawl4AI", because it provides robust content extraction with better control over the crawling process and no API costs.

### When to Use Crawl4AI

* Fetching documentation pages
* Extracting content from technical blogs
* Gathering reference material for plans
* Building knowledge bases

### When to Use Alternatives

* **WebFetch**: Simple one-off page fetches
* **FireCrawl**: When Crawl4AI is unavailable or for specific FireCrawl features
* **gh CLI**: For GitHub-specific content

### Consequences

* Good, because no API costs for self-hosted crawling
* Good, because better control over crawling behavior
* Good, because supports JavaScript rendering when needed
* Neutral, because requires local resources for crawling
* Bad, because may need more configuration than hosted solutions

## More Information

* Crawl4AI MCP tools: `mcp__crawl4ai__md`, `mcp__crawl4ai__crawl`, `mcp__crawl4ai__ask`
* FireCrawl MCP tools available as fallback
