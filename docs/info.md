<!---

This file is used to generate your project datasheet.

-->

## How it works

**Chronos-6** is a 5-lane, zero-bubble, SRAM-programmable deterministic protocol emulator targeting the IHP 130 nm CMOS5L (`ihp-sg13cmos5l`) 8×4 Tiny Tapeout slot (`1,724.16 × 710.64 µm`). Rather than hardcoding fixed UART/SPI/I²C peripherals, each of the 5 independent execution lanes runs 32-bit orthogonal microcode out of its own foundry `RM_IHPSG13_1P_256x32_c2_bm_bist` SRAM macro (**40 Kbit / 1,280 instructions total**), enabling post-fabrication adaptation — and **zero-host autonomous on-chip self-synthesis** — for unplanned serial protocols.

### Per-Lane Hardware Primitives
- **Zero-bubble direct-SRAM fetch (`IF → EX`):** Executes directly from `A_DOUT` with a single-cycle `pc` / branch / loop update and 4-deep return stack.
- **4-State Universal Mealy `LUT16` + sticky `RLC`:** Backward-compatible 2-state mode (`lut16[15:4] == 0`: NRZ `0x000A`, NRZI `0x0009`) plus unlocked 4-state Mealy mode (`line_s1_q`, full 16 bits): **100BASE-TX MLT-3 (`0x7866`)**, **T1 Bipolar AMI (`0x3CAA`)**, and **1-cycle 3-tap majority hardware deglitcher (`0xAAE8`)**.
- **Factored single-XOR universal 1..32-bit GF(2) LFSR/CRC unit (MSB + Reflected):** Proven equivalent to the unfactored two-path spec in Lean 4 (`Chronos.CellForge.crcStep_factored_eq_spec`) and Yosys SAT, shrinking each unit from **`351` cells / `3,392.78 µm²` → `222` cells / `2,363.86 µm²` (`−36.75%` cells / `−30.33%` area, `−516` cells / `−4,115.66 µm²` chip-wide across 4 lanes)**. Supports both MSB-first and native reflected (`reflect=1`) Modbus RTU `0xA001`, Maxim `0x8C`, and IEEE `0xEDB88320`.
- **Cycle-exact timing & auto-baud:** Dedicated FF→FF 16-bit fractional NCO (phase-conservation & `<1` tick error forever proven in `Chronos.NCOProof`), hardware deadline comparison (`wait_at`), edge-delta capture (`wait_edge`), and zero-overhead hardware loops (`at_loop_end`).
- **FIFO-16 & Autonomous Meta-Lane DMA Crossbar:** **16-deep (`FIFO_DEPTH=16`)** TX/RX byte FIFOs per lane (`ALLOW_SIMUL_FULL_PUSH(0)`) plus an 8-bit sticky event bus and 16-bit mailbox stream crossbar. Virtual destinations **`dst = 5, 6, 7`** route directly to `chronos_host_spi.sv` (`META_CTRL`, `META_LO`, `META_HI_COMMIT`), letting Lane 0 autonomously rewrite halted peer-lane SRAM and atomically hot-swap protocols with **`CS_N = 1` forever** (strict Host SPI priority, halted-lane write guard proven by `meta_dma_iso.sby` `rIC3` + `Chronos.Machine.meta_hotswap_*`).
- **Hardware safety & full 2-FF CDC:** **Full 2-FF CDC-safe synchronizers** on all 16 external protocol inputs (`ui_in[7:0]`, `uio_in[7:0]`) plus 2-FF/3-FF Host SPI sync; global open-drain clamp across all 8 `uio` pads (`od_mask & uio_out & uio_oe == 0`); and **fail-safe trap pin disengage** (any `trap` forces all lane pins to hi-Z `pin_out = 0, pin_oe = 0`).

