# Phase 3: scan Command

**Focus:** `ast-doc scan` subcommand
**Dependencies:** Library Phases 2-5 (detection, tracking, checks, output)
**Estimated Effort:** 1 sprint

---

## Overview

The `scan` command is the primary workflow: discover tracked nodes, compute hashes, compare against lockfile, run structural checks, and report results.

## Command Arguments

```rust
#[derive(clap::Args)]
pub struct ScanArgs {
    /// Write updated lockfile after scan
    #[arg(long, short = 'u')]
    pub update: bool,

    /// CI mode: JSON output, exit 1 on issues
    #[arg(long)]
    pub ci: bool,

    /// Filter to specific scope
    #[arg(long)]
    pub scope: Option<String>,

    /// Filter to specific KIND
    #[arg(long)]
    pub kind: Option<String>,

    /// Filter to files matching glob pattern
    #[arg(long)]
    pub path: Option<String>,
}
```

## Implementation

```rust
// crates/ast-doc-cli/src/commands/scan.rs
use ast_doc::{config, scanner, lockfile, checks, output};

pub fn run(cli: &Cli, args: &ScanArgs) -> Result<ExitCode, CliError> {
    let colorize = crate::output::should_colorize(cli) && !args.ci;

    // Load config
    let config = config::load_config(cli.config.as_deref())?;

    // Discover files to scan
    let files = discover_files(&config, args.path.as_deref())?;
    tracing::info!("Scanning {} files", files.len());

    // Run scan pipeline
    let scan_result = scanner::scan(&config, &files)?;
    tracing::info!("Found {} tracked nodes", scan_result.nodes.len());

    // Load lockfile
    let lockfile_path = cli.lockfile.as_ref()
        .unwrap_or(&config.settings.lockfile_path);
    let lockfile = lockfile::reader::load(lockfile_path)
        .unwrap_or_else(|_| lockfile::Lockfile::empty());

    // Compare for staleness
    let diff = lockfile::diff::compare(&scan_result.nodes, &lockfile);

    // Run structural checks
    let check_results = checks::run_all(&config, &scan_result.nodes)?;

    // Build report
    let report = build_report(&scan_result, &diff, &check_results, &config)?;

    // Apply filters
    let filtered_report = apply_filters(&report, args)?;

    // Update lockfile if requested
    if args.update {
        let updated = lockfile::update(&lockfile, &scan_result, &check_results)?;
        lockfile::writer::write(&updated, lockfile_path)?;
        if !cli.quiet && !args.ci {
            println!("{}", crate::output::success("Lockfile updated", colorize));
        }
    }

    // Output results
    let format = if args.ci {
        Format::Json
    } else {
        cli.format.unwrap_or(Format::Text)
    };

    match format {
        Format::Text => render_text(&filtered_report, colorize, cli.quiet),
        Format::Json => render_json(&filtered_report)?,
        Format::Yaml => render_yaml(&filtered_report)?,
    }

    // Determine exit code
    let has_issues = filtered_report.summary.stale > 0 || filtered_report.summary.missing > 0;

    if args.ci && has_issues {
        Ok(ExitCode::from(1))
    } else if config.settings.fail_on_stale && filtered_report.summary.stale > 0 {
        Ok(ExitCode::from(1))
    } else if config.settings.fail_on_missing && filtered_report.summary.missing > 0 {
        Ok(ExitCode::from(1))
    } else {
        Ok(ExitCode::SUCCESS)
    }
}
```

## Text Output Formatting

```rust
fn render_text(report: &ScanReport, colorize: bool, quiet: bool) {
    if quiet && report.summary.stale == 0 && report.summary.missing == 0 {
        return;
    }

    println!();
    println!("ast-doc scan — {} files, {} tracked nodes",
        report.file_count, report.summary.tracked);
    println!();

    for node in &report.nodes {
        let symbol = match node.worst_status() {
            "ok" => if colorize { "✓".green().to_string() } else { "✓".to_string() },
            "stale" => if colorize { "●".yellow().to_string() } else { "○".to_string() },
            "missing" => if colorize { "✗".red().to_string() } else { "✗".to_string() },
            "new" => if colorize { "○".cyan().to_string() } else { "○".to_string() },
            "ignored" => if colorize { "⊘".dimmed().to_string() } else { "⊘".to_string() },
            _ => " ".to_string(),
        };

        let obligations: Vec<String> = node.obligations.iter()
            .map(|o| format!("{}: {}", o.kind, o.status))
            .collect();

        println!("  {} {}  {}", symbol, node.path, obligations.join("  "));

        // Show prompt for stale/missing in verbose mode
        for obligation in &node.obligations {
            if let Some(prompt) = &obligation.prompt {
                if obligation.status == "stale" || obligation.status == "missing" {
                    println!("      └─ {}", prompt);
                }
            }
        }
    }

    println!();
    println!("Summary: {} tracked | {} stale | {} missing | {} new | {} ignored | {} ok",
        report.summary.tracked,
        report.summary.stale,
        report.summary.missing,
        report.summary.new,
        report.summary.ignored,
        report.summary.ok
    );
}
```

## JSON Output (CI Mode)

```rust
fn render_json(report: &ScanReport) -> Result<(), CliError> {
    let json = serde_json::to_string_pretty(report)?;
    println!("{}", json);
    Ok(())
}
```

### Example JSON Output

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
          "prompt": "Review the docstring for `Entity` — the implementation may have changed."
        }
      ],
      "tags": ["scope:graph-schema", "entity"]
    }
  ]
}
```

## Filtering

```rust
fn apply_filters(report: &ScanReport, args: &ScanArgs) -> ScanReport {
    let mut filtered = report.clone();

    if let Some(scope) = &args.scope {
        filtered.nodes.retain(|n| n.tags.iter().any(|t| t == &format!("scope:{}", scope)));
    }

    if let Some(kind) = &args.kind {
        filtered.nodes.retain(|n| n.obligations.iter().any(|o| &o.kind == kind));
    }

    // Recalculate summary
    filtered.summary = calculate_summary(&filtered.nodes);

    filtered
}
```

---

## Acceptance Criteria

- [ ] Scan discovers all tracked nodes
- [ ] Staleness detection works correctly
- [ ] Structural checks run and report status
- [ ] `--update` writes lockfile
- [ ] `--ci` outputs JSON and exits 1 on issues
- [ ] `--scope` and `--kind` filters work
- [ ] Exit codes match specification

---

## Deliverables

1. `commands/scan.rs` - scan command implementation
2. Text output formatting
3. JSON output for CI
4. Filter implementation

## Definition of Done

- [ ] Full scan pipeline working
- [ ] All output formats implemented
- [ ] Filters tested
- [ ] Exit codes correct
