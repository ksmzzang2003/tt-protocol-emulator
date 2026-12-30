# AI Usage Disclosure

This project (**Chronos-5**, `tt_um_chronos`) was developed with AI-assisted engineering (Google Antigravity / Gemini models) under continuous human direction, review, and hard automated verification gates.

## Scope of AI Assistance
- **Architecture & RTL iteration:** Drafting and refactoring SystemVerilog modules (`src/*.sv`), testbenches (`tb/tb_gl.cpp`), and OpenROAD/LibreLane TCL/Python scripts while the human engineer owned hardware requirements, signoff criteria, and tool execution decisions.
- **Verification, Formal Proofs & Tooling:** Authoring Rust crates (`isa_spec`, `chronos_asm`, `chronos_golden`, `chronos_fw`, `chronos_synth`, `chronos_dsl`), Lean 4 timing certificate generators (`chronos_certgen`), SymbiYosys formal properties, mutation-testing scripts, CDC audit scripts, and the browser playground/SDKs.
- **Documentation & Competitive Analysis:** Drafting benchmark tables, writeups, and firmware documentation strictly grounded in live tool outputs.

## Independent Machine Verification (Zero Trust in AI Claims)
Every AI-generated artifact in this repository is checked by independent, deterministic, non-AI verification engines before acceptance:
1. **Cryptographic Hardware Freeze:** `scripts/check_hardware_freeze.sh` verifies SHA-256 digests of all 17 signed-off silicon files against `phase5-gds-signoff-v1`.
2. **Physical Signoff:** OpenROAD, KLayout, Magic, Netgen LVS (`31,516` devices / `31,300` nets), 3-corner Post-RCX STA, and official Tiny Tapeout Precheck (`0` DRC / `0` Antenna / `0` LVS).
3. **Formal Hardware Proofs:** SymbiYosys (`bitwuzla` BMC + `rIC3` unbounded induction) across all 6 RTL blocks.
4. **Dual Independent Lean 4 Proof Kernels:** All generated and synthesized timing certificates checked by BOTH `pluplu-clang` and `aitp`, with explicit `#print axioms` audits forbidding `sorryAx`, `Lean.ofReduceBool`, and `Lean.trustCompiler`.
5. **Post-P&R Gate-Level Simulation:** Native ARM64 Verilator running 8/8 full-chip tests (`109,728` cycles) on `tt_submission/tt_um_chronos.v`.
6. **External Blind Testing:** Live `api.drand.sh` public randomness beacon strictly post-freeze.
