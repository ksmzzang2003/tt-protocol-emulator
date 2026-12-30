use std::env;
use std::path::{Path, PathBuf};
use std::process::Command;

fn sha256_inputs(files: &[PathBuf]) -> String {
    let mut cmd = Command::new("/usr/bin/shasum");
    cmd.args(["-a", "256"]);
    for f in files {
        cmd.arg(f);
    }
    let out = cmd.output().expect("failed to run shasum");
    assert!(out.status.success(), "shasum failed");
    let mut digest_cmd = Command::new("/usr/bin/shasum");
    digest_cmd.args(["-a", "256"]);
    use std::io::Write;
    let mut child = digest_cmd
        .stdin(std::process::Stdio::piped())
        .stdout(std::process::Stdio::piped())
        .spawn()
        .expect("failed to spawn shasum");
    child.stdin.as_mut().unwrap().write_all(&out.stdout).unwrap();
    let final_out = child.wait_with_output().unwrap();
    String::from_utf8(final_out.stdout)
        .unwrap()
        .split_whitespace()
        .next()
        .unwrap()
        .to_string()
}

fn build_verilated_lib(
    verilator: &Path,
    verilator_root: &Path,
    out_dir: &Path,
    lib_name: &str,
    top_module: &str,
    inc_dir: Option<&Path>,
    sv_files: &[PathBuf],
    defines: &[&str],
    extra_flags: &[&str],
    bridge_cpp: &Path,
    extra_hash_files: &[PathBuf],
) {
    let lib_path = out_dir.join(format!("lib{lib_name}.a"));
    let stamp_path = out_dir.join(format!("{lib_name}.sha256"));
    let force = env::var("FORCE_VERIFY").as_deref() == Ok("1");

    let mut hash_files: Vec<PathBuf> = sv_files.to_vec();
    hash_files.push(bridge_cpp.to_path_buf());
    hash_files.extend_from_slice(extra_hash_files);
    hash_files.sort();
    hash_files.dedup();
    let digest = sha256_inputs(&hash_files);

    if !force && lib_path.is_file() && stamp_path.is_file() {
        if std::fs::read_to_string(&stamp_path).unwrap_or_default().trim() == digest {
            println!("cargo:rustc-link-lib=static={lib_name}");
            return;
        }
    }

    let obj_dir = out_dir.join(format!("obj_{lib_name}"));
    let _ = std::fs::remove_dir_all(&obj_dir);

    let mut cmd = Command::new(verilator);
    cmd.args([
        "--cc",
        "--O3",
        "--x-assign",
        "fast",
        "--x-initial",
        "fast",
        "--noassert",
        "--top-module",
        top_module,
        "--Mdir",
        obj_dir.to_str().unwrap(),
    ]);
    if let Some(inc) = inc_dir {
        cmd.arg(format!("-I{}", inc.display()));
    }
    for d in defines {
        cmd.arg(format!("-D{d}"));
    }
    for fl in extra_flags {
        cmd.arg(fl);
    }
    for f in sv_files {
        cmd.arg(f);
    }
    let st = cmd.status().expect("failed to invoke verilator");
    assert!(st.success(), "verilator failed for {top_module}");

    let mut cpp_files = vec![
        bridge_cpp.to_path_buf(),
        verilator_root.join("include/verilated.cpp"),
        verilator_root.join("include/verilated_threads.cpp"),
    ];
    for entry in std::fs::read_dir(&obj_dir).unwrap() {
        let p = entry.unwrap().path();
        if p.extension().and_then(|e| e.to_str()) == Some("cpp") {
            cpp_files.push(p);
        }
    }
    cpp_files.sort();
    cpp_files.dedup();

    let jobs: Vec<(usize, PathBuf, PathBuf)> = cpp_files
        .iter()
        .enumerate()
        .map(|(idx, cpp)| {
            let obj = out_dir.join(format!(
                "{lib_name}_{idx}_{}.o",
                cpp.file_stem().unwrap().to_str().unwrap()
            ));
            (idx, cpp.clone(), obj)
        })
        .collect();

    let n_workers = std::thread::available_parallelism()
        .map(|n| n.get())
        .unwrap_or(4)
        .min(jobs.len().max(1));

    let inc_obj = obj_dir.to_str().unwrap().to_string();
    let inc_vl = verilator_root.join("include").to_str().unwrap().to_string();
    let inc_vltstd = verilator_root.join("include/vltstd").to_str().unwrap().to_string();

    let chunk_size = (jobs.len() + n_workers - 1) / n_workers;
    std::thread::scope(|s| {
        for chunk in jobs.chunks(chunk_size) {
            let inc_obj = &inc_obj;
            let inc_vl = &inc_vl;
            let inc_vltstd = &inc_vltstd;
            s.spawn(move || {
                for (_, cpp, obj) in chunk {
                    let st = Command::new("clang++")
                        .args([
                            "-std=c++20",
                            "-O3",
                            "-mcpu=apple-m4",
                            "-DNDEBUG",
                            "-DVL_TIME_CONTEXT",
                            "-c",
                            "-I",
                            inc_obj,
                            "-I",
                            inc_vl,
                            "-I",
                            inc_vltstd,
                            cpp.to_str().unwrap(),
                            "-o",
                            obj.to_str().unwrap(),
                        ])
                        .status()
                        .expect("failed to invoke clang++");
                    assert!(st.success(), "clang++ failed on {}", cpp.display());
                }
            });
        }
    });

    let _ = std::fs::remove_file(&lib_path);
    let mut ar = Command::new("ar");
    ar.args(["rcs", lib_path.to_str().unwrap()]);
    for (_, _, o) in &jobs {
        ar.arg(o);
    }
    let st = ar.status().expect("failed to invoke ar");
    assert!(st.success(), "ar failed for {lib_name}");

    std::fs::write(&stamp_path, format!("{digest}\n")).unwrap();
    println!("cargo:rustc-link-lib=static={lib_name}");
}

