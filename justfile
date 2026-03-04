# ast-doc justfile
# Run `just --list` to see all available recipes

# Default recipe - show available commands
default:
    @just --list

# Run all tests
test:
    cargo test --all

# Run tests with output
test-verbose:
    cargo test --all -- --nocapture

# Build all crates
build:
    cargo build --all

# Build in release mode
build-release:
    cargo build --all --release

# Run the CLI
run *ARGS:
    cargo run -p ast-doc-cli -- {{ARGS}}

# Run the TUI
run-tui:
    cargo run -p ast-doc-tui

# Run as cargo subcommand
run-cargo *ARGS:
    cargo run -p cargo-ast-doc -- {{ARGS}}

# Install all binaries locally
install:
    cargo install --path crates/ast-doc-cli
    cargo install --path crates/ast-doc-tui
    cargo install --path crates/cargo-ast-doc

# Uninstall binaries
uninstall:
    cargo uninstall ast-doc-cli || true
    cargo uninstall ast-doc-tui || true
    cargo uninstall cargo-ast-doc || true

# Publish all crates to crates.io (dry run)
publish-dry:
    cargo publish -p ast-doc --dry-run
    cargo publish -p ast-doc-cli --dry-run
    cargo publish -p ast-doc-tui --dry-run
    cargo publish -p cargo-ast-doc --dry-run

# Publish all crates to crates.io
publish:
    cargo publish -p ast-doc
    cargo publish -p ast-doc-cli
    cargo publish -p ast-doc-tui
    cargo publish -p cargo-ast-doc

# Run full CI pipeline locally
ci: fmt-check clippy test doc-check
    @echo "CI passed!"

# Check formatting
fmt-check:
    cargo fmt --all -- --check

# Format code
fmt:
    cargo fmt --all

# Run clippy
clippy:
    cargo clippy --all-targets --all-features -- -D warnings

# Check documentation builds
doc-check:
    cargo doc --no-deps --all-features

# Generate documentation
doc:
    cargo doc --no-deps --all-features --open

# Build mdbook documentation
docs-build:
    mdbook build docs

# Serve mdbook documentation
docs-serve:
    mdbook serve docs --open

# Clean build artifacts
clean:
    cargo clean

# Update dependencies
update:
    cargo update

# Check for outdated dependencies
outdated:
    cargo outdated

# Run pre-commit hooks
pre-commit:
    pre-commit run --all-files

# Install pre-commit hooks
pre-commit-install:
    pre-commit install
    pre-commit install --hook-type pre-push

# Sync beads
sync:
    bd sync

# Show ready issues
ready:
    bd ready

# Show all issues
issues:
    bd list
