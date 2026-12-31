# Chronos-6 (`tt_um_chronos`) — Technical Writeup

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; routing `Metal2–Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²`)  
**Tags:** `phase5-gds-signoff-v1` (Chronos-5) · `phase6-moonshots-v1` · `phase7-grandslam-v1` · `phase8-undisputed-v1` · `phase9-chronos51-v1` (Chronos-5.1) · `phase10-architecture-formal-v1` (Chronos-5.2) · **`phase11-chronos6-lean-forge-v1` (Chronos-6: Factored CRC32 `−30.33%` area, 4-State Mealy `LUT16`, Zero-Host Autonomous Meta-Lane DMA `GL Test 9`, `436` Dual-Kernel Lean Thms, `48/48` SBY, `39` Flagships + `73` Archive, `58.47/94.40/146.67 MHz`)**

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## 1. Executive Summary

**Chronos-6** pushes the Chronos architecture past passive host-loaded protocol emulation into **Lean-4-engineered silicon optimization and zero-host autonomous self-synthesis**, while staying grounded in Jane Street's core priorities: **Flexibility & Architecture > Rigorous, Fast Verification > Performance > Area**.

Three architectural breakthroughs define Chronos-6 — delivered with only **+187 net stdcells** over Chronos-5.2 (`36,504` vs `36,317`, `64.71%` core util, **`−45 mm` shorter wirelength**):

1. **Factored Single-XOR `chronos_crc32.sv` (`Chronos.CellForge.crcStep_factored_eq_spec`):** Replaces the unfactored two-path MSB/reflected GF(2) CRC with a single factored XOR step proven universally equivalent in **both Lean 4 and Yosys SAT**. Real `sg13cmos5l` Yosys/ABC synthesis shrinks each engine from **`351` cells / `3,392.78 µm²` → `222` cells / `2,363.86 µm²` (`−36.75%` cells / `−30.33%` area, `−516` cells / `−4,115.66 µm²` chip-wide across 4 lanes)**.
2. **4-State Universal Mealy `LUT16` (`src/chronos_line_unit.sv`):** Adds a single `line_s1_q` FF per lane, backward-compatible with all legacy 2-state LUTs (`lut16[15:4] == 0`) while unlocking all 16 bits for **100BASE-TX MLT-3 (`0x7866`)**, **T1 Bipolar AMI (`0x3CAA`)**, and a **1-cycle 3-tap majority hardware deglitcher (`0xAAE8`)** — verified across **`689,152` Atlas checks** (`524,288` LUT16 + `131,072` RLC + `33,792` CRC steps, `0` err) and proven in Lean 4 (`Chronos.DatapathProofs`).
3. **Zero-Host Autonomous On-Chip Meta-Lane DMA (`dst = 5, 6, 7 -> chronos_host_spi.sv`):** Exposes virtual crossbar destinations (`META_CTRL`, `META_LO`, `META_HI_COMMIT`) with strict Host SPI priority and halted-lane write gating (`meta_dma_iso.sby` `rIC3` unbounded + `Chronos.Machine.meta_hotswap_*`). Lane 0 autonomously measures an unknown wire, synthesizes fresh 32-bit Chronos instructions on-chip, rewrites Lane 1's SRAM, and atomically hot-swaps Lane 1 with **`CS_N = 1` forever and `0c` jitter on peer Lanes 2 & 3** — verified on **post-P&R gates in GL Test 9 (`T = 12c → 20c`)**.

All **17/17** silicon SHA-256 hashes are frozen in [`docs/results/hardware_freeze.sha256`](docs/results/hardware_freeze.sha256):

