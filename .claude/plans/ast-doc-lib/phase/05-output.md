# Phase 5: Output & Prompts

**Features:** F14 (Agent Prompt Generation)
**Dependencies:** Phase 2-4 (scan results, checks)
**Estimated Effort:** 0.5 sprint

---

## Overview

This phase implements the output formatting layer and agent prompt generation. The library produces structured data that CLI/TUI consumers render for their specific contexts.

## Output Data Structures

```rust
// crates/ast-doc/src/output/mod.rs

#[derive(Debug, Clone, Serialize)]
pub struct ScanReport {
    pub version: u32,
    pub timestamp: String,
    pub commit: Option<String>,
    pub summary: ScanSummary,
    pub nodes: Vec<NodeReport>,
}

#[derive(Debug, Clone, Serialize)]
pub struct ScanSummary {
    pub tracked: usize,
    pub stale: usize,
    pub missing: usize,
    pub new: usize,
    pub ignored: usize,
    pub ok: usize,
}

#[derive(Debug, Clone, Serialize)]
pub struct NodeReport {
    pub path: String,
    pub node_type: String,
    pub line_range: (usize, usize),
    pub discovery: String,
    pub obligations: Vec<ObligationReport>,
    pub tags: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct ObligationReport {
    pub kind: String,
    pub status: String,
    pub stale_since: Option<String>,
    pub prompt: Option<String>,
}
```

---

## F14: Agent Prompt Generation

### Objective

Generate templated, actionable prompt text for AI coding agents from scan results.

### Implementation

```rust
// crates/ast-doc/src/output/agent.rs

pub struct PromptGenerator {
    templates: HashMap<String, PromptTemplates>,
}

#[derive(Debug, Clone)]
pub struct PromptTemplates {
    pub missing: String,
    pub stale: String,
}

impl PromptGenerator {
    pub fn from_config(config: &AstDocConfig) -> Self {
        Self {
            templates: config.prompts.iter()
                .map(|(k, v)| (k.clone(), PromptTemplates {
                    missing: v.missing.clone(),
                    stale: v.stale.clone(),
                }))
                .collect()
        }
    }

    pub fn generate(&self, node: &TrackedNode, kind: &str, status: &str) -> String {
        let template = match status {
            "missing" => &self.templates[kind].missing,
            "stale" => &self.templates[kind].stale,
            _ => return String::new(),
        };

        self.render_template(template, node, kind)
    }

    fn render_template(&self, template: &str, node: &TrackedNode, kind: &str) -> String {
        template
            .replace("{node_type}", &node.node_kind)
            .replace("{name}", &node.name())
            .replace("{path}", &node.file_path.display().to_string())
            .replace("{line_start}", &node.line_range.0.to_string())
            .replace("{line_end}", &node.line_range.1.to_string())
            .replace("{kind}", kind)
            .replace("{scope}", &node.scope().unwrap_or_default())
    }
}
```

### Default Prompt Templates

```rust
impl Default for PromptGenerator {
    fn default() -> Self {
        let mut templates = HashMap::new();

        templates.insert("DOCSTRING".to_string(), PromptTemplates {
            missing: "Add a docstring to {node_type} `{name}` at {path}:{line_start}. \
                      Describe its purpose, parameters, and return value.".to_string(),
            stale: "The docstring for {node_type} `{name}` at {path}:{line_start} may be outdated. \
                    Review and update if the implementation has changed.".to_string(),
        });

        templates.insert("EXAMPLE".to_string(), PromptTemplates {
            missing: "Add a usage example for {node_type} `{name}` at {path}:{line_start}.".to_string(),
            stale: "Review the usage example for `{name}` — the implementation may have changed.".to_string(),
        });

        templates.insert("DOCTEST".to_string(), PromptTemplates {
            missing: "Add a runnable doctest for `{name}` at {path}:{line_start}.".to_string(),
            stale: "Run and verify the doctest for `{name}` — the implementation may have changed.".to_string(),
        });

        templates.insert("TYPECHECK".to_string(), PromptTemplates {
            missing: "Add type annotations to `{name}` at {path}:{line_start}. \
                      Annotate all parameters and the return type.".to_string(),
            stale: "Verify type annotations for `{name}` — the function signature may have changed.".to_string(),
        });

        Self { templates }
    }
}
```

### Template Variables

| Variable | Source | Example |
|----------|--------|---------|
| `{node_type}` | AST node kind | `class_definition` |
| `{name}` | Node name | `Chunk` |
| `{path}` | File path | `src/graph/schema.py` |
| `{line_start}` | Start line | `45` |
| `{line_end}` | End line | `82` |
| `{kind}` | KIND name | `DOCSTRING` |
| `{scope}` | Resolved scope | `graph-schema` |
| `{stale_since}` | ISO timestamp | `2026-03-02T09:00:00Z` |

---

## JSON Output Format

```rust
// crates/ast-doc/src/output/json.rs

pub fn to_json(report: &ScanReport) -> Result<String, serde_json::Error> {
    serde_json::to_string_pretty(report)
}

pub fn to_json_compact(report: &ScanReport) -> Result<String, serde_json::Error> {
    serde_json::to_string(report)
}
```

### Example Output

```json
{
  "version": 1,
  "timestamp": "2026-03-04T14:00:00Z",
  "commit": "abc123f",
  "summary": {
    "tracked": 12,
    "stale": 1,
    "missing": 1,
    "new": 0,
    "ignored": 0,
    "ok": 10
  },
  "nodes": [
    {
      "path": "src/graph/schema.py::Entity",
      "node_type": "class_definition",
      "line_range": [30, 55],
      "discovery": "explicit",
      "obligations": [
        {
          "kind": "DOCSTRING",
          "status": "stale",
          "stale_since": "2026-03-02T09:00:00Z",
          "prompt": "The docstring for class_definition `Entity` at src/graph/schema.py:30 may be outdated. Review and update if the implementation has changed."
        }
      ],
      "tags": ["scope:graph-schema", "entity"]
    }
  ]
}
```

---

## Acceptance Criteria

- [ ] Generate prompts from config templates
- [ ] All template variables are substituted
- [ ] Missing variables produce empty string (no error)
- [ ] JSON output is valid and parseable
- [ ] Prompts are concise and actionable

---

## Deliverables

1. `output/mod.rs` - Report data structures
2. `output/agent.rs` - Prompt generation
3. `output/json.rs` - JSON serialization
4. Default prompt templates
5. Unit tests for template rendering

## Definition of Done

- [ ] All template variables documented
- [ ] JSON output matches schema
- [ ] Prompts are useful for AI agents
- [ ] No clippy warnings
