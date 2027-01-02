# Chronos-7 (`tt_um_chronos`) — Reprogrammable Protocol Emulator ASIC

[![gds](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml)
[![test](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml)
[![docs](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml)
[![Hardware Freeze Check](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml)

> **Judges: Start Here (60-Second Verification)**
> - **Technical Writeup:** [`WRITEUP.md`](WRITEUP.md) · **Physical Limits & Honest Proof Boundary:** [`docs/physical_limits.md`](docs/physical_limits.md) · **Silicon-Physics Lab (`\$0`):** [`docs/silicon_physics_verification.md`](docs/silicon_physics_verification.md) · **Blind Agent Trial (`10/10` Pro, `8/10` Flash, Phase B `8/8` Try-1 GL):** [`docs/blind_agent_trial.md`](docs/blind_agent_trial.md)
> - **Live Interactive Playground (Real Rust WASM):** https://ksmzzang2003.github.io/tt-protocol-emulator/playground/
> - **Demo Video (95 s, narrated):** [`docs/chronos7-demo.mp4`](docs/chronos7-demo.mp4)
> - **Live 3D GDS Viewer (signed-off silicon):** https://ksmzzang2003.github.io/tt-protocol-emulator/
> - **One-command verification:** `./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh`

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition**
**Target Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5-metal stack; signal routing `Metal2..Metal4`)
**Allocation:** `8×4` Tiny Tapeout tiles (`1,724.16 × 710.64 µm`, `1.225 mm²` die)
**Status:** **Chronos-7 — 1-instruction-format transport-triggered silicon, signed off** · **Post-RCX `75.48 / 119.96 / 181.41 MHz`** (`0` setup/hold violations @ `13.5 ns`, `+29.1%` SS over Chronos-6) · **`28,210` stdcells (`−22.7%`)** · **`28/28` full-fidelity semantic flagships (0 edge-only checks)** · **`9/9` post-P&R gate-level suite** · **GDS / gate-level test / official TT precheck PASS in CI (2027-01-01)** · **`2,560/2,560` SWAR mutants killed in `60.8 µs`** · **`76` pure-kernel Lean 4 theorems (`33` `ChronosMin` + `43` `ChronosExec` RTL replay/decoders, `0` forbidden axioms)**

**Built by a fast verification loop:** four ASIC generations explored because every gate is cheap — SWAR simulation at `31.15 Gcyc/s` (`348,758×` vs `iverilog`), `2,560/2,560` mutants killed in `60.8 µs`, warm incremental re-verification in `0.576 ms`; reproduce the whole parallel gate set with `./scripts/verify_fast.sh` (see [WRITEUP §3](WRITEUP.md#3-the-verification-loop-is-the-design-method)).

![Chronos 8x4 GDSII Layout](docs/chronos5_gds_layout.png)

---

## Architecture at a Glance

Chronos-7 unifies the signed-off 1-format TTA silicon of `chronos-min` with Chronos-6's full verification, protocol, formal, WASM, and CI completeness. Each of the 5 lanes (`src/chronos_tta_lane.sv`, `462` lines vs. `1,121` in Chronos-6) has zero-bubble `IF|EX` prefetch (`PIPE_IR=1`), a `256x32` foundry SRAM, `FIFO_DEPTH=16`, a 4-state universal Mealy `LUT16` (`MLT-3`, bipolar `AMI`, Maj3 deglitch), factored single-XOR MSB+reflected CRC32, full 2-FF CDC on all 16 protocol inputs, a hardware open-drain clamp, and Zero-Host Autonomous Meta-Lane DMA (`XBAR dst = 5, 6, 7`).

```mermaid
flowchart LR
    HOST["Host MCU / RP2350 (SPI Mode 0)"] -->|"CS_N / SCK / MOSI"| SPI["chronos_host_spi (2/3-FF sync, CSRs, DMA + Meta-Lane)"]
    SPI -->|"MISO / IRQ_N"| HOST
    SPI -->|"Gated WE/RE (!run_mask)"| L0["Lane 0 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L1["Lane 1 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L2["Lane 2 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L3["Lane 3 + 256x32 SRAM + FIFO16 + Mealy4"]
    SPI --> L4["Lane 4 + 256x32 SRAM + FIFO16 + Mealy4"]
    L0 <--> XB["chronos_xbar (8b Events + 16b Mailbox)"]
    L1 <--> XB
    L2 <--> XB
    L3 <--> XB
    L4 <--> XB
    XB -->|"dst = 5, 6, 7 (CS_N=1)"| SPI
    L0 & L1 & L2 & L3 & L4 <--> PM["chronos_pin_matrix (2-FF CDC Sync, OD Clamp, 24-Pin Reclaim)"]
```

---

## Final Signed-Off Results (Chronos-7)

All **17/17** silicon SHA-256 hashes are frozen in [`docs/results/hardware_freeze.sha256`](docs/results/hardware_freeze.sha256). Full scorecard with proof artifacts: [`WRITEUP.md`](WRITEUP.md).

| Metric | Value | Notes |
|---|---|---|
| **Stdcells / DFFs** | **`28,210` / `3,654`** | `−22.7%` stdcells and `−8.7%` DFFs vs Chronos-6; `56.35%` core utilization (`45.10%` stdcell) |
| **Post-RCX 3-Corner $f_{\max}$** | **`75.48` / `119.96` / `181.41 MHz`** | `0` setup/hold violations @ `13.5 ns`; closes `60 MHz` nominal at worst-case PVT `1.08 V / 125 °C` with `+15.48 MHz` margin |
| **Wirelength / Vias / Signoff Wall** | **`1.677 m` / `201,236` / `16m 17s`** | `−31.0%` wirelength vs Chronos-6; full 5-metal local signoff `3.77×` faster |
| **Physical Signoff** | **`0` DRC / `0` Antenna / `0` LVS / PASS** | KLayout DRC **PASS**, Netgen LVS **`28,219 == 28,219` devs / `28,200 == 28,200` nets**, official TT precheck **PASS**; GDS + gate-level test + precheck green in CI on 2027-01-01 |
| **Protocol Portfolio** | **`28/28` flagships (0 stubs)** | Full-fidelity semantic real-rate flagships, `789` words total, max `82/256w`, **0 edge-only checks**; lossless `.asm` in [`firmware_tta/`](firmware_tta/) (`4,096/4,096` random words round-trip); `tcpdump` decode of UDP + ICMP 10BASE-T `.pcap` |
| **Post-P&R Gate-Level Sim** | **`9/9` PASS (`0.230 s`)** | `44,551` cycles, incl. GL 7 live hot-swap and GL 9 Zero-Host Meta-Lane (`CS_N=1`, `0c` jitter); cocotb RTL + GL CI green |
| **Silicon-Physics Lab (`\$0`)** | **`7/7` + `3/3` neg ctrls · `4/4` SDF** | OpenSTA 6-corner PVT (`±10%` OCV, `3.5 ns` jitter, `MTBF > 10¹³ yr`), 4-corner SDF (`t_co = 1,430/890/580 ps`), `1.23M`-cyc analog stress (Cat5 UDP+ICMP `tcpdump`, `300k` 5L soak, `16/16` brownout) |
| **Blind Agent Trial (`\$0`, Try-1)** | **`10/10` pro · `8/10` flash (`18/20` GL)** | Zero-tool, zero-repo subagents given only ISA manual + 1 spec wrote 10 unseen protocols across Phase A (TX+OD: `pro 6/6`, `flash 4/6`) and Phase B (post-clarification CRC/RX/Duplex: **`8/8`!**); `20/20` ASM, `0` tool calls verified |
| **Verification Speed** | **`31.15 Gcyc/s` SWAR · `0.576 ms` splice** | `2,560/2,560` mutants killed in `60.8 µs`; typed-effect incremental DAG warm no-op `0.576 ms` (`4,246×`) |
| **Formal Proofs** | **`76` Lean 4 theorems (`33`+`43`), `0` forbidden axioms** | Pure-kernel, independently checked by `pluplu-clang` + `aitp` (incl. 28/28 RTL session replay & frame decoders); `16/16` SBY suites (`42/42` tasks), `8/8` EQY, `689,152`-check 4-state Atlas |
| **FPGA Synthesis (ECP5)** | **`0` problems** | `5 DP16KD`, `7,596 LUT4` (`−46.5%` vs Chronos-6) *(synth only — no physical FPGA/RP2350 bench run yet)* |

---

## Chronos Evolution

| Version | ISA / Lane SV | Stdcells | Post-RCX $f_{\max}$ (SS / TT / FF) | Flagships | GL Sim | Lean 4 |
|---|---:|---:|---:|---:|---:|---:|
| Chronos-5 (`phase5`) | Multi / `~1,050` | `~36.3k` | `54.57 / 88.30 / 135.99 MHz` | `23` core | `8/8` | `220` |
| Chronos-6 (`cmos5l`) | Multi / `1,121` | `36,504` | `58.47 / 94.40 / 146.67 MHz` | `39` (+73 arch) | `9/9` | `436` |
| Chronos-Min (`chronos-min`) | **1-fmt / `462`** | **`28,210`** | **`75.48 / 119.96 / 181.41 MHz`** | `12` | `3/3` | `23` pure |
| **Chronos-7 (`chronos-7`)** | **1-fmt / `462`** | **`28,210`** | **`75.48 / 119.96 / 181.41 MHz`** | **`28` (0 stubs)** | **`9/9` (`0.230 s`)** | **`33` pure (`0` bad axioms)** |

### Previous Generation: Chronos-6

Chronos-6 (`phase11-chronos6-lean-forge-v1`, branch [`cmos5l`](https://github.com/ksmzzang2003/tt-protocol-emulator/tree/cmos5l)) reached `58.47 / 94.40 / 146.67 MHz` post-RCX with `36,504` stdcells, `39` Tier-1 flagships (+`73` archive), `436` dual-kernel Lean 4 theorems, and `48/48` SBY tasks. Chronos-7 keeps its verification completeness on the smaller, faster 1-format TTA silicon.

---

## Repository Map

```text
src/            Chronos-7 RTL (5 TTA lanes, Mealy4 LUT16, factored CRC32, Meta-Lane DMA, 2-FF CDC, FIFO16)
crates/         Rust SSOT (ISA spec, assembler, golden model, SWAR sim, splice DAG, WASM, CellForge, SuperOpt)
firmware_tta/   28 full-fidelity flagship protocol programs (*.asm, lossless round-trip)
firmware/       Chronos-6 protocol firmware archive (39 Tier-1 Flagships + 73 Tier-2 Archive)
formal/         Lean 4 pure-kernel proofs (76 thms: 33 ChronosMin + 43 ChronosExec), SymbiYosys suites, EQY specs
sim/ tb/ test/  Verilator benches, 9/9 post-P&R GL sim, cocotb RTL + GL tests
host/ fpga/     C99 + RP2350 MicroPython Host SDKs; ECP5 FPGA synthesis package
docs/           WRITEUP, protocol portfolio, physical limits, results/*.json, WASM playground
scripts/        Automation: verify_fast, harden_local, sim_gl, run_sby_parallel, check_lean, cdc_check
```

---

## Quick Verification

```bash
./scripts/check_hardware_freeze.sh                      # 17/17 frozen silicon SHA-256
cargo test --workspace --exclude chronos_sim            # incl. 4,096 random TTA asm round-trips
cargo run --release -p chronos_tta --bin tta_verify     # 1M lockstep + 28/28 flagships + tcpdump UDP/ICMP
cargo run --release -p chronos_tta --bin concurrent_3proto_demo # UART+SPI+I2C on 3 lanes at once, all wires decoded
cargo run --release -p chronos_simd64 --bin simd64_bench # 2,560/2,560 mutants + 31.15 Gcyc/s SWAR
./scripts/sim_gl.sh                                     # 9/9 post-P&R GL (0.230 s, Meta-Lane Test 9)
./scripts/run_sby_parallel.sh                           # 16/16 SBY suites (42/42 tasks)
./scripts/check_lean.sh ChronosMin                      # 33 pure-kernel thms (pluplu-clang + aitp)
./scripts/check_lean.sh ChronosExec                     # 43 pure-kernel RTL replay + frame decoder thms
```
