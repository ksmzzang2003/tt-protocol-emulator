use std::env;
use std::fs;
use std::path::PathBuf;

fn main() {
    let check_only = env::args().any(|a| a == "--check");
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .parent()
        .unwrap()
        .parent()
        .unwrap()
        .to_path_buf();

    let svh_defs = isa_spec::generate_svh_defs();
    let outputs = [
        (root.join("src/gen/chronos_isa_pkg.sv"), isa_spec::generate_sv_pkg()),
        (root.join("src/gen/chronos_isa_defs.svh"), svh_defs.clone()),
        (root.join("src/chronos_isa_defs.svh"), svh_defs),
        (root.join("formal/lean/Chronos/ISADefs.lean"), isa_spec::generate_lean_defs()),
        (root.join("docs/isa_reference.md"), isa_spec::generate_md_doc()),
    ];

    let mut drift = false;
    for (path, content) in outputs {
        if check_only {
            match fs::read_to_string(&path) {
                Ok(existing) if existing == content => {
                    println!("OK   [codegen] {} is up to date", path.display());
                }
                _ => {
                    eprintln!("FAIL [codegen] {} is out of date — run chronos_codegen", path.display());
                    drift = true;
                }
            }
        } else {
            if let Some(parent) = path.parent() {
                fs::create_dir_all(parent).unwrap();
            }
            fs::write(&path, content).unwrap();
            println!("WROTE {}", path.display());
        }
    }

    if drift {
        std::process::exit(1);
    }
}
