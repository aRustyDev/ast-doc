# Phase 6: Git Integration

**Features:** F16b (Git State Integration)
**Dependencies:** Phase 3 (lockfile)
**Estimated Effort:** 0.5 sprint

---

## Overview

This phase adds git integration via the `gix` crate for commit tracking, file history access, and gitignore handling. Git features degrade gracefully when not in a repository.

## Git Context

```rust
// crates/ast-doc/src/git/mod.rs
use gix::Repository;

pub struct GitContext {
    repo: Option<Repository>,
}

impl GitContext {
    pub fn discover() -> Self {
        match gix::discover(".") {
            Ok(repo) => Self { repo: Some(repo.into()) },
            Err(e) => {
                tracing::debug!("Not a git repository: {}", e);
                Self { repo: None }
            }
        }
    }

    pub fn is_available(&self) -> bool {
        self.repo.is_some()
    }

    pub fn head_commit(&self) -> Option<String> {
        self.repo.as_ref()
            .and_then(|r| r.head().ok())
            .and_then(|h| h.peel_to_commit().ok())
            .map(|c| c.id.to_string())
    }
}
```

---

## F16b: Git State Integration

### Commit Hash for Lockfile

```rust
// crates/ast-doc/src/git/repo.rs

impl GitContext {
    pub fn head_commit(&self) -> Option<String> {
        let repo = self.repo.as_ref()?;
        let head = repo.head().ok()?;
        let commit = head.peel_to_commit().ok()?;
        Some(format!("{}", commit.id))
    }
}
```

### File at Commit (for Review Diffs)

```rust
// crates/ast-doc/src/git/history.rs

impl GitContext {
    pub fn file_at_commit(&self, commit: &str, path: &Path) -> Result<String, GitError> {
        let repo = self.repo.as_ref().ok_or(GitError::NoRepository)?;

        let commit_id = gix::ObjectId::from_hex(commit.as_bytes())?;
        let commit = repo.find_commit(commit_id)?;
        let tree = commit.tree()?;

        let entry = tree.lookup_entry_by_path(path)?
            .ok_or(GitError::FileNotFound(path.to_path_buf()))?;

        let blob = entry.object()?.into_blob();
        let content = std::str::from_utf8(blob.data)?;

        Ok(content.to_string())
    }
}
```

### Staged/Unstaged Changes (Fast Path)

```rust
// crates/ast-doc/src/git/status.rs

impl GitContext {
    pub fn changed_files(&self) -> Result<Vec<PathBuf>, GitError> {
        let repo = self.repo.as_ref().ok_or(GitError::NoRepository)?;

        let status = repo.status(gix::status::Options::default())?;

        let changed: Vec<PathBuf> = status
            .into_iter()
            .filter_map(|entry| {
                match entry.status {
                    gix::status::Status::Modified |
                    gix::status::Status::Added |
                    gix::status::Status::Deleted => Some(entry.path.to_path_buf()),
                    _ => None,
                }
            })
            .collect();

        Ok(changed)
    }

    pub fn has_changes_since(&self, paths: &[PathBuf]) -> bool {
        self.changed_files()
            .map(|changed| paths.iter().any(|p| changed.contains(p)))
            .unwrap_or(true)  // Assume changes if git fails
    }
}
```

### Gitignore Handling

```rust
// crates/ast-doc/src/git/ignore.rs

impl GitContext {
    pub fn is_ignored(&self, path: &Path) -> bool {
        self.repo.as_ref()
            .and_then(|r| r.excludes(None).ok())
            .map(|e| e.is_excluded(path, false))
            .unwrap_or(false)
    }

    pub fn filter_ignored(&self, paths: Vec<PathBuf>) -> Vec<PathBuf> {
        paths.into_iter()
            .filter(|p| !self.is_ignored(p))
            .collect()
    }
}
```

---

## Graceful Degradation

When git is unavailable:

| Feature | Degraded Behavior |
|---------|-------------------|
| Commit in lockfile | `null` value |
| File at commit | `GitError::NoRepository` |
| Fast-path skip | Always scan all files |
| Gitignore | No filtering (use config `ignore_patterns`) |

```rust
// Example usage with graceful degradation
pub fn scan(config: &AstDocConfig, files: &[PathBuf]) -> Result<ScanResult, Error> {
    let git = GitContext::discover();

    // Use gitignore if available, otherwise config patterns
    let filtered_files = if git.is_available() {
        git.filter_ignored(files.to_vec())
    } else {
        filter_by_config_patterns(files, &config.settings.ignore_patterns)
    };

    // Fast path: skip unchanged files if git available
    let files_to_scan = if git.is_available() {
        let changed = git.changed_files().unwrap_or_default();
        filtered_files.into_iter()
            .filter(|f| changed.contains(f) || !lockfile_has_entry(f))
            .collect()
    } else {
        filtered_files
    };

    // Continue with scan...
}
```

---

## Gitattributes Integration

```rust
// crates/ast-doc/src/git/attributes.rs

pub fn write_gitattributes_entry(path: &Path) -> io::Result<()> {
    let gitattributes = path.join(".gitattributes");

    let entry = "ast-doc.lock.json merge=union\n";

    if gitattributes.exists() {
        let content = fs::read_to_string(&gitattributes)?;
        if content.contains("ast-doc.lock.json") {
            return Ok(());  // Already configured
        }
        fs::write(&gitattributes, format!("{}{}", content, entry))?;
    } else {
        fs::write(&gitattributes, entry)?;
    }

    Ok(())
}
```

---

## Acceptance Criteria

- [ ] Read HEAD commit hash for lockfile
- [ ] Extract file content at specific commit
- [ ] Detect staged/unstaged changes
- [ ] Respect `.gitignore` patterns
- [ ] Graceful degradation when not in git repo
- [ ] Warning logged when git unavailable

---

## Deliverables

1. `git/mod.rs` - GitContext wrapper
2. `git/repo.rs` - Repository operations
3. `git/history.rs` - File history access
4. `git/status.rs` - Change detection
5. `git/ignore.rs` - Gitignore handling
6. Unit tests with mock repository

## Definition of Done

- [ ] All git operations wrapped with error handling
- [ ] Graceful degradation tested
- [ ] gix version pinned in Cargo.toml
- [ ] No clippy warnings
