//! `splice_bench`: Live 4-Scenario Blood-Inspired Incremental Dependency-Spliced Benchmark.
//!   (a) Cold full verification (all 5 DAG nodes)
//!   (b) Warm no-op (0/5 nodes run, target < 2 ms)
//!   (c) 1-flagship edit splice (invalidates ONLY `verilator_flagships`)
//!   (d) 1-Lean-module edit splice (invalidates ONLY `lean_chronosmin` -> `pluplu-clang`)

use chronos_splice::*;
use std::path::{Path, PathBuf};

fn build_repo_dag(root: &Path) -> Vec<Node> {
    let r = root.display();
    vec![
        Node {
            id: "lint_top",
            effect: Effect::Lint,
            inputs: vec![
                root.join("src/chronos_tta_lane.sv"),
                root.join("src/chronos_crc32.sv"),
                root.join("src/chronos_line_unit.sv"),
                root.join("src/tt_um_chronos.sv"),
            ],
            deps: vec![],
            shell_cmd: format!(
                "{r}/.tools/oss-cad-suite/bin/verilator --lint-only -Wall -Wno-TIMESCALEMOD -Wno-PINCONNECTEMPTY -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM -I{r}/src {r}/src/chronos_sram_bb.v {r}/src/chronos_fifo.sv {r}/src/chronos_crc32.sv {r}/src/chronos_line_unit.sv {r}/src/chronos_tta_lane.sv {r}/src/chronos_xbar.sv {r}/src/chronos_host_spi.sv {r}/src/chronos_pin_matrix.sv {r}/src/tt_um_chronos.sv --top-module tt_um_chronos >/dev/null"
            ),
            cwd: root.to_path_buf(),
        },
        Node {
            id: "sby_tta_safe",
            effect: Effect::SbyProof,
            inputs: vec![root.join("formal/sby/tta_lane_safe.sby")],
            deps: vec!["lint_top"],
            shell_cmd: format!("source {r}/env.sh >/dev/null && {r}/.tools/oss-cad-suite/bin/sby -f tta_lane_safe.sby prove >/dev/null"),
            cwd: root.join("formal/sby"),
        },
        Node {
            id: "simd_check",
            effect: Effect::SimdCheck,
            inputs: vec![
                root.join("crates/chronos_simd64/src/lib.rs"),
                root.join("crates/chronos_tta/src/lib.rs"),
            ],
            deps: vec![],
            shell_cmd: format!("{r}/target/release/simd64_bench >/dev/null"),
            cwd: root.to_path_buf(),
        },
        Node {
            id: "verilator_flagships",
            effect: Effect::VerilatorFlagship,
            inputs: vec![
                root.join("crates/chronos_tta/src/flagships.rs"),
                root.join("crates/chronos_tta/src/lib.rs"),
            ],
            deps: vec!["lint_top"],
            shell_cmd: format!("{r}/target/release/tta_verify {r}/build/tta_verilator/tta_lane_sim {r}/build/tta_verilator/tta_chip_sim >/dev/null"),
            cwd: root.to_path_buf(),
        },
        Node {
            id: "lean_chronosmin",
            effect: Effect::LeanCheck,
            inputs: vec![root.join("formal/lean/ChronosMin.lean")],
            deps: vec![],
            shell_cmd: format!(
                "{} -j 8 {r}/build/chronosmin.ndjson >/dev/null",
                std::env::var("PLUPLU_BIN").unwrap_or_else(|_| format!(
                    "{}/lean_kernel_arena/baselines/pluplu/build/pluplu-clang",
                    std::env::var("HOME").unwrap_or_default()
                ))
            ),
            cwd: root.to_path_buf(),
        },
    ]
}

fn format_scenario(label: &str, r: &RunReport) -> String {
    let nodes: Vec<String> = r.details.iter().map(|d| {
        format!(
            "{{\"id\":\"{}\",\"effect\":\"{}\",\"ran\":{},\"ms\":{:.3}}}",
            d.id, d.effect, d.ran, d.ms
        )
    }).collect();
    format!(
        "  \"{}\": {{\n    \"nodes_run\": {},\n    \"nodes_cached\": {},\n    \"wall_ms\": {:.3},\n    \"nodes\": [{}]\n  }}",
        label, r.nodes_run, r.nodes_cached, r.wall_ms, nodes.join(", ")
    )
}

fn print_report(label: &str, r: &RunReport) {
    let ran_ids: Vec<&str> = r.details.iter().filter(|d| d.ran).map(|d| d.id).collect();
    println!(
        "  [{:16}] ran={}/{} cached={} | wall={:8.3} ms | executed={:?}",
        label, r.nodes_run, r.nodes_run + r.nodes_cached, r.nodes_cached, r.wall_ms, ran_ids
    );
}

fn main() {
    let root = std::env::current_dir().expect("cwd");
    let dag = build_repo_dag(&root);
    let cache_path = root.join("build/splice_cache.json");
    let _ = std::fs::remove_file(&cache_path);
    let mut cache = SpliceCache::load(&cache_path);

    println!("=== Chronos-Splice Live 4-Scenario Incremental Verification Benchmark ===");

    // (a) Cold full verification (5/5 nodes run)
    let cold = execute_dag(&dag, &mut cache, &[]);
    print_report("cold_full", &cold);
    assert_eq!(cold.nodes_run, 5);

    // (b) Warm no-op (0/5 nodes run!)
    let warm = execute_dag(&dag, &mut cache, &[]);
    print_report("warm_noop", &warm);
    assert_eq!(warm.nodes_run, 0);

    // (c) Simulated 1-flagship edit splice (ONLY `verilator_flagships` runs!)
    let edit_fw: Vec<PathBuf> = vec![root.join("crates/chronos_tta/src/flagships.rs")];
    let s_fw = execute_dag(&dag, &mut cache, &edit_fw);
    print_report("splice_1_fw", &s_fw);
    assert_eq!(s_fw.nodes_run, 1);
    assert!(s_fw.details.iter().any(|d| d.id == "verilator_flagships" && d.ran));

    // (d) Simulated 1-Lean-module edit splice (ONLY `lean_chronosmin` -> `pluplu-clang` runs!)
    let edit_lean: Vec<PathBuf> = vec![root.join("formal/lean/ChronosMin.lean")];
    let s_lean = execute_dag(&dag, &mut cache, &edit_lean);
    print_report("splice_1_lean", &s_lean);
    assert_eq!(s_lean.nodes_run, 1);
    assert!(s_lean.details.iter().any(|d| d.id == "lean_chronosmin" && d.ran));

    let json = format!(
        "{{\n{},\n{},\n{},\n{},\n  \"warm_speedup_vs_cold\": {:.1},\n  \"fw_splice_speedup_vs_cold\": {:.2},\n  \"lean_splice_speedup_vs_cold\": {:.2}\n}}\n",
        format_scenario("cold_full", &cold),
        format_scenario("warm_noop", &warm),
        format_scenario("splice_1_fw", &s_fw),
        format_scenario("splice_1_lean", &s_lean),
        cold.wall_ms / warm.wall_ms.max(0.001),
        cold.wall_ms / s_fw.wall_ms.max(0.001),
        cold.wall_ms / s_lean.wall_ms.max(0.001),
    );
    let out = root.join("docs/results/splice_bench.json");
    std::fs::create_dir_all(out.parent().unwrap()).ok();
    std::fs::write(&out, json).unwrap();
    println!("WROTE {}", out.display());
}
