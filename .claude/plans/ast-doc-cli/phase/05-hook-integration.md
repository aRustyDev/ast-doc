# Phase 5: Hook Integration

**Focus:** Claude Code hook compatibility
**Dependencies:** scan command (Phase 3)
**Estimated Effort:** 0.25 sprint

---

## Overview

This phase ensures ast-doc integrates smoothly with Claude Code hooks by providing documentation and template scripts.

## Hook Script Template

```rust
// crates/ast-doc-cli/src/hooks/templates.rs

pub const CLAUDE_CODE_HOOK: &str = r#"#!/bin/bash
# .claude/hooks/pre-commit/ast-doc-check.sh
#
# ast-doc documentation obligation check
# This hook warns about stale/missing documentation but does not block commits.

OUTPUT=$(ast-doc scan --ci --format json 2>/dev/null)
EXIT=$?

if [ $EXIT -eq 1 ]; then
    echo ""
    echo "╭──────────────────────────────────────────────────────────────╮"
    echo "│  ast-doc: Documentation obligations need attention          │"
    echo "╰──────────────────────────────────────────────────────────────╯"
    echo ""

    # Extract summary from JSON
    STALE=$(echo "$OUTPUT" | jq -r '.summary.stale // 0')
    MISSING=$(echo "$OUTPUT" | jq -r '.summary.missing // 0')

    if [ "$STALE" -gt 0 ]; then
        echo "  ⚠ $STALE stale documentation items"
    fi
    if [ "$MISSING" -gt 0 ]; then
        echo "  ✗ $MISSING missing documentation items"
    fi
    echo ""

    # Show prompts for actionable items
    echo "$OUTPUT" | jq -r '
        .nodes[] |
        select(.obligations[] | .status == "stale" or .status == "missing") |
        "  • \(.path)"
    '
    echo ""
    echo "Run 'ast-doc scan' for details or 'ast-doc review' to address."
    echo ""
fi

# Always exit 0 — warning only, don't block commits
exit 0
"#;

pub const CLAUDE_CODE_HOOK_BLOCKING: &str = r#"#!/bin/bash
# .claude/hooks/pre-commit/ast-doc-check.sh
#
# ast-doc documentation obligation check (BLOCKING)
# This hook prevents commits when documentation obligations are not met.

OUTPUT=$(ast-doc scan --ci --format json 2>/dev/null)
EXIT=$?

if [ $EXIT -eq 1 ]; then
    echo ""
    echo "╭──────────────────────────────────────────────────────────────╮"
    echo "│  ast-doc: Commit blocked — documentation needs attention    │"
    echo "╰──────────────────────────────────────────────────────────────╯"
    echo ""

    STALE=$(echo "$OUTPUT" | jq -r '.summary.stale // 0')
    MISSING=$(echo "$OUTPUT" | jq -r '.summary.missing // 0')

    if [ "$STALE" -gt 0 ]; then
        echo "  ⚠ $STALE stale documentation items"
    fi
    if [ "$MISSING" -gt 0 ]; then
        echo "  ✗ $MISSING missing documentation items"
    fi
    echo ""

    echo "$OUTPUT" | jq -r '
        .nodes[] |
        select(.obligations[] | .status == "stale" or .status == "missing") |
        .obligations[] |
        select(.status == "stale" or .status == "missing") |
        "  → \(.prompt)"
    ' | head -10

    echo ""
    echo "Fix these issues or run 'ast-doc review --accept-all' to acknowledge."
    echo ""
    exit 1
fi

exit 0
"#;
```

## Hook Installation Command

```rust
// crates/ast-doc-cli/src/commands/init.rs

fn install_hook(mode: HookMode) -> Result<(), CliError> {
    let hook_dir = PathBuf::from(".claude/hooks/pre-commit");
    std::fs::create_dir_all(&hook_dir)?;

    let hook_path = hook_dir.join("ast-doc-check.sh");
    let content = match mode {
        HookMode::Warning => CLAUDE_CODE_HOOK,
        HookMode::Blocking => CLAUDE_CODE_HOOK_BLOCKING,
    };

    std::fs::write(&hook_path, content)?;

    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        let mut perms = std::fs::metadata(&hook_path)?.permissions();
        perms.set_mode(0o755);
        std::fs::set_permissions(&hook_path, perms)?;
    }

    Ok(())
}
```

## Integration with `init`

Add to init command:

```rust
#[derive(clap::Args)]
pub struct InitArgs {
    // ... existing args ...

    /// Install Claude Code pre-commit hook
    #[arg(long)]
    pub hook: bool,

    /// Hook mode (warning or blocking)
    #[arg(long, value_enum, default_value = "warning", requires = "hook")]
    pub hook_mode: HookMode,
}

#[derive(Clone, Copy, ValueEnum)]
pub enum HookMode {
    Warning,
    Blocking,
}
```

## Usage in init

```rust
// In init command
if args.hook {
    install_hook(args.hook_mode)?;
    if !cli.quiet {
        println!("{}", crate::output::success(
            &format!("Installed {} hook at .claude/hooks/pre-commit/ast-doc-check.sh",
                match args.hook_mode {
                    HookMode::Warning => "warning",
                    HookMode::Blocking => "blocking",
                }
            ),
            colorize
        ));
    }
}
```

---

## Documentation

Add to generated config file:

```yaml
# Claude Code Integration
#
# ast-doc integrates with Claude Code hooks to alert AI agents about
# documentation obligations. To set up:
#
#   ast-doc init --hook                    # Warning mode (recommended)
#   ast-doc init --hook --hook-mode blocking  # Block commits on issues
#
# The hook runs `ast-doc scan --ci --format json` and parses the output
# to provide actionable prompts to the AI agent.
#
# See: https://docs.anthropic.com/claude-code/hooks
```

---

## Acceptance Criteria

- [ ] Hook script templates embedded in binary
- [ ] `ast-doc init --hook` creates hook script
- [ ] Warning mode doesn't block commits
- [ ] Blocking mode exits 1 on issues
- [ ] Hook script is executable on Unix
- [ ] jq parsing works correctly

---

## Deliverables

1. `hooks/templates.rs` - Hook script templates
2. Hook installation in init command
3. Documentation for Claude Code integration

## Definition of Done

- [ ] Hook scripts tested with Claude Code
- [ ] Both modes working correctly
- [ ] Documentation complete