### Pin Mapping & Autonomous 24-Pin Reclaim
- **Normal mode (`CSR_PIN_RECLAIM = 0`):** 5 pins serve the Host SPI Mode 0 slave + `HOST_IRQ_N` (`ui[0..2]`, `uo[0..1]`), leaving 19 pins for concurrent protocol I/O (`ui[3..7]`, `uo[2..7]`, `uio[0..7]`).
- **Autonomous reclaim mode (`CSR_PIN_RECLAIM = 1`):** Safely isolates Host SPI (`CS_N` clamped high) and releases all 24 digital I/Os for standalone protocol operation. Reset returns to normal host mode.

### Verification Stack (Chronos-6, `phase11-chronos6-lean-forge-v1`)
- **Two-Tier Protocol Portfolio (`39` Tier-1 Flagships + `73` Archive = `112` FWs):** Leads with **39 full-fidelity flagship firmwares** (adding `mlt3_100basetx_tx`, `ami_t1_4state_tx`, `deglitch_rx`, and `meta_self_synth`) plus **73 compact post-freeze flexibility archive demos** (transparently disclosing scaled dividers), runnable inside the **real Rust WebAssembly browser playground**.
- **Verilator 5.055 C++20↔Rust-FFI & External Wire Verification:** 1,024,000-cycle lockstep fuzzing (`0` mismatches), 50k X-pessimism test, **30/30 semantic BFM compliance suites (`0` edge-only checks)**, **6/6 multi-layer interop suites (`0.008 s`)**, **independent Apple `/usr/sbin/tcpdump` decode of raw Manchester `.pcap` (`IEEE 802.3 + IPv4 + ICMP` 42B `0xb1a8127e` & `UDP` 54B `0x974c4986`, zero bad cksum)**, **64/64 blind capture→infer→synth→hot-swap runs (`0.383 s`, `294,832` bg edges, `0c` jitter)**, **2,500/2,500 planted-fault stress cases (`0.832 s`)**, **exhaustive `689,152`-check 4-state Mealy Atlas (`524,288` LUT16 + `131,072` RLC + `33,792` CRC steps, `0` err)**, and **9/9 post-P&R gate-level tests** (`132,144` cycles in `0.946 s` = `139.62 kcycles/s`, incl. **GL Test 9 Zero-Host Autonomous Meta-Lane Self-Synthesis `T=12c→20c, CS_N=1, Lane 2/3 jitter=0c`**).
- **Formal & Lean-Forge Stack:** **18/18 SymbiYosys suites (`48/48` tasks**, `aiger rIC3` unbounded + `smtbmc bitwuzla`, incl. **`isa_rtl_miter`**, **`chip_top_formal`**, and **`meta_dma_iso`**), **`103/103` (`100.0%`) mutation testing (`38.30 s`)**, structural CDC/reset audit **PASS** (`4,004` DFFs, `0` latches, `4,009/4,009` `.CLK/.A_CLK` on `504` CTS nets), **`CellForge`** (`6/6` micro `sg13cmos5l` compound-cell kernels matching ABC `14c / 128.82 µm²` + macro `chronos_crc32` **`−36.75%` cells / `−30.33%` area**, `SAT=PASS`), **`SuperOpt`** (`5` delay+side-set fusions, `11` consts `19→15` words `−21.1%`), fresh live `drand` round `#6776025` (**16/16 novel protocols**), and **436 audited Lean 4.38 theorems** (`0` forbidden axioms) independently re-checked by `pluplu-clang` (`277.1 ms`) and `aitp` (`518.5 ms`).
- **Silicon signoff (`5L_256x32_F16_2FF_REFL_M4_META`):** **`58.47 / 94.40 / 146.67 MHz`** Post-RCX (`0` setup & `0` hold vios @ `17.2 ns` / `58.14 MHz` worst-case PVT; `+34.40 MHz` margin for 60 MHz typ), `36,504` stdcells, `64.71%` core util, `2.430 m` WL (`−45 mm` vs 5.2), `293,306` vias, `0` DRT DRC, `0` KLayout DRC (`182.87 s`), `0` Antenna (`85` DRT diodes), `0` Netgen LVS (`36,513 == 36,513` devs / `36,307 == 36,307` nets), Official TT Precheck **PASS**, `456.6 ps` typ setup clk skew (`uio_out`: **`103.1r / 90.0f ps`** typ @ `0.039 pF`).
- **FPGA synthesis package:** Turnkey ECP5/Artix-7 package synthesized with Yosys `synth_ecp5 -abc9` (`5 DP16KD`, `14,203 LUT4`, `2,966 TRELLIS_FF`, `401 CCU2C`, `0` problems). *Disclosure: FPGA/Host SDK verification is synthesis + simulation/GL only; no physical FPGA or RP2350 bench run has been performed yet.*

