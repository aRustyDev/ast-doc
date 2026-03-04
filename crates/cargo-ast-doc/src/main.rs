fn main() {
    // Skip "ast-doc" when invoked as `cargo ast-doc`
    let args: Vec<String> = std::env::args().collect();
    let _args = if args.get(1).map(|s| s.as_str()) == Some("ast-doc") {
        &args[2..]
    } else {
        &args[1..]
    };

    println!("cargo-ast-doc v{}", ast_doc::version());
}
