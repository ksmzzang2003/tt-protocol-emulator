# Chronos-5.2 (`tt_um_chronos`) — Technical Writeup

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; routing `Metal2–Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²`)  
**Tags:** `phase5-gds-signoff-v1` (Chronos-5) · `phase6-moonshots-v1` · `phase7-grandslam-v1` · `phase8-undisputed-v1` · `phase9-chronos51-v1` (Chronos-5.1) · **`phase10-architecture-formal-v1` (Chronos-5.2: `59.76/96.94/150.98 MHz`, `0` vios @ `17.0 ns`, `35` Flagships + `73` Archive, `359` Lean thms, `45/45` SBY, `tcpdump` `.pcap` decode, `103` mutants, Real WASM, ECP5 synth)**

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## 1. Executive Summary

**Chronos-5.2** is a **hardware-frozen, GDS-signed-off, formally verified 5-lane protocol emulator ASIC** designed around Jane Street's core judging principle: *"a design with fewer protocols but a strong architecture and verification approach can definitely be competitive."* Rather than leading with raw stub counts, Chronos-5.2 leads with **orthogonal silicon architecture**, **unbroken multi-engine formal rigor**, **independent external wire decoding**, and **35 Tier-1 full-fidelity real-rate flagship firmwares** (kept strictly separate from 73 compact Tier-2 post-freeze archive demos).

Rather than adding brittle protocol-specific silicon, Chronos-5.2 pairs **5 identical Zero-Bubble Direct-SRAM lanes** (`1,280 × 32-bit` foundry SRAM instructions = `40 Kbit`) with orthogonal hardware primitives: **16-deep (`FIFO_DEPTH=16`) TX/RX FIFOs per lane** (with `ALLOW_SIMUL_FULL_PUSH(0)` severing the `u_sram/A_DOUT -> u_tx_fifo.mem` critical path), a 16-bit inter-lane mailbox crossbar, a **1..32-bit MSB-first + reflected GF(2) CRC engine** (native standard Modbus RTU `0xA001`, Maxim `0x8C`, IEEE `0xEDB88320`), a 16-bit Line-Code LUT + sticky Run-Length Counter, a 16-bit fractional NCO, **full 2-FF CDC-safe synchronizers on all 16 protocol inputs**, hardware open-drain non-contention clamping, fail-safe trap pin disengage (guaranteed Hi-Z), and autonomous 24-pin `CSR_PIN_RECLAIM`.

All **17/17** silicon SHA-256 hashes are frozen in [`docs/results/hardware_freeze.sha256`](docs/results/hardware_freeze.sha256):

