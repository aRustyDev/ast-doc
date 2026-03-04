# Phase 4: Structural Checks

**Features:** F07 (Python Checks), F08 (Rust Checks)
**Dependencies:** Phase 1 (F01 AST), Phase 2 (F02/F03 nodes)
**Estimated Effort:** 1 sprint

---

## Overview

This phase implements the structural KIND checks using ast-grep rules. These checks can automatically verify whether a documentation obligation is met without human review.

## Check Registry Design

```rust
// crates/ast-doc/src/checks/registry.rs
use crate::parser::Language;

pub type CheckFn = fn(node: &TrackedNode, source: &str) -> CheckResult;

#[derive(Debug)]
pub enum CheckResult {
    Present,
    Missing,
    NotApplicable,
}

pub struct CheckRegistry {
    checks: HashMap<(String, Language), CheckFn>,
}

impl CheckRegistry {
    pub fn new() -> Self {
        let mut registry = Self { checks: HashMap::new() };

        // Register built-in checks
        registry.register("DOCSTRING", Language::Python, python::check_docstring);
        registry.register("DOCSTRING", Language::Rust, rust::check_doc_comment);
        registry.register("DOCTEST", Language::Python, python::check_doctest);
        registry.register("DOCTEST", Language::Rust, rust::check_doctest);
        registry.register("TYPECHECK", Language::Python, python::check_type_annotations);
        registry.register("TYPECHECK", Language::Rust, rust::check_typecheck_noop);

        registry
    }

    pub fn check(&self, kind: &str, lang: Language, node: &TrackedNode, source: &str) -> CheckResult {
        self.checks
            .get(&(kind.to_string(), lang))
            .map(|f| f(node, source))
            .unwrap_or(CheckResult::NotApplicable)
    }
}
```

---

## F07: Python Structural Checks

### DOCSTRING Check

**Rule:** First statement in class/function body is a string expression.

```rust
// crates/ast-doc/src/checks/docstring.rs
pub fn check_docstring_python(node: &TrackedNode, source: &str) -> CheckResult {
    // ast-grep rule equivalent:
    // kind: expression_statement
    // inside: block
    // nth_child: 0
    // has: { kind: string }

    let pattern = r#"
    rule:
      kind: expression_statement
      has:
        kind: string
      inside:
        kind: block
        nth_child: 0
    "#;

    if matches_pattern(node, pattern) {
        CheckResult::Present
    } else {
        CheckResult::Missing
    }
}
```

### DOCTEST Check

**Rule:** Docstring contains `>>>` lines.

```rust
pub fn check_doctest_python(node: &TrackedNode, source: &str) -> CheckResult {
    // First check if docstring exists
    if check_docstring_python(node, source) == CheckResult::Missing {
        return CheckResult::Missing;
    }

    // Then check for >>> in docstring content
    let docstring = extract_docstring(node, source);
    if docstring.contains(">>>") {
        CheckResult::Present
    } else {
        CheckResult::Missing
    }
}
```

### TYPECHECK Check

**Rule:** All parameters have type annotations, function has return type.

```rust
pub fn check_type_annotations_python(node: &TrackedNode, source: &str) -> CheckResult {
    // Only applies to function_definition
    if node.node_kind != "function_definition" {
        return CheckResult::NotApplicable;
    }

    // Check for return_type
    let has_return_type = node_has_child(node, "return_type");

    // Check all parameters have annotations
    let all_params_typed = check_all_params_typed(node);

    if has_return_type && all_params_typed {
        CheckResult::Present
    } else {
        CheckResult::Missing
    }
}
```

---

## F08: Rust Structural Checks

### DOCSTRING (Doc Comment) Check

**Rule:** Node is preceded by `///` or `/** */` doc comments.

```rust
// crates/ast-doc/src/checks/docstring.rs
pub fn check_doc_comment_rust(node: &TrackedNode, source: &str) -> CheckResult {
    // Doc comments are preceding siblings, not children
    // Look for line_comment starting with /// or block_comment starting with /**

    let preceding_comments = get_preceding_siblings(node)
        .filter(|s| s.kind() == "line_comment" || s.kind() == "block_comment");

    for comment in preceding_comments {
        let text = comment.text();
        if text.starts_with("///") || text.starts_with("/**") {
            return CheckResult::Present;
        }
    }

    CheckResult::Missing
}
```

### DOCTEST Check

**Rule:** Doc comments contain code blocks.

```rust
pub fn check_doctest_rust(node: &TrackedNode, source: &str) -> CheckResult {
    if check_doc_comment_rust(node, source) == CheckResult::Missing {
        return CheckResult::Missing;
    }

    let doc_text = extract_doc_comments(node, source);
    if doc_text.contains("```") {
        CheckResult::Present
    } else {
        CheckResult::Missing
    }
}
```

### TYPECHECK Check (No-op)

```rust
pub fn check_typecheck_rust(_node: &TrackedNode, _source: &str) -> CheckResult {
    // Rust enforces types at compile time
    CheckResult::Present
}
```

---

## Test Fixtures

### Python Fixtures

```python
# tests/fixtures/python/with_docstring.py
class Documented:
    """This class has a docstring."""
    pass

# tests/fixtures/python/no_docstring.py
class Undocumented:
    pass

# tests/fixtures/python/with_doctest.py
def add(a, b):
    """Add two numbers.

    >>> add(1, 2)
    3
    """
    return a + b

# tests/fixtures/python/typed_function.py
def typed(x: int, y: str) -> bool:
    return True
```

### Rust Fixtures

```rust
// tests/fixtures/rust/with_doc.rs
/// This struct has documentation.
pub struct Documented {}

// tests/fixtures/rust/no_doc.rs
pub struct Undocumented {}

// tests/fixtures/rust/with_doctest.rs
/// Example function
///
/// ```rust
/// let x = example();
/// ```
pub fn example() {}
```

---

## Acceptance Criteria

### Python

- [ ] DOCSTRING: Detect presence/absence of docstring
- [ ] DOCTEST: Detect `>>>` in docstrings
- [ ] TYPECHECK: Detect type annotations on functions
- [ ] Handle edge cases (decorators, nested classes)
- [ ] <5% false positive rate on test corpus

### Rust

- [ ] DOCSTRING: Detect `///` and `/** */` doc comments
- [ ] DOCTEST: Detect code blocks in doc comments
- [ ] TYPECHECK: Always passes (no-op)
- [ ] Handle multiple consecutive doc comments as one block

---

## Deliverables

1. `checks/registry.rs` - Check registry pattern
2. `checks/docstring.rs` - DOCSTRING implementations
3. `checks/doctest.rs` - DOCTEST implementations
4. `checks/typecheck.rs` - TYPECHECK implementations
5. Test fixtures for Python and Rust
6. Integration tests validating check accuracy

## Definition of Done

- [ ] All structural checks implemented
- [ ] Test fixtures cover edge cases
- [ ] False positive rate measured and documented
- [ ] Rules documented in rustdoc
- [ ] No clippy warnings