## How to test

1. **Power & reset:** Apply `ena = 1`, assert `rst_n = 0` for at least 4 cycles, then release `rst_n = 1`. Worst-case PVT (`1.08 V / 125 °C`) closes up to **`58.47 MHz`** (`17.2 ns` / `58.14 MHz` signoff); typical silicon (`1.20 V / 25 °C`) closes **`94.40 MHz`** (60 MHz nominal, 48 MHz for USB 1.1 LS).
2. **Host SPI Mode 0 frames (`CS_N = ui[0]`, `SCK = ui[1]`, `MOSI = ui[2]`, `MISO = uo[0]`, MSB-first, `SCK ≤ f_clk / 4`):**
   - `0x01 WRITE_SRAM [lane] [addr] [w0..w3]...`: Burst-load 32-bit little-endian instructions into a halted lane's SRAM.
   - `0x02 READ_SRAM [lane] [addr] [r0..r3]...`: Burst-read back 32-bit little-endian SRAM words (no extra dummy byte).
   - `0x03 WRITE_CSR [csr] [val]` / `0x04 READ_CSR [csr] [val]`: 3-byte frame (`ST_RWAIT` completes before byte 2 clocks) to control `CSR_LANE_RUN_MASK` (`0x00`), `CSR_LANE_RESET_MASK` (`0x01`), `CSR_PIN_RECLAIM` (`0x06`), and inspect lane PC/trap/status registers.
   - `0x05 PUSH_TX_FIFO [lane] [byte]...` / `0x06 POP_RX_FIFO [lane] [byte]...`: Streaming burst FIFO access (pop consecutive bytes inside a single `CS_N` assertion).
   - `0x07 STATUS_POLL`: Single-byte poll returning `{1'b0, halt_mask[4:0], trap_any, rx_any}`.
3. **Host SDKs:** Verified against real 5-lane Verilated `tt_um_chronos` via [`host/c/chronos_host.h`](../host/c/chronos_host.h) (C99 single-header) and [`host/micropython/chronos.py`](../host/micropython/chronos.py) (RP2350 MicroPython).
4. **Quick smoke test:** Load `firmware/uart_tx.asm` into Lane 0, push `"CHRONOS"` into Lane 0 TX FIFO, set `CSR_LANE_RUN_MASK = 0x01`, and observe 1 Mbaud 8N1 serial output on `uo[2]` / `uio[0]` at 60 MHz (60 cycles/bit).
5. **Automated suite:** Run `make verify-all` for RTL/formal/EQY/Rust/Lean checks, `make sim-gl` for post-P&R GL sim (9/9), and `make host-sdk-silicon` for silicon-verified C99 SDK tests.

## External hardware

No special external hardware is required beyond a standard Tiny Tapeout demo board / RP2350 host driving SPI Mode 0 on `ui[0..2]` and reading `uo[0..1]`. Optional off-the-shelf peripherals can be attached directly to `uio[0..7]`, `uo[2..7]`, and `ui[3..7]` (with appropriate pull-ups for open-drain buses such as I²C, 1-Wire, PS/2, or CAN transceiver).
