<!---

This file is used to generate your project datasheet.

-->

## How it works

**Chronos-5.1** is a 5-lane, zero-bubble, SRAM-programmable deterministic protocol emulator targeting the IHP 130 nm CMOS5L (`ihp-sg13cmos5l`) 8×4 Tiny Tapeout slot (`1,724.16 × 710.64 µm`). Rather than hardcoding fixed UART/SPI/I²C peripherals, each of the 5 independent execution lanes runs 32-bit orthogonal microcode out of its own foundry `RM_IHPSG13_1P_256x32_c2_bm_bist` SRAM macro (**40 Kbit / 1,280 instructions total**), enabling post-fabrication adaptation to unplanned serial protocols.

### Per-Lane Hardware Primitives
- **Zero-bubble direct-SRAM fetch (`IF → EX`):** Executes directly from `A_DOUT` with a single-cycle `pc` / branch / loop update and 4-deep return stack.
- **Line-code & framing engine:** Programmable 16-entry `LUT16` encoder/decoder + sticky run-length counter (`RLC`) for NRZ, NRZI, Manchester, differential Manchester, and bit-stuffing/unstuffing (USB 1.1 LS, CAN 2.0B, 10BASE-T).
- **Universal 1..32-bit GF(2) LFSR/CRC unit (MSB + Reflected):** Single-bit-per-cycle inline parity, Maxim CRC8, CAN CRC15, USB CRC5/CRC16, IEEE 802.3 Ethernet CRC32, **plus native hardware bit-reflection (`reflect=1`)** for standard Modbus RTU `0xA001`, Maxim `0x8C`, and IEEE `0xEDB88320`.
- **Cycle-exact timing & auto-baud:** Dedicated FF→FF 16-bit fractional NCO, hardware deadline comparison (`wait_at`), edge-delta capture (`wait_edge`), and zero-overhead hardware loops (`at_loop_end`).
- **FIFO & inter-lane crossbar:** **16-deep (`FIFO_DEPTH=16`)** TX/RX byte FIFOs per lane plus an 8-bit sticky event bus and 16-bit mailbox stream crossbar for zero-host protocol bridges (e.g., SPI→XBar→UART) and single-burst 14-delta wire capture.
- **Hardware safety & full 2-FF CDC:** **Full 2-FF CDC-safe synchronizers** on all 16 external protocol inputs (`ui_in[7:0]`, `uio_in[7:0]`) plus 2-FF/3-FF Host SPI sync; global open-drain clamp across all 8 `uio` pads (`od_mask & uio_out & uio_oe == 0`); and **fail-safe trap pin disengage** (any `trap` forces all lane pins to hi-Z `pin_out = 0, pin_oe = 0`).

### Pin Mapping & Autonomous 24-Pin Reclaim
- **Normal mode (`CSR_PIN_RECLAIM = 0`):** 5 pins serve the Host SPI Mode 0 slave + `HOST_IRQ_N` (`ui[0..2]`, `uo[0..1]`), leaving 19 pins for concurrent protocol I/O (`ui[3..7]`, `uo[2..7]`, `uio[0..7]`).
- **Autonomous reclaim mode (`CSR_PIN_RECLAIM = 1`):** Safely isolates Host SPI (`CS_N` clamped high) and releases all 24 digital I/Os for standalone protocol operation. Reset returns to normal host mode.

### Verification Stack (Chronos-5.1, `phase9-chronos51-v1`)
- **Rust SSOT (`isa_spec`, `chronos_asm`, `chronos_golden`, `chronos_fw`, `chronos_synth`, `chronos_dsl`, `chronos_wasm`)** with **108 assembled protocol firmwares** (`85` post-freeze, all fitting in `<= 256` words) and a **real Rust WebAssembly browser playground**.
- **Verilator 5.055 C++20↔Rust-FFI:** 1,024,000-cycle lockstep fuzzing (`0` mismatches), 50k X-pessimism test, **29/29 semantic BFM compliance suites (108 firmwares, 0 edge-only checks)**, **6/6 multi-layer interop suites**, **64/64 blind capture→infer→synth→hot-swap runs (`32` clean + `32` `±1c` jittered, single-burst FIFO16, zero `3*T` probe cheat)**, **2,500/2,500 planted-fault stress cases**, **exhaustive `427,008`-check LUT16/RLC/CRC Atlas proof**, and **8/8 post-P&R gate-level tests** (`109,728` cycles in `1.002 s`).
- **Formal & proof-carrying certificates:** **15/15 SymbiYosys suites (`41/41` tasks**, `aiger rIC3` unbounded + `smtbmc bitwuzla`), **`103/103` (`100.0%`) mutation testing** (incl. 40 full `chronos_lane` / 2-FF / reflected-CRC / FIFO16 mutants), structural CDC/reset audit **PASS** (`3,912` DFFs, `0` latches, `3,917/3,917` `.CLK/.A_CLK` on CTS nets), fresh live `drand` round `#6776025` (**16/16 novel protocols**), and **359 audited Lean 4.38 theorems** (`Architecture.lean` + `DatapathProofs.lean` + `BranchingProtocol.lean` + `108` FW certs, `0` forbidden axioms) independently re-checked by `pluplu-clang` and `aitp`.
- **Silicon signoff (`5L_256x32_F16_2FF_REFL`):** **`57.59 / 94.28 / 147.03 MHz`** Post-RCX (`0` setup vios @ `18.0 ns` / `55.56 MHz` worst-case PVT; `60 MHz` runs with `+34.28 MHz` margin at typ `1.20 V / 25 °C`), `0` hold vios, `0` DRT DRC, `0` KLayout DRC, `0` Antenna, `0` Netgen LVS (`36,948` devices / `36,774` nets), Official TT Precheck **PASS**, 3-corner `ps`-exact pin skew measured (`uio_out`: `245.6r / 233.2f ps` typ @ `0.039 pF`).
- **FPGA synthesis package:** Turnkey ECP5/Artix-7 package synthesized with Yosys `synth_ecp5 -abc9` (`5 DP16KD`, `14,403 LUT4`, `2,874 TRELLIS_FF`, `0` problems). *Disclosure: FPGA/Host SDK verification is synthesis + simulation/GL only; no physical FPGA or RP2350 bench run has been performed yet.*

## How to test

1. **Power & reset:** Apply `ena = 1`, assert `rst_n = 0` for at least 4 cycles, then release `rst_n = 1`. Worst-case PVT (`1.08 V / 125 °C`) closes up to **`57.59 MHz`** (`18.0 ns` / `55.56 MHz` signoff); typical silicon (`1.20 V / 25 °C`) closes **`94.28 MHz`** (60 MHz nominal, 48 MHz for USB 1.1 LS).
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
