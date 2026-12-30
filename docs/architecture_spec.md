# Chronos-5 Architecture Specification (Signed-Off `ihp-sg13cmos5l` Baseline)

**Target Process:** `ihp-sg13cmos5l` (130 nm CMOS, 5 metal layers; signal routing `Metal2..Metal4`)  
**Tiny Tapeout Allocation:** `8×4` tiles (`1,724.16 × 710.64 µm` = **`1,225,257 µm²`** die / **`1,208,173 µm²`** core)  
**ISA SSOT:** `crates/isa_spec/src/lib.rs` ([isa_reference.md](file:///Users/suminkim/tt-protocol-emulator/docs/isa_reference.md))  
**GDS Signoff Report:** [phase5_signoff_report.md](file:///Users/suminkim/tt-protocol-emulator/docs/phase5_signoff_report.md)

---

## 1. Signed-Off Configuration: `5L_256x32_F8` ("Chronos-5")

| Parameter | Signed-Off Silicon Value |
|---|---|
| Independent deterministic lanes | **5** (`lane_0..lane_4`) |
| Instruction width | **32-bit orthogonal** (`op/sub/rd/rs/side_en/side_val/delay/imm9`) |
| Instruction SRAM per lane | **`RM_IHPSG13_1P_256x32_c2_bm_bist`** (`416.64 × 118.78 µm`, `5.44 ns` slow `clk→Q`) |
| Total on-chip instruction SRAM | **5 × 256 × 32b = 40 Kbit (5 KiB / 1,280 instructions)** |
| TX / RX FIFOs per lane | **8-deep × 8-bit** (`FIFO_DEPTH = 8`) |
| Per-lane bit-level engines | 32b OSR/ISR · 16b Line-Code LUT + sticky RLC · 32b programmable GF(2) LFSR/CRC · 16b fractional NCO · 16b deadline + edge-delta · 4-deep ret stack · zero-bubble HW loop · HW-enforced open-drain clamp |
| Post-P&R standard cells / area | **31,507 cells** (`433,553 µm²`, `3,221` FFs) |
| SRAM macro area | **247,442.5 µm²** (`20.2%` of 8×4 die) |
| Post-P&R utilization | **`56.37%`** core (`45.13%` non-macro stdcell) |
| Post-RCX 3-corner $f_{\max}$ | **`54.57 MHz`** slow (`1.08 V, 125 °C`) · **`88.30 MHz`** typ (`1.20 V, 25 °C`) · **`135.99 MHz`** fast (`1.32 V, −40 °C`) |
| Post-RCX signoff power (`typ` @ 50 MHz) | **`13.80 mW`** (`32.1 µW` leakage) |
| Physical signoff | **0 DRT DRC · 0 KLayout `ihp-sg13cmos5l.drc` · 0 Antenna · 0 Netgen LVS · TT Precheck PASS** |

### Why `5L_256x32_F8` Won on 5-Metal `ihp-sg13cmos5l`
- Scaling from the Phase 1 6-lane (`72.4%` util) target to **5 lanes (`56.37%` core util, `45.13%` stdcell util)** opened an unobstructed `572 × 582 µm` top-center routing atrium above `g_lane[2]`, dropping `Metal3` global routing overflow from thousands of tracks to **0 / 0 / 0 in 3 seconds** while preserving **100%** of the 32-bit ISA, 8-deep FIFOs, 16-bit inter-lane crossbar, 32-bit programmable GF(2) CRC, all 23 assembled protocol firmwares, and all Lean 4 / SBY / EQY formal proofs.
- Five concurrent deterministic lanes execute simultaneous multi-protocol workloads (e.g., I²C + SPI + 10BASE-T Ethernet + CAN 2.0B + WS2812B LED) with zero timing interference and hardware-enforced open-drain safety.

---

## 2. Exact `8×4` Tile Floorplan (Metal4-PDN-Aligned Open-Center Atrium)

- **Die:** `0 0 1724.16 710.64` µm
- **PDN Grid (locked Tiny Tapeout CMOS5L):** `FP_PDN_VPITCH = 44.96 µm`, `FP_PDN_VWIDTH = 2.1 µm`, `FP_PDN_VSPACING = 3.52 µm`, `FP_PDN_VOFFSET = 6.15 µm`, `x = 3.36 + k × 44.96`
- **All 43 top-level signal pins** sit on the top edge (`y = 710.14 µm`) across `x = 29.76 .. 191.04 µm` on `Metal4`. Placing macros at columns **`k = 5, 16, 27`** keeps the entire West I/O bay open and balances horizontal `Metal3` routing across the central atrium and inter-column corridors.
- **Routing Corridors:**
  - **West I/O escape bay:** **`228.16 µm`** wide × `710.64 µm` tall (`+37.12 µm` clear east of `ena` at `191.04 µm`)
  - **Central horizontal pin-escape highway:** `585.90 - (3.78 + 118.78) =` **`463.34 µm`** clear height
  - **Top-center open atrium (above `g_lane[2]`):** `1217.28 - (228.16 + 416.64) =` **`572.48 µm`** wide × `582.08 µm` tall
  - **Two bottom vertical inter-column corridors:** `722.72 - (228.16 + 416.64) =` **`77.92 µm`** each
  - **Right-edge margin:** `1724.16 - (1217.28 + 416.64) =` **`90.24 µm`**

| Instance | Macro | `location` `[x, y]` (µm) | `orientation` | PDN Column `k` | Pin Escape |
|---|---|---|---|---:|---|
| `g_lane[0].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[228.16, 585.90]` | `N` | `5` | DOWN → central highway |
| `g_lane[1].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[228.16, 3.78]` | `FS` | `5` | UP → central highway |
| `g_lane[2].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[722.72, 3.78]` | `FS` | `16` | UP → open central atrium |
| `g_lane[3].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[1217.28, 3.78]` | `FS` | `27` | UP → central highway |
| `g_lane[4].u_lane.u_sram` | `RM_IHPSG13_1P_256x32_c2_bm_bist` | `[1217.28, 585.90]` | `N` | `27` | DOWN → central highway |

> All 5 macros share the verified `11.24 µm` Metal4 power-column pitch (`VDD!`, `VDDARRAY!`, `VSS!`) and power cleanly via `librelane_plugin_sram_pdn.py` (`Project.ExtendPowerStripes`) with 0 KLayout DRC and 0 Netgen LVS errors.

---

## 3. Tiny Tapeout 24-Pin Interface (`info.yaml`)

In normal host-controlled mode, 5 pins carry Host SPI/IRQ and **19 pins are always free** for protocol I/O. Setting `CSR_PIN_RECLAIM = 1` releases all 5 host pins for **full 24-pin autonomous protocol execution** (reset exits reclaim mode).

| Pin | Normal Mode | Autonomous Reclaim (`CSR_PIN_RECLAIM=1`) |
|---|---|---|
| `ui_in[0]` | `HOST_SPI_CS_N` | Protocol IN 0 (`lane[0..4].pin_in[5]`) |
| `ui_in[1]` | `HOST_SPI_SCK` | Protocol IN 1 (`lane[0..4].pin_in[6]`) |
| `ui_in[2]` | `HOST_SPI_MOSI` | Protocol IN 2 (`lane[0..4].pin_in[7]`) |
| `ui_in[3..7]` | `PROTO_IN[0..4]` (5 dedicated inputs) | Protocol IN 3..7 |
| `uo_out[0]` | `HOST_SPI_MISO` | `LANE0_OUT1` |
| `uo_out[1]` | `HOST_IRQ_N` (active-low lane trap/FIFO IRQ) | `LANE1_OUT1` |
| `uo_out[2..6]` | `LANE0_OUT0 .. LANE4_OUT0` (5 dedicated outputs) | `LANE0_OUT0 .. LANE4_OUT0` |
| `uo_out[7]` | `LANE4_OUT1` | `LANE4_OUT1` |
| `uio[0..7]` | `LANE0..3_IO[0..1]` (8 bidirectional / HW open-drain) | `LANE0..3_IO[0..1]` |

---

## 4. Host SPI Slave Protocol (Matches `isa_spec` SSOT)

- **Mode:** SPI Mode 0 (`CPOL=0, CPHA=0`), MSB-first, synchronized via 2-FF edge detector (`SCK ≤ f_clk / 4`, up to ~12.5 MHz @ 50 MHz core).
- **Frame format:** `[CMD:8] [ARG0:8] [ARG1:8] [PAYLOAD...]` while `CS_N = 0`.
  - `0x00 HOST_CMD_NOP` — idle / clock-out status
  - `0x01 HOST_CMD_WRITE_SRAM` — `[lane:8] [addr:8] [word_le:32]` (auto-increments `addr` for streaming burst load)
  - `0x02 HOST_CMD_READ_SRAM` — `[lane:8] [addr:8]` → streams `[word_le:32]`
  - `0x03 HOST_CMD_WRITE_CSR` — `[csr_addr:8] [val:8]`
  - `0x04 HOST_CMD_READ_CSR` — `[csr_addr:8]` → returns `[val:8]`
  - `0x05 HOST_CMD_PUSH_TX_FIFO` — `[lane:8] [byte:8]...` (burst push)
  - `0x06 HOST_CMD_POP_RX_FIFO` — `[lane:8]` → streams `[byte:8]...`
  - `0x07 HOST_CMD_STATUS_POLL` — returns `{1'b0, halt_mask[4:0], trap_any, rx_any}` in 1 byte

### Key Global CSRs
`0x00 CSR_LANE_RUN_MASK` · `0x01 CSR_LANE_RESET_MASK` · `0x02 CSR_LANE_HALT_STATUS` · `0x03 CSR_LANE_TRAP_STATUS` · `0x04/0x05 CSR_GLOBAL_CYCLE_LO/HI` · `0x06 CSR_PIN_RECLAIM` · `0x07 CSR_TRACE_CTRL` · `0x10..0x14 CSR_LANE_PC_BASE` · `0x20..0x24 CSR_LANE_TRAP_CODE_BASE` · `0x30..0x34 CSR_LANE_STATUS_BASE` · `0x40..0x57 CSR_PIN_MAP_BASE`

---

## 5. Module Hierarchy & Formal / Physical Verification Matrix

| Module (`src/`) | Responsibility | Primary Verification Kernel |
|---|---|---|
| `gen/chronos_isa_defs.svh` | SSOT opcode/subop/CSR/SPI constants | `chronos_codegen --check` + `ISADefs.lean` |
| `chronos_sram_bb.v` | `RM_IHPSG13_1P_256x32` synthesis blackbox | LibreLane PDN + Netgen LVS + Verilator behavioral SRAM |
| `chronos_crc32.sv` | Universal 1–32b GF(2) LFSR/CRC (1 bit/cycle) | `sby` (`bitwuzla`) + `chronos_golden` lockstep + EQY |
| `chronos_fifo.sv` | Parameterized 8-deep synchronous byte FIFO | **`rIC3` unbounded** (count bounds, no overflow/underflow) + EQY |
| `chronos_line_unit.sv` | 16b Line-Code LUT + sticky Run-Length Counter | `sby` (`bitwuzla`) + USB/10BASE-T BFM + EQY |
| `chronos_lane.sv` | Full 2-stage `IF→EX` deterministic lane | **`rIC3` unbounded** (OD safety, HW loop, reset) + Verilator ↔ Rust-FFI fuzzing |
| `chronos_xbar.sv` | 5-lane event bus + mailbox stream crossbar | **`rIC3` unbounded** (non-interference, single-ack) + EQY |
| `chronos_host_spi.sv` | Streaming SPI slave loader + CSR bank | `sby` (`bitwuzla`) + Verilator BFM + EQY |
| `chronos_pin_matrix.sv` | 24-pin mux + reclaim + registered boundary | **`rIC3` unbounded** (open-drain non-contention on `uio_out/oe`) + EQY |
| `tt_um_chronos.sv` | Tiny Tapeout top wrapper (`8×4` tiles, 5 lanes) | Full Verilator Rust-FFI + LibreLane GDS/LVS/STA + TT Precheck + Post-P&R GL sim + Lean 4 timing certs (`pluplu-clang` + `aitp`) |
