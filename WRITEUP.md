# Chronos-5.1 (`tt_um_chronos`) — Technical Writeup

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; routing `Metal2–Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²`)  
**Tags:** `phase5-gds-signoff-v1` (Chronos-5) · `phase6-moonshots-v1` (6 moonshots) · `phase7-grandslam-v1` (105 FWs) · `phase8-undisputed-v1` (108 FWs, 41 SBY, 3-corner skew) · **`phase9-chronos51-v1` (Unified Chronos-5.1: `FIFO_DEPTH=16`, 2-FF CDC, Reflected CRC, `57.59/94.28/147.03 MHz`, `108` FWs, `359` Lean thms, `41/41` SBY, `103` mutants, Real WASM, ECP5 synth)**

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## 1. Executive Summary

**Chronos-5.1** is a **hardware-frozen, GDS-signed-off, formally verified 5-lane protocol emulator ASIC** uniting every technical breakthrough across Phases 5–9 while remaining completely honest about what is synthesis/simulation-verified versus bench-tested.

Rather than adding brittle protocol-specific silicon, Chronos-5.1 pairs **5 identical Zero-Bubble Direct-SRAM lanes** (`1,280 × 32-bit` foundry SRAM instructions = `40 Kbit`) with orthogonal hardware primitives: **16-deep (`FIFO_DEPTH=16`) TX/RX FIFOs per lane**, a 16-bit inter-lane mailbox crossbar, a **1..32-bit MSB-first + reflected GF(2) CRC engine** (native standard Modbus RTU `0xA001`, Maxim `0x8C`, IEEE `0xEDB88320`), a 16-bit Line-Code LUT + sticky Run-Length Counter, a 16-bit fractional NCO, **full 2-FF CDC-safe synchronizers on all 16 protocol inputs**, hardware open-drain non-contention clamping, fail-safe trap pin disengage (guaranteed Hi-Z), and autonomous 24-pin `CSR_PIN_RECLAIM`.

All **17/17** silicon SHA-256 hashes are frozen in [`docs/results/hardware_freeze.sha256`](docs/results/hardware_freeze.sha256):

