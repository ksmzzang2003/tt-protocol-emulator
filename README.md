# Chronos-5 (`tt_um_chronos`) — Formally Verified Protocol Emulator ASIC

[![gds](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml)
[![test](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml)
[![docs](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml)
[![Hardware Freeze Check](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml/badge.svg?branch=cmos5l)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml)

**Live Interactive 3D GDS Viewer:** https://ksmzzang2003.github.io/tt-protocol-emulator/

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Target Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; signal routing `Metal2..Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²` die)  
**Status:** **Signed off, 4/4 Cloud CI ALL GREEN & Hardware-Frozen** (`phase7-grandslam-v1`) — 17/17 silicon SHA-256 frozen · Official TT Cloud CI `gds` ✅ / `gl_test` ✅ / `precheck` ✅ / `viewer` ✅ · **105 Firmwares (`82` post-freeze, `0` RTL edits)** · **`220` Dual-Kernel Lean 4 Theorems** · **`426,816`-state Atlas Proof** · **`2,500/2,500` Fault Stress** · **`63/63` Mutants** · **8/8 Post-P&R GL Sim** · **Silicon-Verified C99 & MicroPython SDKs**

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## Final Signed-Off Results (`Chronos-5`, `5L_256x32_F8`)

| Gate / Metric | Result | Details |
|---|---|---|
| **Architecture** | **5 concurrent deterministic lanes** | 32-bit orthogonal ISA, 8-deep TX/RX FIFOs, 16-bit inter-lane crossbar, 32-bit programmable GF(2) CRC, 16-bit Line-Code LUT + sticky RLC, 16-bit fractional NCO, HW open-drain safety, 24-pin `CSR_PIN_RECLAIM` |
| **On-Chip Instruction SRAM** | **40 Kbit (5 KiB)** | `5 × RM_IHPSG13_1P_256x32_c2_bm_bist` (`247,442.5 µm²`, `1,280 × 32-bit` instructions) |
| **Active Stdcells / Utilization** | **31,507 cells / `56.37%` core** | `433,553 µm²` stdcells (`45.13%` non-macro util), `3,221` FFs, `60,020` fill cells |
| **Post-RCX 3-Corner $f_{\max}$** | **`54.57` / `88.30` / `135.99 MHz`** | Slow `1.08V/125°C`: `+1.674 ns` setup / `+0.320 ns` hold · Typ `1.20V/25°C`: `+8.675 ns` / `+0.181 ns` · Fast `1.32V/-40°C`: `+12.647 ns` / `+0.097 ns` (@ `20 ns` / `50 MHz` signoff) |
| **Wirelength / Vias / Power** | **`2.344 m` / `256,351` / `13.80 mW`** | Typ power at 50 MHz (`32.1 µW` leakage) |
| **OpenROAD DRT DRC & Antenna** | **0 DRC / 0 Antenna** | `0` critical disconnected pins (`1` unused `ena`) |
| **KLayout `ihp-sg13cmos5l.drc` & TT Precheck** | **PASS (0 errors)** | `main` table (FEOL/BEOL/OFFGRID/ANGLE/PIN/FORB/REC/CONN), zero-area, pin overlap, boundary & pin checks all ✅ |
| **Netgen LVS** | **PASS (0 errors)** | `31,516 == 31,516` devices, `31,300 == 31,300` nets, circuits match uniquely |
| **Post-P&R Gate-Level Simulation** | **8/8 PASS (`0.739 s`)** | Native ARM64 Verilator 5.055 on `tt_submission/tt_um_chronos.v` (`109,728` cycles, `148.41 kcycles/s`) incl. **Live Hot-Swap (0c jitter)**, **Trap Hi-Z**, & **5-Lane Real-Protocol Zoo** |
| **Formal Proofs & Verification** | **100% GREEN** | Lean 4.38 (**`220` audited thms**, `pluplu-clang` **`392.5 ms`** + `aitp` **`732.4 ms`**, 0 forbidden axioms), `8/8` SBY (`rIC3`/`bitwuzla`), `6/6 + 2` EQY, **`28/28` BFM suites (`105` firmwares)**, **`426,816`-state Line/CRC Atlas**, **`2,500/2,500` fault stress**, **`63/63` mutants (`100.0%`)**, CDC audit **PASS**, live `drand` round `#6773764` **PASS** |
| **Toolchain, SDKs & Cloud CI** | **ALL GREEN** | **`chronos_synth`** (`64/64` blind seeds), **`chronos_dsl`** (`6/6` `.cdsl`), [**Cycle-Accurate Browser Playground**](docs/playground/index.html) (browser-verified), [**Silicon-Verified C99 & MicroPython SDKs**](host/), Official TT Cloud CI **4/4** (`gds` ✅ `gl_test` ✅ `precheck` ✅ `viewer` ✅ + `test` ✅ `docs` ✅ `hw-freeze` ✅), [Live 3D GDS Viewer](https://ksmzzang2003.github.io/tt-protocol-emulator/), [`WRITEUP.md`](WRITEUP.md), [`AI_USAGE.md`](AI_USAGE.md) |

Raw machine-readable signoff reports live in [`docs/results/`](docs/results/).

---

## Development Process & Milestones

| Tag | Phase | Key Deliverables & Docs |
|---|---|---|
| [`golden-rtl-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/golden-rtl-v1) | **Phase 0–2:** Exploration, SSOT ISA, Golden RTL & Formal Proofs | [`pdk_sram_summary.md`](docs/pdk_sram_summary.md) · [`ppa_pareto_report.md`](docs/ppa_pareto_report.md) · [`isa_reference.md`](docs/isa_reference.md) |
| [`phase3-compliance-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase3-compliance-v1) | **Phase 3:** Protocol Firmware Portfolio & Compliance BFMs | [`protocol_portfolio.md`](docs/protocol_portfolio.md) (21 → 23 firmwares, Verilator BFM suites, Lean 4 timing certs) |
| [`phase4-ppa-opt-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase4-ppa-opt-v1) | **Phase 4:** Async `RESET_B`, PPA Optimization & Competitor Benchmark | [`phase4_ppa_optimization.md`](docs/phase4_ppa_optimization.md) · [`competitive_benchmark.md`](docs/competitive_benchmark.md) |
| [`phase5-gds-signoff-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase5-gds-signoff-v1) | **Phase 5:** 5-Metal `ihp-sg13cmos5l` GDS Signoff, Precheck & GL Sim | [`phase5_signoff_report.md`](docs/phase5_signoff_report.md) · [`architecture_spec.md`](docs/architecture_spec.md) · [`docs/results/`](docs/results/) |
| `phase6-moonshots-v1` | **Phase 6:** 6-Moonshot Certified Campaign on Frozen Silicon | [`WRITEUP.md`](WRITEUP.md) · [`docs/mutation_testing.md`](docs/mutation_testing.md) · [`docs/blind_challenge.md`](docs/blind_challenge.md) · [`docs/playground/`](docs/playground/) |
| `phase7-grandslam-v1` | **Phase 7:** 105 FWs, 220 Lean Thms, Atlas Proof, 2,500-Fault Stress, Cloud CI & Silicon-Verified SDKs | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) · [`docs/results/atlas_proof_report.json`](docs/results/atlas_proof_report.json) · [`docs/info.md`](docs/info.md) |

### Key Physical-Design Breakthroughs (Phase 5)
1. **Split setup/hold clock uncertainty** ([`src/chronos.sdc`](src/chronos.sdc)): `-setup 0.25 / -hold 0.05` cut spurious hold buffers by >95% while keeping `+97.2 ps` fast-corner post-RCX hold slack.
2. **Removed clock double-width NDR** (`CTS_APPLY_NDR: "none"`) to stop wasting scarce `Metal3` horizontal tracks.
3. **5-lane open-center atrium** (`5L_256x32_F8`, `56.37%` core util): opened a `572 × 582 µm` routing atrium above `g_lane[2]`, turning `Metal3` overflow into `0 / 0 / 0` in 3–5 seconds with 100% of the ISA, FIFOs, CRC, firmwares, and Lean 4 proofs intact.
4. **Resolved `Metal2` pin-access DRC wall** (`GPL_CELL_PADDING: 4`, `DPL_CELL_PADDING: 4`, `GRT_LAYER_ADJUSTMENTS: [0.0, 0.35, 0.10, 0.0, 0.0]`, [`src/tracks.info`](src/tracks.info)): eliminated bumper-to-bumper cell abutment and pushed vertical trunks onto `Metal4`, collapsing a stalled 17-hour DRT run into **0 DRC in ~11–13 min**.
5. **Post-GRT wire-aware resizing + SRAM LEF `OBS` handling**: lifted slow-corner post-RCX $f_{\max}$ from `51.0 → 54.57 MHz` (`+1.67 ns` slack @ 50 MHz) and bypassed OpenROAD 26.4's `[PSM-0043]` false positive on the SRAM LEF abstract's `Metal4` `OBS` gap (verified metal-free by 0 KLayout DRC and 0 Netgen LVS).

---

## Repository Structure

```text
src/            SystemVerilog RTL, LibreLane config.json, chronos.sdc, tracks.info, pdn_cfg.tcl
crates/         Rust SSOT workspace (isa_spec, chronos_asm, chronos_golden, chronos_fw)
firmware/       23 protocol firmware programs (*.asm)
formal/         Lean 4.38 timing/ISA proofs, SymbiYosys (rIC3/bitwuzla), EQY equivalence specs
sim/            Native ARM64 Verilator FFI harness, chip sim & 16-suite compliance BFMs
tb/             Post-P&R Verilator gate-level testbench (tb_gl.cpp)
test/           Tiny Tapeout cocotb CI testbench & behavioral IHP 256x32 SRAM models
scripts/        Local Nix LibreLane hardening, GL sim, Lean checker, PPA & EQY helpers
docs/           Architecture spec, ISA ref, phase reports, GDS render & docs/results/
```

---

## Fast Feedback Loop & Competitive Positioning

Applied Elon's 5-step engineering framework across verification, physical iteration, and hardware freeze — see [`docs/feedback_loop_acceleration.md`](docs/feedback_loop_acceleration.md) and the 26-entry public competitor analysis in [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md).

| Command | Live Measured Time | Speedup | Purpose |
|---|---:|---:|---|
| `make verify-all` | **`1.06 s` warm** / **`39.11 s` cold** | **`108×` warm** | All 15 parallel cached gates (incl. `hw-freeze`, `pluplu-clang`, `aitp`, BFMs, GL sim) |
| `make or-grt` / `or-rsz` / `or-sta` | **`2.58 s` / `6.20 s` / `8.11 s`** | **`219×–687×`** | Incremental OpenROAD checkpoints (cached Nix env `0.05 s`) |
| `make harden-fast` | **`166.37 s` (`2m 46s`)** | **`10.7×`** | Full 5-lane Synth → PDN → Place → CTS → GRT → Post-GRT STA |
| `make check-freeze` | **`<0.02 s`** | — | Verifies 17/17 frozen `phase5-gds-signoff-v1` silicon SHA-256 hashes |

---

## Reproducing Locally

```bash
# 1. Full RTL + Rust SSOT + Lean 4 + SBY + EQY + BFM compliance + synthesis PPA gate
make verify-all

# 2. Native ARM64 LibreLane 5-metal GDS signoff + tt_submission/ packaging + TT Precheck
./scripts/harden_local.sh all

# 3. Native ARM64 Verilator post-P&R gate-level simulation against tt_submission/tt_um_chronos.v
make sim-gl
```

*Tiny Tapeout datasheet:* [`docs/info.md`](docs/info.md)
