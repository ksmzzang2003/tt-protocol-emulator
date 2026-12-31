<!---

This file is used to generate your project datasheet.

-->

## How it works

**Chronos-5** is a 5-lane, zero-bubble, SRAM-programmable deterministic protocol emulator targeting the IHP 130 nm CMOS5L (`ihp-sg13cmos5l`) 8×4 Tiny Tapeout slot (`1,724.16 × 710.64 µm`). Rather than hardcoding fixed UART/SPI/I²C peripherals, each of the 5 independent execution lanes runs 32-bit orthogonal microcode out of its own foundry `RM_IHPSG13_1P_256x32_c2_bm_bist` SRAM macro (**40 Kbit / 1,280 instructions total**), enabling post-fabrication adaptation to unplanned serial protocols.

### Per-Lane Hardware Primitives
- **Zero-bubble direct-SRAM fetch (`IF → EX`):** Executes directly from `A_DOUT` with a single-cycle `pc` / branch / loop update and 4-deep return stack.
- **Line-code & framing engine:** Programmable 16-entry `LUT16` encoder/decoder + sticky run-length counter (`RLC`) for NRZ, NRZI, Manchester, differential Manchester, and bit-stuffing/unstuffing (USB 1.1 LS, CAN 2.0B, 10BASE-T).
- **Universal 1..32-bit GF(2) LFSR/CRC unit:** Single-bit-per-cycle inline parity, Maxim CRC8, CAN CRC15, USB CRC5/CRC16, and IEEE 802.3 Ethernet CRC32.
- **Cycle-exact timing & auto-baud:** Dedicated FF→FF 16-bit fractional NCO, hardware deadline comparison (`wait_at`), edge-delta capture (`wait_edge`), and zero-overhead hardware loops (`at_loop_end`).
- **FIFO & inter-lane crossbar:** 8-deep TX/RX byte FIFOs per lane plus an 8-bit sticky event bus and 16-bit mailbox stream crossbar for zero-host protocol bridges (e.g., SPI→XBar→UART).
- **Hardware safety:** Global open-drain clamp across all 8 `uio` pads (`od_mask & uio_out & uio_oe == 0`) and **fail-safe trap pin disengage** (any `trap` forces all lane pins to hi-Z `pin_out = 0, pin_oe = 0`).

### Pin Mapping & Autonomous 24-Pin Reclaim
- **Normal mode (`CSR_PIN_RECLAIM = 0`):** 5 pins serve the Host SPI Mode 0 slave + `HOST_IRQ_N` (`ui[0..2]`, `uo[0..1]`), leaving 19 pins for concurrent protocol I/O (`ui[3..7]`, `uo[2..7]`, `uio[0..7]`).
- **Autonomous reclaim mode (`CSR_PIN_RECLAIM = 1`):** Safely isolates Host SPI (`CS_N` clamped high) and releases all 24 digital I/Os for standalone protocol operation. Reset returns to normal host mode.

