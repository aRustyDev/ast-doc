# Phase 2: init Command

**Focus:** `ast-doc init` subcommand
**Dependencies:** Library Phase 1 (config defaults)
**Estimated Effort:** 0.5 sprint

---

## Overview

The `init` command scaffolds configuration files and optionally sets up git integration.

## Command Arguments

```rust
// crates/ast-doc-cli/src/cli.rs

#[derive(clap::Args)]
pub struct InitArgs {
    /// Output format for config file
    #[arg(long, short = 'f', value_enum, default_value = "yaml")]
    pub format: InitFormat,

    /// Languages to include in default rules
    #[arg(long, short = 'l', value_enum)]
    pub lang: Vec<Language>,

    /// Overwrite existing config without prompting
    #[arg(long)]
    pub force: bool,

    /// Also configure git integration
    #[arg(long)]
    pub git: bool,
}

#[derive(Clone, Copy, ValueEnum)]
pub enum InitFormat {
    Yaml,
    Toml,
    Json,
    Pyproject,
    Cargo,
}

#[derive(Clone, Copy, ValueEnum)]
pub enum Language {
    Python,
    Rust,
}
```

## Implementation

```rust
// crates/ast-doc-cli/src/commands/init.rs
use ast_doc::config::AstDocConfig;

pub fn run(cli: &Cli, args: &InitArgs) -> Result<ExitCode, CliError> {
    let colorize = crate::output::should_colorize(cli);

    // Detect languages if not specified
    let languages = if args.lang.is_empty() {
        detect_languages()?
    } else {
        args.lang.clone()
    };

    // Generate config
    let config = generate_config(&languages);

    // Determine output path and check for existing
    let (path, content) = match args.format {
        InitFormat::Yaml => {
            let path = PathBuf::from("ast-doc.yaml");
            let content = serde_yaml::to_string(&config)?;
            (path, content)
        }
        InitFormat::Toml => {
            let path = PathBuf::from("ast-doc.toml");
            let content = toml::to_string_pretty(&config)?;
            (path, content)
        }
        InitFormat::Json => {
            let path = PathBuf::from("ast-doc.json");
            let content = serde_json::to_string_pretty(&config)?;
            (path, content)
        }
        InitFormat::Pyproject => {
            return init_pyproject(&config, args.force, colorize);
        }
        InitFormat::Cargo => {
            return init_cargo(&config, args.force, colorize);
        }
    };

    // Check for existing file
    if path.exists() && !args.force {
        if cli.quiet {
            return Err(CliError::Custom(format!("{} already exists", path.display())));
        }
        eprintln!("{}", crate::output::warning(
            &format!("{} already exists. Use --force to overwrite.", path.display()),
            colorize
        ));
        return Ok(ExitCode::from(1));
    }

    // Write config file
    std::fs::write(&path, &content)?;

    // Handle git integration
    if args.git {
        init_git_integration(colorize)?;
    }

    // Success message
    if !cli.quiet {
        println!("{}", crate::output::success(
            &format!("Created {} with languages: {:?}", path.display(), languages),
            colorize
        ));
        println!("\nNext steps:");
        println!("  1. Run `ast-doc scan` to discover tracked nodes");
        println!("  2. Edit {} to define scopes and custom markers", path.display());
        if !args.git {
            println!("  3. Run `ast-doc init --git` to set up git merge strategy");
        }
    }

    Ok(ExitCode::SUCCESS)
}
```

## Language Detection

```rust
fn detect_languages() -> Result<Vec<Language>, CliError> {
    let mut languages = Vec::new();

    // Check for Python files
    if glob::glob("**/*.py")?.next().is_some() {
        languages.push(Language::Python);
    }

    // Check for Rust files or Cargo.toml
    if glob::glob("**/*.rs")?.next().is_some() || Path::new("Cargo.toml").exists() {
        languages.push(Language::Rust);
    }

    if languages.is_empty() {
        // Default to Python if nothing detected
        languages.push(Language::Python);
    }

    Ok(languages)
}
```

