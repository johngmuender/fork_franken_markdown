//! Thin shim for the short `@bin_name@` binary — what humans and agents actually
//! type. All logic lives in `@crate_name@::cli`.
fn main() -> std::process::ExitCode {
    @crate_name@::cli::main()
}