### Verification Stack
- **Rust SSOT (`isa_spec`, `chronos_asm`, `chronos_golden`, `chronos_fw`, `chronos_synth`, `chronos_dsl`)** with **108 assembled protocol firmwares** (`85` added strictly post-freeze with zero RTL edits; all fitting in `<= 256` words) — including flagship **100 Mb/s RMII RX header match**, **12 Mb/s USB-FS TX (NRZI+RLC+8c SE0)**, and **autonomous host-disconnected open-drain I²C target**.
- **Verilator 5.055 C++20↔Rust-FFI:** 1,024,000-cycle lockstep fuzzing (`0` mismatches), 50k X-pessimism test, **29/29 behavioral BFM compliance suites (108 firmwares, 0 edge-only checks)**, **64/64 blind capture→infer→synth→hot-swap runs**, **2,500/2,500 planted-fault stress cases**, **exhaustive LUT16/RLC/CRC Atlas proof**, and **8/8 post-P&R gate-level tests**.
- **Formal & proof-carrying certificates:** **`41/41` SymbiYosys formal tasks** across 15 suites (`aiger rIC3` unbounded + `smtbmc bitwuzla`), 6/6 + 2 EQY RTL-to-SG13CMOS5L-Gate equivalence proofs, **63/63 (`100.0%`) mutation testing**, structural CDC/reset audit PASS, and **`333` audited Lean 4.38 theorems** (`0` forbidden axioms) independently re-checked by `pluplu-clang` (`272.0 ms`) and `aitp` (`562.8 ms`).
- **Official Tiny Tapeout Cloud CI & Live Demos:** **4/4 ALL GREEN** — `gds` ✅, `gl_test` ✅, `precheck` ✅, `viewer` ✅ ([Live 3D GDS Viewer](https://ksmzzang2003.github.io/tt-protocol-emulator/)), plus live [**Interactive Playground**](https://ksmzzang2003.github.io/tt-protocol-emulator/playground/), `test` ✅, `docs` ✅, and `Hardware Freeze Check` ✅.

## How to test

1. **Power & reset:** Apply `ena = 1`, assert `rst_n = 0` for at least 4 cycles, then release `rst_n = 1`. Core clock runs up to 66.7 MHz (60 MHz nominal, 48 MHz for USB 1.1 LS).
2. **Host SPI Mode 0 frames (`CS_N = ui[0]`, `SCK = ui[1]`, `MOSI = ui[2]`, `MISO = uo[0]`, MSB-first, `SCK ≤ f_clk / 4`):**
   - `0x01 WRITE_SRAM [lane] [addr] [w0..w3]...`: Burst-load 32-bit little-endian instructions into a halted lane's SRAM.
   - `0x02 READ_SRAM [lane] [addr] [r0..r3]...`: Burst-read back 32-bit little-endian SRAM words (no extra dummy byte).
   - `0x03 WRITE_CSR [csr] [val]` / `0x04 READ_CSR [csr] [val]`: 3-byte frame (`ST_RWAIT` completes before byte 2 clocks) to control `CSR_LANE_RUN_MASK` (`0x00`), `CSR_LANE_RESET_MASK` (`0x01`), `CSR_PIN_RECLAIM` (`0x06`), and inspect lane PC/trap/status registers.
   - `0x05 PUSH_TX_FIFO [lane] [byte]...` / `0x06 POP_RX_FIFO [lane] [byte]...`: Streaming burst FIFO access (pop consecutive bytes inside a single `CS_N` assertion).
   - `0x07 STATUS_POLL`: Single-byte poll returning `{1'b0, halt_mask[4:0], trap_any, rx_any}`.
3. **Host SDKs:** Verified against real 5-lane Verilated `tt_um_chronos` via [`host/c/chronos_host.h`](../host/c/chronos_host.h) (C99 single-header) and [`host/micropython/chronos.py`](../host/micropython/chronos.py) (RP2350 MicroPython).
4. **Quick smoke test:** Load `firmware/uart_tx.asm` into Lane 0, push `"CHRONOS"` into Lane 0 TX FIFO, set `CSR_LANE_RUN_MASK = 0x01`, and observe 1 Mbaud 8N1 serial output on `uo[2]` / `uio[0]` at 60 MHz (60 cycles/bit).
5. **Automated suite:** Run `make verify-all` for RTL/formal/EQY/Rust/Lean checks, `make sim-gl` for post-P&R GL sim, and `make host-sdk-silicon` for silicon-verified C99 SDK tests.

## External hardware

No special external hardware is required beyond a standard Tiny Tapeout demo board / RP2350 host driving SPI Mode 0 on `ui[0..2]` and reading `uo[0..1]`. Optional off-the-shelf peripherals can be attached directly to `uio[0..7]`, `uo[2..7]`, and `ui[3..7]` (with appropriate pull-ups for open-drain buses such as I²C, 1-Wire, PS/2, or CAN transceiver).