## pyproject.toml Integration

```rust
fn init_pyproject(config: &AstDocConfig, force: bool, colorize: bool) -> Result<ExitCode, CliError> {
    let path = PathBuf::from("pyproject.toml");

    if path.exists() {
        let content = std::fs::read_to_string(&path)?;

        // Check if [tools.ast-doc] already exists
        if content.contains("[tools.ast-doc]") && !force {
            eprintln!("{}", crate::output::warning(
                "[tools.ast-doc] section already exists. Use --force to overwrite.",
                colorize
            ));
            return Ok(ExitCode::from(1));
        }

        // Append to existing file
        let section = generate_pyproject_section(config)?;
        let new_content = if content.contains("[tools.ast-doc]") {
            // Replace existing section (complex, use toml_edit)
            replace_ast_doc_section(&content, &section)?
        } else {
            format!("{}\n{}", content, section)
        };

        std::fs::write(&path, new_content)?;
    } else {
        // Create new pyproject.toml
        let section = generate_pyproject_section(config)?;
        std::fs::write(&path, section)?;
    }

    println!("{}", crate::output::success(
        "Added [tools.ast-doc] section to pyproject.toml",
        colorize
    ));

    Ok(ExitCode::SUCCESS)
}
```

## Git Integration

```rust
fn init_git_integration(colorize: bool) -> Result<(), CliError> {
    let gitattributes = PathBuf::from(".gitattributes");
    let entry = "ast-doc.lock.json merge=union\n";

    if gitattributes.exists() {
        let content = std::fs::read_to_string(&gitattributes)?;
        if content.contains("ast-doc.lock.json") {
            println!("{}", crate::output::success(
                ".gitattributes already configured for ast-doc.lock.json",
                colorize
            ));
            return Ok(());
        }
        std::fs::write(&gitattributes, format!("{}{}", content, entry))?;
    } else {
        std::fs::write(&gitattributes, entry)?;
    }

    println!("{}", crate::output::success(
        "Added merge strategy to .gitattributes",
        colorize
    ));

    Ok(())
}
```

---

## Generated Config Template

```yaml
# ast-doc.yaml - Generated by ast-doc init
version: 1

settings:
  lockfile_path: "ast-doc.lock.json"
  fail_on_missing: true
  ignore_patterns:
    - "tests/**"
    - "**/target/**"
    - "**/__pycache__/**"

defaults:
  python:
    file_extensions: [".py"]
    kinds: [DOCSTRING]
    match:
      - kind: class_definition
        visibility: public
      - kind: function_definition
        visibility: public

  rust:
    file_extensions: [".rs"]
    kinds: [DOCSTRING]
    match:
      - kind: function_item
        has_modifier: pub
      - kind: struct_item
        has_modifier: pub

kinds:
  DOCSTRING:
    check: structural
    description: "Docstring or doc-comment present"
  EXAMPLE:
    check: advisory
    description: "Usage example exists"

scopes: {}

prompts:
  DOCSTRING:
    missing: "Add a docstring to {node_type} `{name}` at {path}:{line_start}."
    stale: "Review the docstring for `{name}` — the implementation may have changed."
```

---

## Acceptance Criteria

- [ ] Create YAML/TOML/JSON config files
- [ ] Append to existing pyproject.toml
- [ ] Append to existing Cargo.toml
- [ ] Auto-detect languages from file extensions
- [ ] `--force` overwrites without prompting
- [ ] `--git` sets up .gitattributes
- [ ] Clear success messages with next steps

---

## Deliverables

1. `commands/init.rs` - init command implementation
2. Config generation templates
3. Language detection logic
4. Git integration helper

## Definition of Done

- [ ] All init formats working
- [ ] Language detection accurate
- [ ] Existing files handled safely
- [ ] Help text complete
