# Chronos-6 Architecture Specification (Locked Phase 1 Baseline)

**Target Process:** `ihp-sg13cmos5l` (130 nm CMOS, 5 metal layers)  
**Tiny Tapeout Allocation:** `8x4` tiles (`1,724.16 × 710.64 µm` = **`1,225,257 µm²`**)  
**ISA SSOT:** `crates/isa_spec/src/lib.rs` ([isa_reference.md](file:///Users/suminkim/tt-protocol-emulator/docs/isa_reference.md))  
**Measured PPA Basis:** [ppa_pareto_report.md](file:///Users/suminkim/tt-protocol-emulator/docs/ppa_pareto_report.md)

---

## 1. Locked Winning Configuration: `6L_256x32_F8` ("Chronos-6")

| Parameter | Locked Value |
|---|---|
| Independent deterministic lanes | **6** (`lane_0..lane_5`) |
| Instruction width | **32-bit orthogonal** (`op/sub/rd/rs/side_en/side_val/delay/imm9`) |
| Instruction SRAM per lane | **`RM_IHPSG13_1P_256x32_c2_bm_bist`** (`416.64 × 118.78 µm`, `5.44 ns` slow `clk→Q`) |
| Total on-chip instruction SRAM | **6 × 256 × 32b = 48 Kbit (6 KiB / 1,536 instructions)** |
| TX / RX FIFOs per lane | **8-deep × 8-bit** (`FIFO_DEPTH = 8`) |
| Per-lane bit-level engines | 32b OSR/ISR · 16b Line-Code LUT + sticky RLC · 32b programmable GF(2) LFSR/CRC · 16b fractional NCO · 16b deadline + edge-delta · 4-deep ret stack · zero-bubble HW loop · HW-enforced open-drain clamp |
| Measured proto stdcell area | **339,545 µm²** (`25,924` cells, `2,870` FFs) |
| Measured SRAM macro area | **296,931 µm²** (`24.2%` of 8×4 die) |
| Effective stdcell utilization (proto) | **40.1%** (leaves ~15% headroom for full pin crossbar, Host SPI DMA, CTS, decaps → ~50–55% final P&R target) |
| Estimated slow-corner $f_{\max}$ (`1.08V, 125°C`) | **`121.6 MHz`** (IF = `7.91 ns`, EX = `8.22 ns`; **~1.8× margin** over 66.7 MHz TT max clock) |
| **Phase 4 Stretch Option** | `6L_512x32_F8` (96 Kbit / 12 KiB) — shares identical Metal4-PDN `x` coordinates (`3.36`, `632.80`, `1262.24`), 1-line swap if LibreLane 5-metal routing confirms margin |

### Why `6L_256x32_F8` Beats Every Alternative
- **vs `4L_512x32_F8`:** 50% more concurrent protocol lanes (6 vs 4 — e.g. simultaneous UART + SPI + I²C + USB-LS + 10BASE-T TX + RX/bridge) and `+12.4 MHz` higher slow-corner $f_{\max}$ (`121.6` vs `109.2 MHz`).
- **vs `6L_512x32_F4`:** Drops effective proto utilization from `52.2%` to **`40.1%`** (critical on 5-metal `sg13cmos5l` once Phase 2 adds full 24-pin matrix, full Host SPI readback, CTS, and decaps) AND keeps full 8-deep FIFOs AND gains `+12.4 MHz` slow-corner $f_{\max}$.
- **vs `6L_256x32_F4`:** Doubles FIFO depth (8 vs 4) for only `+0.3%` utilization (`40.1%` vs `39.8%`).

---

## 2. Exact `8x4` Tile Floorplan (Metal4-PDN-Aligned)

- **Die:** `0 0 1724.16 710.64` µm
- **PDN Grid (from `ref/sram-example/config.json`):** `FP_PDN_VPITCH = 44.96 µm`, `FP_PDN_VWIDTH = 2.1 µm`, `FP_PDN_VSPACING = 3.52 µm`, `FP_PDN_VOFFSET = 6.15 µm`, `x = 3.36 + k × 44.96`
- **Routing Corridors:**
  - **Central horizontal pin-escape highway:** `710.64 - 2 × (3.78 + 118.78) =` **`465.52 µm`** clear height!
  - **Two vertical inter-column corridors:** `632.80 - (3.36 + 416.64) =` **`212.80 µm`** each!
  - **Right-edge margin:** `1724.16 - (1262.24 + 416.64) =` **`45.28 µm`**

| Instance | Macro | `location` [x, y] (µm) | `orientation` | PDN Column `k` | Pin Escape |
|---|---|---|---|---:|---|
| `g_lane[0].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[3.36, 3.78]` | `FS` | `0` | UP → central highway |
| `g_lane[1].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[632.80, 3.78]` | `FS` | `14` | UP → central highway |
| `g_lane[2].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[1262.24, 3.78]` | `FS` | `28` | UP → central highway |
| `g_lane[3].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[3.36, 588.08]` | `N` | `0` | DOWN → central highway |
| `g_lane[4].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[632.80, 588.08]` | `N` | `14` | DOWN → central highway |
| `g_lane[5].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[1262.24, 588.08]` | `N` | `28` | DOWN → central highway |

> All 6 macros share the verified `11.24 µm` Metal4 power-column pitch (`VDD!`, `VDDARRAY!`, `VSS!`) confirmed in `.tools/IHP-Open-PDK/ihp-sg13cmos5l/libs.ref/sg13cmos5l_sram/lef/RM_IHPSG13_1P_256x32_c2_bm_bist.lef` and power cleanly via `librelane_plugin_sram_pdn.py` (`Project.ExtendPowerStripes`).

---

## 3. Tiny Tapeout 24-Pin Interface (`info.yaml`)

In normal host-controlled mode, 5 pins carry Host SPI/IRQ and **19 pins are always free** for protocol I/O. Setting `CSR_PIN_RECLAIM = 1` releases all 5 host pins for **full 24-pin autonomous protocol execution** (reset exits reclaim mode).

| Pin | Normal Mode | Autonomous Reclaim (`CSR_PIN_RECLAIM=1`) |
|---|---|---|
| `ui_in[0]` | `HOST_SPI_CS_N` | Protocol IN 0 |
| `ui_in[1]` | `HOST_SPI_SCK` | Protocol IN 1 |
| `ui_in[2]` | `HOST_SPI_MOSI` | Protocol IN 2 |
| `ui_in[3..7]` | `PROTO_IN[0..4]` (5 dedicated inputs) | Protocol IN 3..7 |
| `uo_out[0]` | `HOST_SPI_MISO` | Protocol OUT 0 |
| `uo_out[1]` | `HOST_IRQ_N` (active-low lane trap/FIFO IRQ) | Protocol OUT 1 |
| `uo_out[2..7]` | `PROTO_OUT[0..5]` (6 registered outputs) | Protocol OUT 2..7 |
| `uio[0..7]` | `PROTO_IO[0..7]` (8 bidirectional / HW open-drain) | Protocol IO 0..7 |

---

## 4. Host SPI Slave Protocol (Matches `isa_spec` SSOT)

- **Mode:** SPI Mode 0 (`CPOL=0, CPHA=0`), MSB-first, synchronized via 2-FF edge detector (`SCK ≤ f_clk / 4`, up to ~15 MHz @ 60 MHz core).
- **Frame format:** `[CMD:8] [ARG0:8] [ARG1:8] [PAYLOAD...]` while `CS_N = 0`.
  - `0x00 HOST_CMD_NOP` — idle / clock-out status
  - `0x01 HOST_CMD_WRITE_SRAM` — `[lane:8] [addr:8] [word_le:32]` (auto-increments `addr` for streaming burst load!)
  - `0x02 HOST_CMD_READ_SRAM` — `[lane:8] [addr:8]` → streams `[word_le:32]`
  - `0x03 HOST_CMD_WRITE_CSR` — `[csr_addr:8] [val:8]`
  - `0x04 HOST_CMD_READ_CSR` — `[csr_addr:8]` → returns `[val:8]`
  - `0x05 HOST_CMD_PUSH_TX_FIFO` — `[lane:8] [byte:8]...` (burst push)
  - `0x06 HOST_CMD_POP_RX_FIFO` — `[lane:8]` → streams `[byte:8]...`
  - `0x07 HOST_CMD_STATUS_POLL` — returns `{halt_mask[5:0], trap_any, rx_any}` in 1 byte

### Key Global CSRs
`0x00 CSR_LANE_RUN_MASK` · `0x01 CSR_LANE_RESET_MASK` · `0x02 CSR_LANE_HALT_STATUS` · `0x03 CSR_LANE_TRAP_STATUS` · `0x04/0x05 CSR_GLOBAL_CYCLE_LO/HI` · `0x06 CSR_PIN_RECLAIM` · `0x07 CSR_TRACE_CTRL` · `0x10..0x15 CSR_LANE_PC_BASE` · `0x20..0x25 CSR_LANE_TRAP_CODE_BASE` · `0x30..0x35 CSR_LANE_STATUS_BASE` · `0x40..0x57 CSR_PIN_MAP_BASE`

---

## 5. Phase 2 Module Hierarchy & Formal Proof Obligations

| Module (`src/`) | Responsibility | Primary Verification Kernel |
|---|---|---|
| `gen/chronos_isa_defs.svh` | SSOT opcode/subop/CSR/SPI constants | `chronos_codegen --check` + `ISADefs.lean` |
| `chronos_sram_wrap.sv` | `RM_IHPSG13_1P_256x32` wrapper + BIST tie-off | Verilator + LibreLane PDN check |
| `chronos_crc32.sv` | Universal 1–32b GF(2) LFSR/CRC (1 bit/cycle) | `sby` (`bitwuzla`) + `chronos_golden` lockstep |
| `chronos_fifo.sv` | Parameterized 8-deep synchronous byte FIFO | **`rIC3` unbounded** (count bounds, no overflow/underflow) |
| `chronos_line_unit.sv` | 16b Line-Code LUT + sticky Run-Length Counter | `sby` (`bitwuzla`) + USB/10BASE-T BFM |
| `chronos_lane.sv` | Full 2-stage `IF→EX` deterministic lane | **`rIC3` unbounded** (OD safety, HW loop, reset) + Verilator ↔ Rust-FFI fuzzing |
| `chronos_xbar.sv` | 6-lane event bus + mailbox stream crossbar | **`rIC3` unbounded** (non-interference, single-ack) |
| `chronos_host_spi.sv` | Streaming SPI slave loader + CSR bank | `sby` (`bitwuzla`) + Verilator BFM |
| `chronos_pin_matrix.sv` | 24-pin mux + reclaim + registered boundary | **`rIC3` unbounded** (open-drain non-contention on `uio_out/oe`) |
| `tt_um_chronos.sv` | Tiny Tapeout top wrapper (`8x4` tiles) | Full Verilator Rust-FFI + `EQY` RTL→Gate + Lean 4 timing certs (`pluplu-clang` + `aitp`) |
