use chronos_dsl::compile_dsl;
use std::env;
use std::fs;

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 2 {
        eprintln!("Usage: chronos_dslc <file.cdsl> [--emit-asm] [--emit-lean] [--check]");
        std::process::exit(2);
    }
    let path = &args[1];
    let emit_asm = args.iter().any(|a| a == "--emit-asm");
    let emit_lean = args.iter().any(|a| a == "--emit-lean");
    let src = fs::read_to_string(path).unwrap_or_else(|e| {
        eprintln!("Error reading {path}: {e}");
        std::process::exit(1);
    });
    match compile_dsl(&src) {
        Ok(cp) => {
            if emit_asm {
                print!("{}", cp.asm_src);
            } else if emit_lean {
                print!("{}", cp.lean_src);
            } else {
                println!(
                    "OK [chronos_dslc] {} (lane {}, {} Hz, {} words, {} certified timing blocks)",
                    cp.name,
                    cp.lane,
                    cp.clock_hz,
                    cp.assembled.words.len(),
                    cp.timings.len()
                );
            }
        }
        Err(e) => {
            eprintln!("FAIL [chronos_dslc] {path}: {e}");
            std::process::exit(1);
        }
    }
}
