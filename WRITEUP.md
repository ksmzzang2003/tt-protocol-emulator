# Chronos-5 (`tt_um_chronos`) — Technical Writeup

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**  
**Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; routing `Metal2–Metal4`)  
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²`)  
**Tags:** [`phase5-gds-signoff-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase5-gds-signoff-v1) (frozen signed-off silicon) · [`phase5-accel-freeze-v1`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/phase5-accel-freeze-v1) (hardware freeze & acceleration) · `phase6-moonshots-v1` (6-moonshot certified campaign)

![Chronos-5 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## 1. Executive Summary

**Chronos-5** is a **hardware-frozen, GDS-signed-off, formally verified 5-lane protocol emulator ASIC** engineered to win on **every official Jane Street scoring criterion** simultaneously: generality, speed, silicon cleanliness, rigorous verification, and live usability.

Rather than adding brittle protocol-specific silicon, Chronos-5 pairs **5 identical Zero-Bubble Direct-SRAM lanes** (`1,280 × 32-bit` foundry SRAM instructions = `40 Kbit`) with orthogonal hardware primitives: an 8-deep TX/RX FIFO pair per lane, a 16-bit inter-lane mailbox crossbar, a 1..32-bit programmable GF(2) CRC engine, a 16-bit Line-Code LUT + sticky Run-Length Counter (for NRZI/differential/bit-stuffing), a 16-bit fractional NCO, hardware open-drain non-contention clamping, fail-safe trap pin disengage (guaranteed Hi-Z), and autonomous 24-pin `CSR_PIN_RECLAIM`.

**All 6 post-freeze moonshot deliverables run on the exact unchanged `phase5-gds-signoff-v1` silicon** (`17/17` SHA-256 hashes verified by [`scripts/check_hardware_freeze.sh`](scripts/check_hardware_freeze.sh)):

| Dimension | Live Measured Result | Proof / Artifact |
| :--- | :--- | :--- |
| **Silicon Signoff** | **0 DRT DRC · 0 KLayout DRC · 0 Antenna · 0 Netgen LVS** (`31,516` devs / `31,300` nets) · Official TT Precheck **PASS** | [`docs/results/`](docs/results/) |
| **3-Corner Post-RCX $f_{\max}$** | **`54.57` / `88.30` / `135.99 MHz`** (`+1.674` / `+8.675` / `+12.647 ns` setup; `+0.320` / `+0.181` / `+0.097 ns` hold) | [`sta_frequencies.rpt`](docs/results/sta_frequencies.rpt) |
| **Protocol Universe** | **105 firmwares** (`82` added post-freeze, **0 RTL edits**), **28/28 BFM compliance suites PASS** (`0.098 s`) | [`docs/protocol_portfolio.md`](docs/protocol_portfolio.md) |
| **Post-P&R Gate-Level Sim** | **8/8 PASS** (`109,728` cycles in **`0.739 s`** = `148.41 kcycles/s`), incl. **0-cycle Hot-Swap** & **5-Lane Real-Protocol Zoo** | [`tb/tb_gl.cpp`](tb/tb_gl.cpp) |
| **Official TT Cloud CI** | **4/4 ALL GREEN: `gds` ✅ · `gl_test` ✅ · `precheck` ✅ · `viewer` ✅** + `test` ✅ · `docs` ✅ · `Hardware Freeze Check` ✅ (`run 52779932890`) · [Live 3D GDS Viewer](https://ksmzzang2003.github.io/tt-protocol-emulator/) | `.github/workflows/` |
| **Blind Unknown-Protocol Synth** | **`64/64` seeds PASS (`0.452 s`)** across 4 families · `64/64` valid reply · `64/64` glitch trap `0xE2` · `294,861` bg edges @ **0c jitter** | [`moonshot_synth_report.json`](docs/results/moonshot_synth_report.json) |
| **Exhaustive Line-Code & CRC Atlas** | **`262,144` LUT16 + `131,072` RLC states** (`0` err, `8.4 ms`) + **13 std & `1,024` GF(2) CRC polys × `32` widths** (`33,600` steps, `0` err, `0.9 ms`) | [`atlas_proof_report.json`](docs/results/atlas_proof_report.json) |
| **2,500-Case Fault Stress Suite** | **`2,500 / 2,500` PASS (`100.0%`)** in **`0.877 s`** across 7 fault categories (`274,075` hot-swap bg edges @ **0c jitter**) | [`docs/fault_stress_report.md`](docs/fault_stress_report.md) |
| **Timing-Typed DSL (`chronos_dsl`)** | **6/6 `.cdsl` examples** compile, emit Lean 4 certs & pass static/golden checks; `±1c` & out-of-bounds rejected at compile time | [`crates/chronos_dsl/`](crates/chronos_dsl/) |
| **Dual-Kernel Lean 4 Proofs** | **220 audited theorems**, **0 forbidden axioms** — `pluplu-clang` **`392.5 ms`**, `aitp` **`732.4 ms`** (`69,064` decls) | [`formal/lean/Chronos/`](formal/lean/Chronos/) |
| **Hardware Formal + EQY** | **8/8 SymbiYosys** (`bitwuzla` BMC + `rIC3` unbounded) + **6/6 + 2 EQY** equivalence proofs | [`formal/sby/`](formal/sby/) |
| **Mutation Testing** | **`63/63` killed (`100.0%`)** in **`17.47 s`** (Class A SBY `15/15`, Class B Verilator `30/30`, Class C Timing `18/18`, Lean mutant `KILLED`) | [`docs/mutation_testing.md`](docs/mutation_testing.md) |
| **Structural CDC & Reset Audit** | **PASS**: 1 clock (`clk`), 1 async reset (`rst_n`), `3,221` DFFs, `0` latches, `3,226/3,226` `.CLK/.A_CLK` on CTS nets | [`cdc_report.txt`](docs/results/cdc_report.txt) |
| **Live `drand` Blind Challenge** | **Round `#6773764`** (`2026-12-30T15:19:00Z`, strictly post-freeze) — **5/5 drawn protocols + 12/12 blind synth seeds PASS** | [`docs/blind_challenge.md`](docs/blind_challenge.md) |
| **Host SDKs (Silicon-Verified)** | C99 `chronos_host.h` (`READ_CSR` 3B fix, `READ_SRAM`, burst `POP_RX_FIFO`, `hot_swap_lane` **0c jitter on real 5-lane silicon**) + RP2350 MicroPython | [`host/`](host/) |
| **Playground** | Self-contained 4-tab web app with **real cycle-accurate Chronos-5 JS interpreter** (`105` FWs, Hot-Swap, Synth Lab, 8×4 Die) — **browser-verified (0 errors)** | [`docs/playground/`](docs/playground/) |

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