| Dimension | Live Measured Result (Chronos-6, `phase11-chronos6-lean-forge-v1`) | Proof / Artifact |
| :--- | :--- | :--- |
| **Silicon Signoff** | **0 DRT DRC · 0 KLayout DRC (`182.87 s`) · 0 Antenna (`85` DRT diodes) · 0 Netgen LVS** (`36,513 == 36,513` devs / `36,307 == 36,307` nets) · Official TT Precheck **PASS** | [`docs/results/metrics.json`](docs/results/metrics.json) |
| **3-Corner Post-RCX $f_{\max}$** | **`58.47` / `94.40` / `146.67 MHz`** (`0` setup/hold vios @ `17.2 ns` / `58.14 MHz`: `+0.098 / +6.606 / +10.382 ns` setup, `+0.322 / +0.173 / +0.081 ns` hold; `15.89 / 20.01 / 24.88 mW`) | [`sta_frequencies.rpt`](docs/results/sta_frequencies.rpt) |
| **Clock & Output Pin Skew** | Setup clk skew **`456.6 ps`** typ; registered FFs @ `0.039 pF`: `uio_out` **`103.1r / 90.0f ps`** typ (**9× tighter vs 5.2!**), `all_24_outputs`: `496.8r / 469.1f ps` typ | [`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json) |
| **CellForge & SuperOpt** | Micro **`6/6` match ABC (`14c / 128.82 µm²`, `SAT=PASS`)** · Macro `chronos_crc32` **`−36.75%` cells / `−30.33%` area (`SAT=PASS`)** · `SuperOpt`: `5` fusion cases + `11` consts (`19→15` words `−21.1%`) + `112`-FW scan (`3,019` words) | [`cellforge_benchmark.json`](docs/results/cellforge_benchmark.json) · [`superopt_report.json`](docs/results/superopt_report.json) |
| **Two-Tier Protocol Portfolio** | **`39` Tier-1 Flagships** (+`73` Tier-2 Archive = **`112` FWs**, scaled dividers disclosed) · **`30/30` semantic BFM suites (`0` edge-only)** | [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) |
| **Multi-Layer Interop & `tcpdump`** | **`6/6` PASS (`0.008 s`)** + **Apple `/usr/sbin/tcpdump`** raw Manchester `.pcap` decode (`IEEE 802.3 + IPv4 + ICMP` 42B `0xb1a8127e` & `UDP` 54B `0x974c4986`, 0 bad cksum) | [`interop_report.json`](docs/results/interop_report.json) · [`external_wire_verify.json`](docs/results/external_wire_verify.json) |
| **Post-P&R Gate-Level Sim** | **9/9 PASS** (`132,144` cycles in **`0.946 s`** = `139.62 kcycles/s`), incl. **GL Test 9 Zero-Host Autonomous Meta-Lane Self-Synthesis (`T=12c→20c, CS_N=1, Lane 2/3 jitter=0c`)** | [`tb/tb_gl.cpp`](tb/tb_gl.cpp) |
| **Blind Unknown-Protocol Synth** | **`64/64` seeds PASS (`0.383 s`, `294,832` bg edges, `0c` jitter)**, seed 0 dual-kernel Lean 4 (`pluplu-clang` `220.9 ms` / `aitp` `416.5 ms`) | [`moonshot_synth_report.json`](docs/results/moonshot_synth_report.json) |
| **Exhaustive 4-State Atlas** | **`524,288` LUT16 + `131,072` RLC states** (`18.1 ms`, `0` err) + **`16` std + `1,024` polys × `32` widths** (`33,792` steps, `2.1 ms`, `0` err) = **`689,152` checks** | [`atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| **2,500-Case Fault Stress** | **`2,500 / 2,500` PASS (`100.0%`)** in `0.832 s` (`274,075` bg edges, `0c` hot-swap jitter) | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) |
| **Dual-Kernel Lean 4 Proofs** | **`436` audited theorems** (`CellForge`, `NCOProof`, `DatapathProofs`, `Machine`, `SuperOpt`, `Architecture`, `BranchingProtocol`, `112` FW certs), **`0` forbidden axioms**, `pluplu-clang` **`277.1 ms`** + `aitp` **`518.5 ms`** | [`formal/lean/Chronos/`](formal/lean/Chronos/) |
| **Hardware Formal (SBY)** | **`18/18` suites = `48/48` SymbiYosys tasks** (`bitwuzla` BMC/cover + `rIC3` unbounded), incl. **`isa_rtl_miter`**, **`chip_top_formal`**, and **`meta_dma_iso`** | [`formal/sby/`](formal/sby/) |
| **Mutation Testing** | **`103/103` killed (`100.0%`) in `38.30 s`** (`A=15/15`, `B=30/30`, `C=18/18`, `D=40/40`, Lean mutant `KILLED`) | [`docs/mutation_testing.md`](docs/mutation_testing.md) |
| **Structural CDC & Reset Audit** | **PASS**: 1 clock (`clk`), 1 async reset (`rst_n`), **`4,004` DFFs**, `0` latches, **`4,009/4,009` `.CLK/.A_CLK` on `504` CTS nets**, **full 2-FF sync on ALL 16 protocol pads** | [`cdc_report.txt`](docs/results/cdc_report.txt) |
| **Live `drand` Blind Challenge** | **Round `#6776025`** (`2026-12-31T10:09:30Z`) — **`16/16` novel synthesized protocols** (`8` clean + `8` `±1c` jittered, `0c` jitter) | [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| **Turnkey FPGA Synthesis** | Yosys `synth_ecp5 -abc9`: **`5 DP16KD`, `14,203 LUT4`, `2,966 TRELLIS_FF`, `401 CCU2C`, `0` problems (`14.53 s`)** — *disclosure: synthesis only, no physical FPGA/RP2350 bench run yet* | [`fpga_synth_report.txt`](docs/results/fpga_synth_report.txt) |
| **Host SDKs & Playground** | C99 `chronos_host.h` (`0c` jitter on `677/496/827` edges) + RP2350 MicroPython; **4-tab Browser Playground powered by REAL Rust `wasm32-unknown-unknown` (`122,484 B`, 4-state `LUT16` live)** | [`host/`](host/) / [`docs/playground/`](docs/playground/) |

---

## 2. Smart Lean 4 (`pluplu-clang`) Proof Stack

Chronos-6 uses Lean 4.38 + two independent proof kernels (`pluplu-clang` in **`277.1 ms`**, `aitp` in **`518.5 ms`** over **69,765 declarations**) not just to audit firmware cycle sums, but to **drive real RTL, cell, and ISA optimization**:

- **`Chronos.CellForge`** — Encodes exact `sg13cmos5l_stdcell_slow_1p08V_125C.lib` areas and semantics for 6 datapath kernels + **`crcStep_factored_eq_spec`**, proving our `−30.33%`-area factored single-XOR CRC32 is algebraically identical to the unfactored two-path spec.
- **`Chronos.NCOProof`** — Proves the 16-bit fractional NCO accumulator stays strictly `< 65536`, obeys exact phase conservation (`acc0 + steps * inc = ticks * 65536 + accFinal`), drifts by **`< 1` tick forever**, and meets concrete ppm bounds at `58.82 / 60 / 48 MHz` for UART `115200/921600`, MIDI `31250`, DMX512 `250000`, and CAN `1000000`.
- **`Chronos.DatapathProofs`** — Extends CRC/LUT/RLC proofs with 4-state Mealy `lineUnit4Step`: legacy backward compatibility, MLT-3 (`0x7866`), Bipolar AMI (`0x3CAA`), 3-tap majority deglitcher (`0xAAE8`), and universal 1-bit glitch rejection (`deglitch_rejects_single_glitch`).
- **`Chronos.Machine`** — Full executable 16-opcode 32-bit ISA machine model proving halted-lane stuttering, trap Hi-Z enforcement, open-drain safety across **all 16 opcodes**, and **`meta_hotswap_peer_noninterference` / `meta_hotswap_running_protected`**.
- **`Chronos.SuperOpt`** — Generated by `crates/chronos_superopt`: proves delay + side-set fusion (`50%` SRAM savings, exact cycle & pin equivalence) and 1-/2-word 16-bit constant materialization (`SUBI` wrap-around for `0xFFFF`, `0xFF00`, `0xFE01`: `19 → 15` words, **`−21.1%`**) directly on `Chronos.Machine.execSeq`.

---

## 3. Reproducing Everything

```bash
./scripts/check_hardware_freeze.sh                      # 17/17 frozen silicon SHA-256
./scripts/verify_fast.sh --force                        # 15/15 gates cold (251.02 s) / warm (5.42 s)
./scripts/bench_cellforge_vs_abc.sh                     # 6/6 micro + macro CRC32 (-36.75% cells / -30.33% area)
cargo run --release --bin chronos_superopt              # SuperOpt proofs + 112-FW scan
./scripts/sim_gl.sh --force                             # 9/9 post-P&R GL (incl. Zero-Host Meta-Lane Test 9)
cargo run --release --bin chronos_compliance            # 30/30 suites (112 FWs, 0 edge-only)
cargo run --release --bin chronos_interop && ./scripts/verify_external_wire.sh
cargo run --release --bin chronos_synth_bench -- --seeds 64
./scripts/run_atlas_proof.sh                            # 689,152 exhaustive checks
cargo run --release --bin chronos_fault_stress          # 2,500/2,500 planted faults
./scripts/mutation_test.sh                              # 103/103 killed (38.30 s)
python3 scripts/cdc_check.py                            # Structural RTL + GL CDC/reset audit
./scripts/synth_fpga_check.sh                           # ECP5 Yosys synth (0 problems, synth only)
cc -std=c99 -O2 -Wall -Wextra -Werror host/c/test_host_sdk.c -o build/test_host_sdk && ./build/test_host_sdk
./scripts/test_host_sdk_silicon.sh                      # C99 Host SDK on Verilated 5-lane silicon
```

See [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md), [`docs/physical_limits.md`](docs/physical_limits.md), and [`AI_USAGE.md`](AI_USAGE.md).
