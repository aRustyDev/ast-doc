# Phase 4: export Command

**Focus:** `ast-doc export` subcommand
**Dependencies:** Library Phases 2-3 (detection, tracking)
**Estimated Effort:** 0.25 sprint

---

## Overview

The `export` command outputs the current tracked state as a config fragment that can be merged into the main config file.

## Command Arguments

```rust
#[derive(clap::Args)]
pub struct ExportArgs {
    /// Output format
    #[arg(long, short = 'f', value_enum, default_value = "yaml")]
    pub format: ExportFormat,
}

#[derive(Clone, Copy, ValueEnum)]
pub enum ExportFormat {
    Yaml,
    Toml,
    Json,
}
```

## Implementation

```rust
// crates/ast-doc-cli/src/commands/export.rs

pub fn run(cli: &Cli, args: &ExportArgs) -> Result<ExitCode, CliError> {
    // Load config
    let config = config::load_config(cli.config.as_deref())?;

    // Discover files
    let files = discover_files(&config, None)?;

    // Run scan to get current state
    let scan_result = scanner::scan(&config, &files)?;

    // Build markers section
    let markers = build_markers_export(&scan_result.nodes);

    // Format and output
    let timestamp = chrono::Utc::now().to_rfc3339();
    let header = format!("# ast-doc export — generated {}\n", timestamp);

    let output = match args.format {
        ExportFormat::Yaml => {
            let yaml = serde_yaml::to_string(&ExportConfig { markers })?;
            format!("{}{}", header, yaml)
        }
        ExportFormat::Toml => {
            let toml = toml::to_string_pretty(&ExportConfig { markers })?;
            format!("{}{}", header.replace("#", "# "), toml)
        }
        ExportFormat::Json => {
            serde_json::to_string_pretty(&ExportConfig { markers })?
        }
    };

    println!("{}", output);

    Ok(ExitCode::SUCCESS)
}

#[derive(Serialize)]
struct ExportConfig {
    markers: HashMap<String, MarkerExport>,
}

#[derive(Serialize)]
struct MarkerExport {
    kinds: Vec<String>,
    tags: Vec<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    prompt: Option<String>,
}

fn build_markers_export(nodes: &[TrackedNode]) -> HashMap<String, MarkerExport> {
    nodes.iter()
        .map(|n| {
            (
                n.path.to_string(),
                MarkerExport {
                    kinds: n.kinds.iter().cloned().collect(),
                    tags: n.tags.clone(),
                    prompt: n.custom_prompt.clone(),
                }
            )
        })
        .collect()
}
```

## Example Output

```yaml
# ast-doc export — generated 2026-03-04T14:00:00Z
markers:
  src/graph/schema.py::Chunk:
    kinds: [DOCSTRING, EXAMPLE]
    tags: [scope:graph-schema, chunk, neo4j]
  src/graph/schema.py::Entity:
    kinds: [DOCSTRING, EXAMPLE, DOCTEST]
    tags: [scope:graph-schema, entity]
  src/graph/connection.py::Neo4jConnection:
    kinds: [DOCSTRING]
    tags: []
```

## Use Case

The export command enables consolidating inline markers into config:

```bash
# Export current markers
ast-doc export > markers-fragment.yaml

# Manually merge into ast-doc.yaml
# Then remove inline @doc() markers from source files
```

---

## Acceptance Criteria

- [ ] Export all tracked nodes as markers
- [ ] YAML, TOML, JSON formats supported
- [ ] Output includes timestamp header
- [ ] Tags and kinds correctly exported
- [ ] Custom prompts preserved

---

## Deliverables

1. `commands/export.rs` - export command implementation

## Definition of Done

- [ ] All formats working
- [ ] Output is valid config syntax
- [ ] Help text accurate
