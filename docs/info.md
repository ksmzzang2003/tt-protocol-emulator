<!---

This file is used to generate your project datasheet.

-->

## How it works

**Chronos-7** is a 5-lane, zero-bubble, 1-instruction-format Transport-Triggered Architecture (TTA) protocol emulator targeting the IHP 130 nm CMOS5L (`ihp-sg13cmos5l`) 8×4 Tiny Tapeout slot (`1,724.16 × 710.64 µm`). Rather than hardcoding fixed UART/SPI/I²C peripherals, each of the 5 independent execution lanes runs uniform 32-bit TTA microcode (`src/chronos_tta_lane.sv`, `462` lines) out of its own foundry `RM_IHPSG13_1P_256x32_c2_bm_bist` SRAM macro (**40 Kbit / 1,280 instructions total**), enabling post-fabrication adaptation — and **zero-host autonomous on-chip self-synthesis** — for unplanned serial protocols.

### Per-Lane Hardware Primitives
- **Uniform 1-format 32-bit TTA with zero-bubble `IF|EX` prefetch (`PIPE_IR=1`):** `[31:28] dst`, `[27:24] src`, `[23] cond`, `[22] cinv`, `[21] side`, `[20:17] sval`, `[16] opt`, `[15:11] delay` (inside lower 16b for Meta-Lane synthesis), `[10:0] imm11`. Zero-bubble 1w/2w/Nw hardware loops and fast-path immediate branch hiding (`1 + delay` constant-time taken & fall-through).
- **4-State Universal Mealy `LUT16` + sticky `RLC`:** Backward-compatible 2-state mode (`lut16[15:4] == 0`: NRZ `0x000A`, NRZI `0x0009`) plus unlocked 4-state Mealy mode (`line_s1_q`, full 16 bits): **100BASE-TX MLT-3 (`0x7866`)**, **T1 Bipolar AMI (`0x3CAA`)**, and **1-cycle 3-tap majority hardware deglitcher (`0xAAE8`)**.
- **Factored single-XOR universal 1..32-bit GF(2) LFSR/CRC unit (MSB + Reflected):** Proven equivalent in pure-kernel Lean 4 (`ChronosMin.crcStep_equiv_msb` / `crcStep_equiv_refl`) and Yosys SAT. Supports both MSB-first and native reflected (`reflect=1`) Modbus RTU `0xA001` (`0x0BC4`), Dallas/Maxim 1-Wire `0x8C` (`0x82`), CAN `0x4599`, and IEEE `0xEDB88320`.
- **FIFO-16 & Autonomous Meta-Lane DMA Crossbar:** 16-deep TX/RX byte FIFOs per lane (`ALLOW_SIMUL_FULL_PUSH(0)`), 8-bit sticky event bus, and 16-bit mailbox stream crossbar. Virtual destinations **`dst = 5, 6, 7`** route directly to `chronos_host_spi.sv` (`META_CTRL`, `META_LO`, `META_HI_COMMIT`), letting Lane 0 autonomously rewrite halted peer-lane SRAM and atomically hot-swap protocols with **`CS_N = 1` forever** (strict Host SPI priority & halted-lane write guard proven by `meta_dma_iso.sby` `rIC3` + `ChronosMin.tta_meta_*`).
- **Hardware safety & full 2-FF CDC:** Full **2-FF CDC-safe synchronizers** on all 16 external protocol inputs (`ui_in[7:0]`, `uio_in[7:0]`) plus 2-FF/3-FF Host SPI sync; global open-drain clamp across all 8 `uio` pads (`logical_out` fix preserving released OD pins); and **fail-safe trap pin disengage** (`trap` forces `pin_out = 0, pin_oe = 0`).

### Pin Mapping & Autonomous 24-Pin Reclaim
- **Normal mode (`CSR_PIN_RECLAIM = 0`):** 5 pins serve Host SPI Mode 0 slave + `HOST_IRQ_N` (`ui[0..2]`, `uo[0..1]`), leaving 19 pins for concurrent protocol I/O (`ui[3..7]`, `uo[2..7]`, `uio[0..7]`).
- **Autonomous reclaim mode (`CSR_PIN_RECLAIM = 1`):** Safely isolates Host SPI (`CS_N` clamped high) and releases all 24 digital I/Os for standalone protocol operation. Reset returns to normal host mode.