| Dimension | Live Measured Result (Chronos-5.2, `phase10-architecture-formal-v1`) | Proof / Artifact |
| :--- | :--- | :--- |
| **Silicon Signoff** | **0 DRT DRC · 0 KLayout DRC (`199.53 s`) · 0 Antenna · 0 Netgen LVS** (`36,326` devs / `36,206` nets) · Official TT Precheck **PASS** | [`docs/results/`](docs/results/) |
| **3-Corner Post-RCX $f_{\max}$** | **`59.76` / `96.94` / `150.98 MHz`** (+2.17 / +2.66 / +3.95 MHz vs Chronos-5.1; `0` setup/hold vios @ `17.0 ns` / `58.82 MHz` worst-case PVT; `+36.94 MHz` margin for 60 MHz typ) | [`sta_frequencies.rpt`](docs/results/sta_frequencies.rpt) |
| **Clock & Output Pin Skew** | Setup clk skew **`487.3 ps`** typ (`-45%` vs 5.1); registered FFs @ `0.039 pF`: `uio_out` `948.7r / 838.0f ps` typ (`all_24_outputs`: `1,006.4r / 894.9f ps` typ) | [`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json) |
| **Two-Tier Protocol Portfolio** | **`35` Tier-1 Full-Fidelity Flagships** (26 protocols/architectures) + `73` Tier-2 Post-Freeze Archive demos (scaled dividers disclosed) · **`29/29` semantic BFM suites (`0` edge-only)** | [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) |
| **Multi-Layer Interop & `tcpdump`** | **`6/6` PASS (`0.003 s`)** + **Apple `/usr/sbin/tcpdump`** cleanly decodes raw Manchester `.pcap` (`IEEE 802.3 + IPv4 + ICMP` 42B `0xb1a8127e` & `UDP` 54B `0x974c4986`, 0 bad cksum) + pure-Python CRC checks | [`interop_report.json`](docs/results/interop_report.json) / [`external_wire_verify.json`](docs/results/external_wire_verify.json) |
| **Post-P&R Gate-Level Sim** | **8/8 PASS** (`109,728` cycles in **`0.851 s`** = `128.87 kcycles/s`), incl. **0-cycle Hot-Swap (`822/603/1004` edges)** & **5-Lane Real-Protocol Zoo** | [`tb/tb_gl.cpp`](tb/tb_gl.cpp) |
| **Blind Unknown-Protocol Synth** | **`64/64` seeds PASS**: **`32/32` clean + `32/32` `±1c` jittered**, **single-burst FIFO16** (zero Lane 0 reset), **zero `3*T` probe cheat**, **0c bg jitter** | [`moonshot_synth_report.json`](docs/results/moonshot_synth_report.json) |
| **Exhaustive Line-Code & CRC Atlas** | **`262,144` LUT16 + `131,072` RLC states** (`0` err) + **16 std (MSB+refl) & `1,024` GF(2) CRC polys × `32` widths × `2` reflect modes** (`33,792` steps, `0` err) | [`atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| **2,500-Case Fault Stress Suite** | **`2,500 / 2,500` PASS (`100.0%`)** across 7 fault categories (**0c hot-swap jitter**) | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) |
| **Dual-Kernel Lean 4 Proofs** | **`359` audited theorems** (`Architecture.lean` + `DatapathProofs.lean` + `BranchingProtocol.lean` + `108` FW certs), **0 forbidden axioms**, checked by `pluplu-clang` + `aitp` | [`formal/lean/Chronos/`](formal/lean/Chronos/) |
| **Hardware Formal (SBY)** | **`17/17` suites = `45/45` SymbiYosys tasks** (`bitwuzla` BMC/cover + `rIC3` unbounded), incl. **`isa_rtl_miter` (all $2^{32}$ symbolic opcodes)** & **`chip_top_formal` (full 5-lane top)** | [`formal/sby/`](formal/sby/) |
| **Mutation Testing** | **`103/103` killed (`100.0%`)** (A: SBY `15/15`, B: Submodule VL `30/30`, C: Timing `18/18`, **D: Full `chronos_lane`/2-FF/Refl-CRC/FIFO16 `40/40`**, Lean mutant `KILLED`) | [`docs/mutation_testing.md`](docs/mutation_testing.md) |
| **Structural CDC & Reset Audit** | **PASS**: 1 clock (`clk`), 1 async reset (`rst_n`), **`3,912` DFFs**, `0` latches, **`3,917/3,917` `.CLK/.A_CLK` on `492` CTS nets**, **full 2-FF sync on ALL 16 protocol pads** | [`cdc_report.txt`](docs/results/cdc_report.txt) |
| **Live `drand` Blind Challenge** | **Round `#6776025`** (`2026-12-31T10:09:30Z`, strictly post-freeze) — **`16/16` novel synthesized protocols** (`8` clean + `8` `±1c` jittered, `0c` jitter) + 5 separate regression checks PASS | [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| **Turnkey FPGA Synthesis Package** | ECP5/Artix-7 constraints + Yosys `synth_ecp5 -abc9`: **`5 DP16KD`, `13,827 LUT4`, `2,874 TRELLIS_FF`, `397 CCU2C`, `0` problems** — *honest note: synthesis only, no physical FPGA/RP2350 bench run yet* | [`fpga/`](fpga/) / [`fpga_synth_report.txt`](docs/results/fpga_synth_report.txt) |
| **Host SDKs & Playground** | Silicon-verified C99 `chronos_host.h` (`0c` jitter on `677/496/827` edges) + RP2350 MicroPython; **4-tab Browser Playground powered by REAL Rust `wasm32-unknown-unknown` (`chronos_asm` + `chronos_golden::Lane`, `120.0 KiB`), defaulting to 35 Flagships + 3-corner skew table** | [`host/`](host/) / [`docs/playground/`](docs/playground/) |

---

## 2. Why Chronos-5.2 Wins on Every Official Judging Criterion

1. **Generality & Zero Protocol-Specific Silicon:** Leads with **35 Tier-1 full-fidelity real-rate flagship firmwares** (covering 26 protocols/architectures: UART, SPI M0–M3/slave, QSPI, I²C master/slave/auto-target, USB 1.1 LS + FS 12M, 10BASE-T TX/RX + RMII 100M, CAN 2.0B, 1-Wire, Modbus RTU native reflected `0xA001`, WS2812B, DShot600, I²S, SWD, JTAG, PS/2, SPI→UART bridge, Understudy failover, Active Interposer, wire capture, fault injector) plus **73 Tier-2 compact post-freeze archive demos** (scaled dividers transparently disclosed in [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md)).
2. **Physical Realizability & Timing Closure:** Full 5-metal `ihp-sg13cmos5l` signoff (`64.03%` core util, `19.84 mW` typ, **`59.76 MHz` slow / `96.94 MHz` typ / `150.98 MHz` fast**, `0` setup/hold vios @ `17.0 ns`). Severing the `u_sram/A_DOUT -> u_tx_fifo.mem` critical path via `ALLOW_SIMUL_FULL_PUSH(0)` plus `sg13cmos5l_buf_4` and disabling post-GRT resizer churn cut setup clock skew by `45%`, wirelength by `8.8%`, and vias by `8.2%` — while keeping `61.4%` post-GPL utilization for clean Cloud CI placement.
3. **End-to-End Formal Rigor (No Single Point of Failure):** Combines *hardware* unbounded induction (`rIC3`), *symbolic ISA-to-RTL miter* across all $2^{32}$ opcodes (`isa_rtl_miter`), *full-chip `tt_um_chronos` port-level formal* (`chip_top_formal`, **`45/45` SBY tasks**), *module EQY* (`8/8`), *software* exact/bounded timing theorems checked by **two independent Lean 4 proof kernels** (`359` thms, `pluplu-clang` + `aitp`, `0` forbidden axioms), **`103/103` (`100.0%`) mutation testing**, structural CDC/reset proof (full 2-FF sync on all 16 protocol inputs), **independent Apple `/usr/sbin/tcpdump` decode** of raw Manchester `.pcap` frames, and **8/8 post-P&R gate-level Verilator tests (`0.851 s`)**.
4. **Live Safety, Fault Tolerance & Hot-Swap:** Hardware open-drain clamp (`safe_out = out & ~od_mask`), guaranteed fail-safe Hi-Z disengage on any protocol trap (`GL Test 7`), **Chronos Understudy** 8/8 mid-message failover (`Suite 18`), **Active Bus Interposer / Firewall** (`Suite 19`), and **0-cycle-jitter live single-lane hot-swap** proven on both post-P&R gates (`GL Test 6`: `822/603/1004` edges) and 64 noisy single-burst blind synth runs.
5. **External Non-Overfitting Proof:** Live League of Entropy `drand` beacon round **`#6776025`** (`2026-12-31T10:09:30Z`, strictly post-freeze) proving **16/16 novel synthesized protocols** (`8` clean + `8` `±1c` jittered, `0c` bg jitter) pass first try.

---

## 3. Architecture Highlights

- **Zero-Bubble Direct-SRAM Fetch:** Every non-blocking instruction — including `JMP`, `CALL`, `RET`, `BR_COND` (taken or fall-through), and `LOOP_SET` wrap — executes in exactly `1 + delay` cycles, making static timing analysis and Lean 4 zero-drift proofs exact and trivial.
- **Unified Resource Sharing & Clean Critical Path:** Single 17-bit add/sub unit, single 16-bit barrel shifter via zero-gate `bitrev16`, single register writeback port, 16-bit OSR/ISR, and `ALLOW_SIMUL_FULL_PUSH(0)` on per-lane 16-deep FIFOs — allowing **5 full lanes + 40 Kbit SRAM** to close comfortably at `64.03%` utilization in `8×4` tiles.
- **Streaming Host SPI (`chronos_host_spi.sv`):** Full 2-FF/3-FF pad synchronizers on `ui_in[0..2]`, atomic `CSR_LANE_RUN_MASK` / `CSR_LANE_RESET_MASK` for jitter-free hot-swapping, and burst `WRITE_SRAM` / `READ_SRAM` / `POP_RX_FIFO` framing supported by both [`host/micropython/chronos.py`](host/micropython/chronos.py) and [`host/c/chronos_host.h`](host/c/chronos_host.h).
- **24-Pin Autonomous Reclaim (`CSR_PIN_RECLAIM=1`):** Safely isolates Host SPI (`spi_cs_n = 1`) and releases `ui_in[0..2]` + `uo_out[0..1]` for full 24-pin protocol operation (proven in `GL Test 5` and `Suite 14`).

---

## 4. Reproducing Everything

```bash
./scripts/check_hardware_freeze.sh                      # 17/17 frozen silicon SHA-256
make verify-all                                         # 15/15 gates (warm cached + cold --force)
cargo run --release -p chronos_sim --bin chronos_interop && ./scripts/verify_external_wire.sh
./target/release/chronos_synth_bench --seeds 64         # Blind capture->synth->hot-swap->Lean
cargo test --workspace --exclude chronos_sim            # Rust SSOT + synth + DSL + golden tests
./scripts/mutation_test.sh                              # 103/103 parallel mutants (SBY+VL+Lean)
python3 scripts/cdc_check.py                            # Structural RTL + GL CDC/reset audit
./scripts/synth_fpga_check.sh                           # ECP5 Yosys synth (0 problems, synth only)
python3 scripts/drand_blind_challenge.py                # Live post-freeze drand blind challenge
clang -Wall -Wextra -Werror host/c/test_host_sdk.c -o build/test_host_sdk && ./build/test_host_sdk
```

See [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md) for the detailed 26-entry competitive comparison and [`AI_USAGE.md`](AI_USAGE.md) for our transparent AI-assisted engineering disclosure.