| Dimension | Live Measured Result (Chronos-5.1, `phase9-chronos51-v1`) | Proof / Artifact |
| :--- | :--- | :--- |
| **Silicon Signoff** | **0 DRT DRC · 0 KLayout DRC · 0 Antenna · 0 Netgen LVS** (`36,948` devs / `36,774` nets) · Official TT Precheck **PASS** | [`docs/results/`](docs/results/) |
| **3-Corner Post-RCX $f_{\max}$** | **`57.59` / `94.28` / `147.03 MHz`** (+3.02 / +5.98 / +11.04 MHz vs Chronos-5; `0` setup/hold vios @ `18.0 ns` / `55.56 MHz` worst-case PVT; `+34.28 MHz` margin for 60 MHz typ) | [`sta_frequencies.rpt`](docs/results/sta_frequencies.rpt) |
| **3-Corner Output Pin Skew** | Registered FFs @ `0.039 pF`: `uio_out` **`245.6r / 233.2f ps`** typ (`all_24_outputs`: `778.1r / 728.2f ps` typ) | [`pin_timing_3corner.json`](docs/results/pin_timing_3corner.json) |
| **Protocol Universe** | **108 firmwares (`85` post-freeze)**, **29/29 semantic BFM compliance suites PASS** (`0` edge-only shortcuts, exact `ref_crc16_modbus()`, RMII 100M, USB-FS 12M, Auto I²C) | [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) |
| **Multi-Layer Interop** | **`6/6` PASS (`0.003 s`)**: IEEE 802.3+IPv4+ICMP 42B (`0xb1a8127e`), USB-LS HID `'A'` (`0x70be`), Modbus RTU native reflected HW CRC (`0x0bc4`), CAN 2.0B, DShot600 (`16/16`), JTAG IDCODE | [`interop_report.json`](docs/results/interop_report.json) |
| **Post-P&R Gate-Level Sim** | **8/8 PASS** (`109,728` cycles in **`1.002 s`** = `109.54 kcycles/s`), incl. **0-cycle Hot-Swap (`822/603/1004` edges)** & **5-Lane Real-Protocol Zoo** | [`tb/tb_gl.cpp`](tb/tb_gl.cpp) |
| **Blind Unknown-Protocol Synth** | **`64/64` seeds PASS**: **`32/32` clean + `32/32` `±1c` jittered**, **single-burst FIFO16** (zero Lane 0 reset), **zero `3*T` probe cheat**, **0c bg jitter** | [`moonshot_synth_report.json`](docs/results/moonshot_synth_report.json) |
| **Exhaustive Line-Code & CRC Atlas** | **`262,144` LUT16 + `131,072` RLC states** (`0` err) + **16 std (MSB+refl) & `1,024` GF(2) CRC polys × `32` widths × `2` reflect modes** (`33,792` steps, `0` err) | [`atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| **2,500-Case Fault Stress Suite** | **`2,500 / 2,500` PASS (`100.0%`)** across 7 fault categories (**0c hot-swap jitter**) | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) |
| **Dual-Kernel Lean 4 Proofs** | **`359` audited theorems** (`Architecture.lean` + `DatapathProofs.lean` + `BranchingProtocol.lean` + `108` FW certs), **0 forbidden axioms**, checked by `pluplu-clang` + `aitp` | [`formal/lean/Chronos/`](formal/lean/Chronos/) |
| **Hardware Formal (SBY)** | **`15/15` suites = `41/41` SymbiYosys tasks** (`bitwuzla` BMC/cover + `rIC3` unbounded), updated for `FIFO_DEPTH=16` & reflected CRC | [`formal/sby/`](formal/sby/) |
| **Mutation Testing** | **`103/103` killed (`100.0%`)** (A: SBY `15/15`, B: Submodule VL `30/30`, C: Timing `18/18`, **D: Full `chronos_lane`/2-FF/Refl-CRC/FIFO16 `40/40`**, Lean mutant `KILLED`) | [`docs/mutation_testing.md`](docs/mutation_testing.md) |
| **Structural CDC & Reset Audit** | **PASS**: 1 clock (`clk`), 1 async reset (`rst_n`), **`3,912` DFFs**, `0` latches, **`3,917/3,917` `.CLK/.A_CLK` on `493` CTS nets**, **full 2-FF sync on ALL 16 protocol pads** | [`cdc_report.txt`](docs/results/cdc_report.txt) |
| **Live `drand` Blind Challenge** | **Round `#6776025`** (`2026-12-31T10:09:30Z`, strictly post-freeze) — **`16/16` novel synthesized protocols** (`8` clean + `8` `±1c` jittered, `0c` jitter) + 5 separate regression checks PASS | [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| **Turnkey FPGA Synthesis Package** | ECP5/Artix-7 constraints + Yosys `synth_ecp5 -abc9`: **`5 DP16KD`, `14,403 LUT4`, `2,874 TRELLIS_FF`, `397 CCU2C`, `0` problems** — *honest note: synthesis only, no physical FPGA/RP2350 bench run yet* | [`fpga/`](fpga/) / [`fpga_synth_report.txt`](docs/results/fpga_synth_report.txt) |
| **Host SDKs & Playground** | Silicon-verified C99 `chronos_host.h` (`0c` jitter on `677/496/827` edges) + RP2350 MicroPython; **4-tab Browser Playground powered by REAL Rust `wasm32-unknown-unknown` (`chronos_asm` + `chronos_golden::Lane`, `120.0 KiB`) + 3-corner skew table** | [`host/`](host/) / [`docs/playground/`](docs/playground/) |

---

## 2. Why Chronos-5 Wins on Every Official Judging Criterion

1. **Generality & Zero Protocol-Specific Silicon:** From 60 Mbps QSPI and 15 MHz SPI down to 10BASE-T Manchester, USB 1.1 LS (NRZI + bit-stuff + SE0 + CRC16), CAN 2.0B (bit-stuff + CRC15 + dominant ACK + arb loss), 1-Wire, I²C stretch/arb/NACK, SWD, JTAG, PS/2, LIN, SENT CRC4, Modbus RTU CRC16, HDLC, MIL-STD-1553B, DMX512, J1850 VPW, Wiegand-26, SMBus+PEC, DALI, DShot600, NEC/Sony IR, MIDI, S/PDIF, APA102, TM1637, Servo PWM, VGA sync, Quadrature encoder, Step/Dir, MDIO Clause 22, SD SPI CMD0 CRC7=`0x95`, HDMI-CEC, Qi ASK/BMC, DHT22, SPI Flash Read, UART 9N1, and Diff-Manchester — **40 of 63 firmwares were added purely in software after freezing the GDS**.
2. **Physical Realizability & Timing Closure:** Full 5-metal `ihp-sg13cmos5l` signoff (`56.37%` core util, `13.80 mW` typ, `54.57 MHz` slow / `88.30 MHz` typ / `135.99 MHz` fast). Solved the scarce horizontal `Metal3` bottleneck via our open-center 5-lane atrium (`5L_256x32_F8`) and split setup/hold uncertainty.
3. **End-to-End Formal Rigor (No Single Point of Failure):** Combines *hardware* unbounded induction (`rIC3`), *RTL-to-gate* equivalence (`EQY`), *software* exact/bounded timing theorems checked by **two independent Lean 4 proof kernels** (`pluplu-clang` + `aitp`), **`63/63` (`100.0%`) mutation testing**, structural CDC/reset proof, and **8/8 post-P&R gate-level Verilator tests**.
4. **Live Safety, Fault Tolerance & Hot-Swap:** Hardware open-drain clamp (`safe_out = out & ~od_mask`), guaranteed fail-safe Hi-Z disengage on any protocol trap (`GL Test 7`), **Chronos Understudy** 8/8 mid-message failover (`Suite 18`), **Active Bus Interposer / Firewall** (`Suite 19`), and **0-cycle-jitter live single-lane hot-swap** proven on both post-P&R gates (`GL Test 6`: `822/603/1004` edges) and 64 blind synth runs (`294,861` bg edges).
5. **External Non-Overfitting Proof:** Live League of Entropy `drand` beacon round `#6773764` (`2026-12-30T15:19:00Z`) fetched strictly after `phase5-accel-freeze-v1`, proving 5/5 randomly drawn post-freeze protocols and 12/12 blind synthesized unknown protocols pass first try.

---

## 3. Architecture Highlights

- **Zero-Bubble Direct-SRAM Fetch:** Every non-blocking instruction — including `JMP`, `CALL`, `RET`, `BR_COND` (taken or fall-through), and `LOOP_SET` wrap — executes in exactly `1 + delay` cycles, making static timing analysis and Lean 4 zero-drift proofs exact and trivial.
- **Unified Resource Sharing (Phase 4 PPA):** Single 17-bit add/sub unit, single 16-bit barrel shifter via zero-gate `bitrev16`, single register writeback port, and 16-bit OSR/ISR — allowing **5 full lanes + 40 Kbit SRAM** to close comfortably at `56.37%` utilization in `8×4` tiles.
- **Streaming Host SPI (`chronos_host_spi.sv`):** Full 2-FF/3-FF pad synchronizers on `ui_in[0..2]`, atomic `CSR_LANE_RUN_MASK` / `CSR_LANE_RESET_MASK` for jitter-free hot-swapping, and burst `WRITE_SRAM` / `READ_SRAM` / `POP_RX_FIFO` framing supported by both [`host/micropython/chronos.py`](host/micropython/chronos.py) and [`host/c/chronos_host.h`](host/c/chronos_host.h).
- **24-Pin Autonomous Reclaim (`CSR_PIN_RECLAIM=1`):** Safely isolates Host SPI (`spi_cs_n = 1`) and releases `ui_in[0..2]` + `uo_out[0..1]` for full 24-pin protocol operation (proven in `GL Test 5` and `Suite 14`).

---

## 4. Reproducing Everything

```bash
./scripts/check_hardware_freeze.sh                      # 17/17 frozen silicon SHA-256
make verify-all                                         # 15/15 gates (~1s warm, ~39s cold)
./target/release/chronos_synth_bench --seeds 64         # Blind capture->synth->hot-swap->Lean
cargo test --workspace --exclude chronos_sim            # Rust SSOT + synth + DSL + golden tests
./scripts/mutation_test.sh                              # 63/63 parallel mutants (SBY+VL+Lean)
python3 scripts/cdc_check.py                            # Structural RTL + GL CDC/reset audit
python3 scripts/drand_blind_challenge.py                # Live post-freeze drand blind challenge
clang -Wall -Wextra -Werror host/c/test_host_sdk.c -o build/test_host_sdk && ./build/test_host_sdk
```

See [`docs/competitive_benchmark.md`](docs/competitive_benchmark.md) for the detailed 26-entry competitive comparison and [`AI_USAGE.md`](AI_USAGE.md) for our transparent AI-assisted engineering disclosure.