### Verification Stack (Chronos-7)
- **Silicon Signoff (`16m 17s` local 5-metal LibreLane):** **`75.48 / 119.96 / 181.41 MHz`** Post-RCX (`0` setup/hold vios @ `13.5 ns`, **`+15.48 MHz` SS margin above `60 MHz`**), **`28,210` stdcells**, **`3,654` DFFs**, **`56.35%` core util**, **`1.677 m` WL**, **`201,236` vias**, `0` DRT DRC, `0` KLayout DRC (`160.29 s`), `0` Antenna (`190` diodes), `0` Netgen LVS (`28,219 == 28,219` devs / `28,200 == 28,200` nets), Official TT Precheck **PASS**, `uio` typ skew **`76.8r / 63.4f ps`**.
- **28/28 Full-Fidelity Semantic Flagships (`789` words total, max `82/256w`, 0 edge-only):** All semantically decoded on Verilated RTL + **`1,000,000/1,000,000` lockstep (`0` mismatches)** + **Apple `/usr/sbin/tcpdump` decode of 10BASE-T UDP (`0x19C7F82F`) & ICMP (`0xF5919C2F`)** + lossless TTA text assembler (`4,096/4,096` random words round-trip).
- **Post-PnR Gate-Level & CI:** **`9/9` post-PnR GL (`44,551` cycles in `0.473 s` = `94.16 kcycles/s`, incl. Meta-Lane GL Test 9 & live hot-swap GL Test 7 `402` bg periods `0` bad)** + **green cocotb RTL (`0.78 s`), GL (`16.43 s`), and Cloud `gds` (`650c82b`)**.
- **Formal, SWAR, Splice & Blind Challenge:** **`16/16` SBY (`42/42` tasks, incl. `tta_isa_miter`, `tta_lane_safe`, `meta_dma_iso`, `chip_top_formal`)**, **`8/8` EQY**, **`689,152`-check 4-state Atlas (`15.6 ms`, `0` err)**, **`76` pure-kernel Lean 4 theorems (`33` `ChronosMin` + `43` `ChronosExec` RTL replay, `0` forbidden axioms, `pluplu-clang` + `aitp`)**, **`2,560/2,560` SWAR mutants killed in `36.6 µs`**, **`20.38 Gcyc/s` compiled SWAR (`228,237×` vs 5L `iverilog`)**, **`0.576 ms` warm incremental `chronos_splice`**, **`64/64` blind synth (`0.249 s`)**, live **`drand` round `#6778070` (`16/16` novel, `0.064 s`)**, **20-run zero-tool Try-1 Blind Agent Ablation (`pro 10/10`, `flash 8/10`, Phase B `8/8` on post-PnR GL)**, **`$0` Silicon-Physics Virtual Lab** (6-corner PVT, 4-corner SDF, `7/7+3/3` analog stress `1.23M` GL cyc), structural **CDC audit PASS** (`459` CTS nets), **ECP5 Yosys synth** (`5 DP16KD`, `7,596 LUT4`, `2,616 FF`, `0` problems, `6.89 s`), silicon-verified C99 & MicroPython Host SDKs, and **Real Rust WASM Playground (`90,974 B`, `28` flagships + `10` blind-agent Try-1)**. *Disclosure: FPGA/Host SDK/analog verification is synthesis + simulation/GL only; no physical FPGA or RP2350 bench capture has been performed yet.*

## How to test

1. **Power & reset:** Apply `ena = 1`, assert `rst_n = 0` for at least 4 cycles, then release `rst_n = 1`. Worst-case PVT (`1.08 V / 125 °C`) closes up to **`75.48 MHz`** (`13.5 ns` signoff); typical silicon (`1.20 V / 25 °C`) closes **`119.96 MHz`**.
2. **Host SPI Mode 0 frames (`CS_N = ui[0]`, `SCK = ui[1]`, `MOSI = ui[2]`, `MISO = uo[0]`, MSB-first, `SCK ≤ f_clk / 4`):**
   - `0x01 WRITE_SRAM [lane] [addr] [w0..w3]...`: Burst-load 32-bit little-endian TTA words into a halted lane's SRAM.
   - `0x02 READ_SRAM [lane] [addr] [r0..r3]...`: Burst-read back 32-bit little-endian SRAM words.
   - `0x03 WRITE_CSR [csr] [val]` / `0x04 READ_CSR [csr] [val]`: Control `CSR_LANE_RUN_MASK` (`0x00`), `CSR_LANE_RESET_MASK` (`0x01`), `CSR_PIN_RECLAIM` (`0x06`), and inspect trap status/code (`0x03`, `0x20`).
   - `0x05 PUSH_TX_FIFO [lane] [byte]...` / `0x06 POP_RX_FIFO [lane] [byte]...`: Streaming burst FIFO access.
   - `0x07 STATUS_POLL`: Returns `{1'b0, halt_mask[4:0], trap_any, rx_any}`.
3. **Quick smoke test:** Load `firmware_tta/uart_tx.asm` into Lane 0, push `"Chronos7!"` into Lane 0 TX FIFO, set `CSR_LANE_RUN_MASK = 0x01`, and observe 8N1 serial output on `uo[2]` / `uio[0]`.
4. **Automated suite:** Run `./scripts/verify_fast.sh` for RTL/formal/EQY/Atlas/CDC/Lean/SWAR/28-flagship/GL checks.

## External hardware

No special external hardware is required beyond a standard Tiny Tapeout demo board / RP2350 host driving SPI Mode 0 on `ui[0..2]` and reading `uo[0..1]`. Optional off-the-shelf peripherals can be attached directly to `uio[0..7]`, `uo[2..7]`, and `ui[3..7]` (with appropriate pull-ups for open-drain buses such as I²C, 1-Wire, PS/2, or CAN transceiver).
