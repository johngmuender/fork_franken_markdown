//! The `@bin_name@` command surface. Hand-rolled std-only argument handling keeps
//! the scaffold dependency-free; swap in `clap` (behind the `cli` feature) when
//! the surface outgrows this.
//!
//! Contract (enforced by scripts/e2e + scripts/check-determinism.sh):
//!   - stdout is data, stderr is diagnostics.
//!   - `capabilities --json` / `doctor --json` emit the deterministic contract.
//!   - exit codes come from `crate::contract::exit`.

use crate::contract::{self, exit};
use std::io::Write;
use std::process::ExitCode;

fn print_help() {
    // Help goes to stdout for a bare/`--help` invocation (it's the requested
    // output), but never blocks.
    println!(
        "@bin_name@ {v} — @description@\n\n\
         USAGE:\n    \
         @bin_name@ <command> [flags]\n\n\
         COMMANDS:\n    \
         hello [NAME]         print a greeting (the placeholder engine call)\n    \
         capabilities --json  print the machine-readable capability contract\n    \
         doctor --json        print subsystem health\n    \
         robot-docs guide     print the in-tool agent guide\n\n\
         GLOBAL FLAGS:\n    \
         --json               machine-readable output where supported\n    \
         --no-color           disable decorative color (also honors NO_COLOR/CI)\n    \
         -h, --help           print this help\n",
        v = contract::VERSION
    );
}

/// Entry point shared by both binary shims. Returns a process exit code.
pub fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    from_args(&args)
}

/// Testable core: dispatch on an already-collected argument list.
pub fn from_args(args: &[String]) -> ExitCode {
    let has_flag = |name: &str| args.iter().any(|a| a == name);

    // Bare invocation, or explicit help: print help and exit success.
    if args.is_empty() || has_flag("-h") || has_flag("--help") {
        print_help();
        return code(exit::OK);
    }

    match args[0].as_str() {
        "capabilities" => {
            print!("{}", contract::capabilities_json());
            flush_stdout()
        }
        "doctor" => {
            print!("{}", contract::doctor_json());
            flush_stdout()
        }
        "robot-docs" => {
            if args.get(1).map(String::as_str) == Some("guide") {
                print!("{}", contract::robot_docs_guide());
                flush_stdout()
            } else {
                eprintln!("@bin_name@: robot-docs needs a subcommand: `robot-docs guide`");
                code(exit::USAGE)
            }
        }
        "hello" => {
            let name = args.get(1).cloned().unwrap_or_default();
            println!("{}", crate::greeting(&name));
            code(exit::OK)
        }
        other => {
            eprintln!("@bin_name@: unknown command '{other}'. Run `@bin_name@ --help` for usage.");
            code(exit::USAGE)
        }
    }
}

fn flush_stdout() -> ExitCode {
    match std::io::stdout().flush() {
        Ok(()) => code(exit::OK),
        Err(_) => code(exit::WRITE),
    }
}

fn code(n: i32) -> ExitCode {
    // ExitCode only carries a u8; our stable codes fit.
    ExitCode::from(n as u8)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn run(args: &[&str]) -> ExitCode {
        from_args(&args.iter().map(|s| s.to_string()).collect::<Vec<_>>())
    }

    #[test]
    fn bare_and_help_succeed() {
        assert_eq!(format!("{:?}", run(&[])), format!("{:?}", code(exit::OK)));
        assert_eq!(
            format!("{:?}", run(&["--help"])),
            format!("{:?}", code(exit::OK))
        );
    }

    #[test]
    fn unknown_command_is_usage_error() {
        assert_eq!(
            format!("{:?}", run(&["bogus"])),
            format!("{:?}", code(exit::USAGE))
        );
    }

    #[test]
    fn contract_commands_succeed() {
        assert_eq!(
            format!("{:?}", run(&["capabilities", "--json"])),
            format!("{:?}", code(exit::OK))
        );
        assert_eq!(
            format!("{:?}", run(&["doctor", "--json"])),
            format!("{:?}", code(exit::OK))
        );
    }
}