fn main() {
    let manifest_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());
    let root = manifest_dir.parent().unwrap();
    let out_dir = PathBuf::from(env::var("OUT_DIR").unwrap());

    let verilator = root.join(".tools/oss-cad-suite/bin/verilator");
    let vroot_out = Command::new(&verilator)
        .args(["--getenv", "VERILATOR_ROOT"])
        .output()
        .expect("failed to execute verilator --getenv VERILATOR_ROOT");
    assert!(vroot_out.status.success());
    let verilator_root = PathBuf::from(String::from_utf8(vroot_out.stdout).unwrap().trim());

    let src_dir = root.join("src");
    let sram_dir = root.join("test/sram_model");
    let sram_core = sram_dir.join("RM_IHPSG13_1P_core_behavioral_bm_bist.v");
    let sram_256x32 = sram_dir.join("RM_IHPSG13_1P_256x32_c2_bm_bist.v");
    let isa_defs = src_dir.join("chronos_isa_defs.svh");

    let rtl_lane_files = vec![
        sram_core.clone(),
        sram_256x32.clone(),
        src_dir.join("chronos_fifo.sv"),
        src_dir.join("chronos_crc32.sv"),
        src_dir.join("chronos_line_unit.sv"),
        src_dir.join("chronos_lane.sv"),
    ];
    let rtl_chip_files = vec![
        sram_core,
        sram_256x32,
        src_dir.join("chronos_fifo.sv"),
        src_dir.join("chronos_crc32.sv"),
        src_dir.join("chronos_line_unit.sv"),
        src_dir.join("chronos_lane.sv"),
        src_dir.join("chronos_xbar.sv"),
        src_dir.join("chronos_host_spi.sv"),
        src_dir.join("chronos_pin_matrix.sv"),
        src_dir.join("tt_um_chronos.sv"),
    ];

    for f in &rtl_chip_files {
        println!("cargo:rerun-if-changed={}", f.display());
    }
    println!("cargo:rerun-if-changed={}", isa_defs.display());
    println!("cargo:rerun-if-changed={}", src_dir.join("smoke_lane.sv").display());
    println!("cargo:rerun-if-changed={}", manifest_dir.join("csrc/smoke_bridge.cpp").display());
    println!("cargo:rerun-if-changed={}", manifest_dir.join("csrc/lane_bridge.cpp").display());
    println!("cargo:rerun-if-changed={}", manifest_dir.join("csrc/chip_bridge.cpp").display());
    println!("cargo:rerun-if-env-changed=FORCE_VERIFY");

    println!("cargo:rustc-link-search=native={}", out_dir.display());

    // 1. Phase 0 smoke_lane benchmark library
    build_verilated_lib(
        &verilator,
        &verilator_root,
        &out_dir,
        "smoke_verilated",
        "smoke_lane",
        None,
        &[src_dir.join("smoke_lane.sv")],
        &[],
        &[],
        &manifest_dir.join("csrc/smoke_bridge.cpp"),
        &[],
    );

    let common_flags = [
        "--no-timing",
        "-Wno-STMTDLY",
        "-Wno-TIMESCALEMOD",
        "-Wno-UNUSEDSIGNAL",
        "-Wno-UNDRIVEN",
        "-Wno-PINCONNECTEMPTY",
        "-Wno-DECLFILENAME",
        "-Wno-UNUSEDPARAM",
    ];

    // 2. Production chronos_lane + real foundry 256x32 SRAM
    build_verilated_lib(
        &verilator,
        &verilator_root,
        &out_dir,
        "lane_verilated",
        "chronos_lane",
        Some(&src_dir),
        &rtl_lane_files,
        &["SIM", "FUNCTIONAL"],
        &common_flags,
        &manifest_dir.join("csrc/lane_bridge.cpp"),
        std::slice::from_ref(&isa_defs),
    );

    // 3. Full 5-lane tt_um_chronos + 5x real foundry 256x32 SRAM
    build_verilated_lib(
        &verilator,
        &verilator_root,
        &out_dir,
        "chip_verilated",
        "tt_um_chronos",
        Some(&src_dir),
        &rtl_chip_files,
        &["SIM", "FUNCTIONAL"],
        &common_flags,
        &manifest_dir.join("csrc/chip_bridge.cpp"),
        std::slice::from_ref(&isa_defs),
    );

    println!("cargo:rustc-link-lib=dylib=c++");
}