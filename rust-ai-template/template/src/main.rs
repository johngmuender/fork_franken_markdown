//! Thin shim for the long-name binary. All logic lives in `@crate_name@::cli`
//! so no source file is shared across build targets.
fn main() -> std::process::ExitCode {
    @crate_name@::cli::main()
}
