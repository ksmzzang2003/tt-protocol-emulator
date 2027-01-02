# Chronos-7 (`tt_um_chronos`) — One Format. Any Protocol.

[![gds](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/gds.yaml)
[![test](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/test.yaml)
[![docs](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/docs.yaml)
[![Hardware Freeze Check](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml/badge.svg?branch=chronos-7)](https://github.com/ksmzzang2003/tt-protocol-emulator/actions/workflows/hw_freeze.yaml)

**Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition** · IHP 130 nm CMOS5L (`8×4` tiles, `1.225 mm²`) · **Frozen 17/17 SHA-256** · **Cloud `gds` ✅**

> **Judges: Start Here (60-Second Tour)**
> - **Watch the Demo (`1080p`, narrated):** [`docs/chronos7-demo.mp4`](docs/chronos7-demo.mp4)
> - **Try Real Silicon in Browser (Rust WASM, `38` programs):** https://ksmzzang2003.github.io/tt-protocol-emulator/playground/
> - **Explore the Signed-Off Die (3D GDS):** https://ksmzzang2003.github.io/tt-protocol-emulator/
> - **Read the Story:** [`WRITEUP.md`](WRITEUP.md) · [7-Layer Verification](docs/verification.md) · [Blind Agent Ablation (`20` runs)](docs/blind_agent_trial.md) · [`$0` Silicon-Physics Lab](docs/silicon_physics_verification.md) · [Physical Limits](docs/physical_limits.md) · [AI Usage](AI_USAGE.md)
> - **Reproduce in ~9 s:** `./scripts/check_hardware_freeze.sh && ./scripts/verify_fast.sh`

![Chronos-7 8x4 Signed-Off GDSII Layout](docs/chronos7_gds_layout.png)

*Official Tiny Tapeout signed-off GDSII render (`28,210` stdcells, 5× `256×32` foundry SRAM macros, `0` DRC, `0` Antenna, `0` LVS, **`75.48 MHz`** worst-case slow-corner post-RCX).*

---

## Why Chronos-7?

1. **Minimalism Closed Timing & Freed Headroom:** Every lane executes **one uniform 32-bit transport-triggered instruction format** in **`462` lines of SystemVerilog** (`−58.8%` vs. Chronos-6's `1,121`). Shrinking the hardware didn't trade away performance — it delivered **`75.48 MHz` SS** (`+15.48 MHz` above `60 MHz` nominal), **`−22.7%` stdcells**, **`−31.0%` wirelength**, and **`3.77×` faster signoff** (`16m 17s`).
2. **Flexibility Proven Blind — Not Just Claimed:** Beyond **`28/28` zero-stub semantic flagships** (avg `28.2w`, max `82/256w`) and **`334c` concurrent UART+SPI+I²C**, Chronos-7 passed **`64/64` blind unknown-protocol synth**, live **`drand` round `#6778070` (`16/16` novel)**, and a **20-run zero-tool Try-1 blind coding-agent ablation** on frozen post-PnR gates (**`pro 10/10`, `flash 4/6 → 4/4` on unseen HW CRC-8, BMC RX, SSI RX, and Full-Duplex 3-wire**; `0` tool calls verified across all 20 transcripts).
3. **Autonomous Self-Synthesis & 7-Layer Proof:** On post-PnR gates (**GL Test 9**, `CS_N=1` forever), Lane 0 measures an unknown wire, synthesizes fresh 32-bit TTA instructions on-chip, and hot-swaps Lane 1 (`T=12c → 20c`) with **`0c` peer jitter**. Everything is backed by **`76` pure-kernel dual-kernel Lean 4 theorems**, **`42/42` SBY tasks**, **`2,560/2,560` SWAR mutants in `36.6 µs`**, **`0.576 ms` warm incremental DAG**, and a **`$0` Silicon-Physics Virtual Lab** (6-corner PVT, 4-corner SDF, `1.23M`-cyc analog stress + Apple `tcpdump`).

![Chronos 4-Generation Evolution & PPA](docs/figures/chronos_evolution_ppa.svg)

---

## Architecture at a Glance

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

## Signed-Off Scorecard (Chronos-7)

All **17/17** silicon SHA-256 hashes are frozen in [`docs/results/hardware_freeze.sha256`](docs/results/hardware_freeze.sha256). Full details: [`WRITEUP.md`](WRITEUP.md) · [`docs/verification.md`](docs/verification.md).

| Metric | Value | Notes |
|---|---|---|
| **Stdcells / DFFs** | **`28,210` / `3,654`** | `−22.7%` stdcells, `−8.7%` DFFs vs Chronos-6; `56.35%` core util (`45.10%` stdcell) |
| **Post-RCX 3-Corner $f_{\max}$** | **`75.48` / `119.96` / `181.41 MHz`** | `0` setup/hold vios @ `13.5 ns`; **`+15.48 MHz` SS margin** above `60 MHz` nominal |
| **Physical Signoff** | **`0` DRC / `0` Ant / `0` LVS / PASS** | KLayout DRC PASS, Netgen LVS **`28,219 == 28,219`**, TT Precheck PASS (`16m 17s`); **Cloud `gds` ✅** (`650c82b`, identical frozen silicon) |
| **Protocol Portfolio** | **`28/28` flagships (`0` stubs)** | `789w` total, max `82/256w`, `4,096/4,096` asm RT, `334c` concurrent UART+SPI+I²C, Apple `tcpdump` UDP+ICMP |
| **Post-P&R Gate-Level Sim** | **`9/9` PASS (`0.473 s`)** | `44,551` cyc incl. GL 7 live hot-swap & **GL 9 Zero-Host Meta-Lane (`CS_N=1`, `0c` jitter)**; cocotb CI ✅ |
| **Blind Flexibility Proofs** | **`64/64` · `16/16` · `18/20` GL** | Blind synth `64/64`, `drand #6778070` `16/16`, **20-run zero-tool Try-1 (`pro 10/10`, `flash 8/10`, Phase B `8/8`)** |
| **Verification Loop Speed** | **`20.38 Gcyc/s` · `0.576 ms` DAG** | **`228,237×`** vs 5L `iverilog` (`simd64_speedup_bench.json`); **`2,560/2,560` mutants in `36.6 µs`**; `4,246×` warm DAG |
| **Formal & Lean 4** | **`76` Lean (`33`+`43`), `42/42` SBY** | Pure-kernel `pluplu-clang` + `aitp` (`0` bad ax, incl. 28/28 RTL replay), `8/8` EQY, `689,152` Atlas, CDC PASS |
| **`$0` Silicon-Physics Lab** | **`7/7+3/3` · `4/4` SDF · 6-PVT** | `±10%` OCV, `3.50 ns` jitter, `MTBF>10¹³ yr`, `t_co=1,430/890/580 ps`, `1.23M` GL cyc (Cat5 `tcpdump`, `300k` 5L soak) |
| **FPGA Synth & Host SDKs** | **`7,596 LUT4` (`0` problems)** | ECP5 `5 DP16KD` (`−46.5%` vs C-6) + C99/MicroPython SDKs *(synth/sim only — no physical board run yet)* |

---

## Chronos Evolution

| Version | ISA / Lane SV | Stdcells | Post-RCX $f_{\max}$ (SS / TT / FF) | Flagships | GL Sim | Lean 4 |
|---|---:|---:|---:|---:|---:|---:|
| Chronos-5 (`phase5`) | Multi / `~1,050` | `~36.3k` | `54.57 / 88.30 / 135.99 MHz` | `23` core | `8/8` | `220` |
| Chronos-6 (`cmos5l`) | Multi / `1,121` | `36,504` | `58.47 / 94.40 / 146.67 MHz` | `39` (+73 arch) | `9/9` | `436` |
| Chronos-Min (`chronos-min`) | **1-fmt / `462`** | **`28,210`** | **`75.48 / 119.96 / 181.41 MHz`** | `12` | `3/3` | `23` pure |
| **Chronos-7 (`chronos-7`)** | **1-fmt / `462`** | **`28,210`** | **`75.48 / 119.96 / 181.41 MHz`** | **`28` (`0` stubs)** | **`9/9` (`0.473 s`)** | **`76` pure (`33`+`43`, `0` bad ax)** |

---

## Repository Map

```text
src/            Chronos-7 RTL (5 TTA lanes, Mealy4 LUT16, factored CRC32, Meta-Lane DMA, 2-FF CDC, FIFO16)
crates/         Rust SSOT (ISA, assembler, golden model, SWAR sim, splice DAG, WASM, blind evaluator)
firmware_tta/   28 full-fidelity flagship protocol programs (*.asm, lossless round-trip)
formal/         Lean 4 pure-kernel proofs (76 thms: 33 ChronosMin + 43 ChronosExec), SBY suites, EQY specs
sim/ tb/ test/  Verilator benches, 9/9 post-P&R GL, 4-corner SDF, analog stress lab, cocotb RTL + GL
host/ fpga/     C99 + RP2350 MicroPython Host SDKs; ECP5 FPGA synthesis package
docs/           WRITEUP, verification, figures, 1080p demo video, blind agent trial, WASM playground
scripts/        verify_fast, harden_local, sim_gl, phys_sta_sweep, sim_sdf_3corner, sim_phys_bench, check_lean
```

---

## Quick Verification

```bash
./scripts/check_hardware_freeze.sh                      # 17/17 frozen silicon SHA-256
./scripts/verify_fast.sh                                # 16/16 parallel gates (~8.6 s warm)
cargo run --release -p chronos_tta --bin concurrent_3proto_demo # UART+SPI+I2C concurrent (334c overlap)
./scripts/run_blind_agent_eval.sh                       # 20 Try-1 blind agent runs on RTL + post-PnR GL
./scripts/check_lean.sh ChronosMin && ./scripts/check_lean.sh ChronosExec # 76 pure-kernel thms
```
