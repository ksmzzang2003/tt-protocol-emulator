# Chronos-7 ISA Reference (1-Format 32-Bit TTA)

**Implementation:** [`src/chronos_tta_lane.sv`](../src/chronos_tta_lane.sv) (`462` lines, `PIPE_IR=1` zero-bubble `IF|EX` prefetch)  
**Rust SSOT & Assembler:** [`crates/chronos_tta/src/lib.rs`](../crates/chronos_tta/src/lib.rs) · [`crates/chronos_tta/src/asm.rs`](../crates/chronos_tta/src/asm.rs)  
**Lean 4 Specification:** [`formal/lean/ChronosMin.lean`](../formal/lean/ChronosMin.lean) (`unpack_pack` proven pure-kernel)

## 1. Uniform 32-Bit Word Format

Every Chronos-7 instruction uses **exactly one encoding format** — with `delay` strictly inside the lower 16 bits for single-word Meta-Lane synthesis:

| Bits | Field | Description |
| :--- | :--- | :--- |
| `[31:28]` | `dst` | Destination transport port (`0..15`) |
| `[27:24]` | `src` | Source transport port (`0..15`) |
| `[23]` | `cond` | Guard execution on `flag_z` |
| `[22]` | `cinv` | Invert guard (`!flag_z`) |
| `[21]` | `side` | Apply `sval[3:0]` to `pin_out[3:0]` *before* `dst` pin write |
| `[20:17]` | `sval` | 4-bit side-set pin value |
| `[16]` | `opt` | Modifier (byte-mode, `DJNZ`, `MOVH`, `WAIT_AT`, `seed_hi`, `CRC_STEP`, etc.) |
| `[15:11]` | `delay` | `0..31` stall cycles after execute (zero-bubble branch hiding for `delay >= 1`) |
| `[10:0]` | `imm11` | 11-bit immediate / sub-field |

## 2. Destinations (`dst`) & Sources (`src`)

| ID | `dst` | Semantics | `src` | Semantics |
| :---: | :--- | :--- | :---: | :--- |
| `0` | `NOP` | Side-set / delay only | `IMM` | `{5'd0, imm11}` |
| `1..4` | `R0..R3` | Write GP reg + update `flag_z` | `R0..R3` | Read GP reg |
| `5` | `PIN_OUT` | Bit or byte (`opt=1`) output | `ADD` | `r0 + r1` |
| `6` | `PIN_OE` | Bit or byte (`opt=1`) output enable | `SUB` | `r0 - r1` |
| `7` | `TX_XBAR` | Push RX FIFO (`imm[3]=0`) or XBAR send (`imm[3]=1`, `dst=imm[2:0]`; `5..7` = Meta-Lane DMA!) | `XOR` | `r0 ^ r1` |
| `8` | `PC_BR` | `JMP` (`opt=0`) or `DJNZ R3` (`opt=1`) | `AND` | `r0 & r1` |
| `9` | `WAIT` | `edge` / `pin` / `evt` / `nco` / `wait_at` | `SH_MOVH` | `shl`/`shr` (`opt=0`) or `{imm[7:0], r0[7:0]}` (`opt=1`) |
| `10` | `SHF_OUT` | Shift `r0` out (`msb`/`line`/`crc`) | `PIN_IN` | Single pin or byte (`opt=1`) |
| `11` | `SHF_IN` | Shift pin (or `line`) into `r0` (`msb`/`line`/`crc`) | `RX_XBAR` | Pop TX FIFO (`imm[0]=0`) or XBAR recv (`imm[0]=1`; `imm[1]=1` non-blocking) |
| `12` | `CRC_CFG` | `poly_lo`, `poly_hi`, `seed_lo`/`hi`, `width+refl`, `crc_step` | `CRC` | `lfsr[15:0]` / `lfsr[31:16]` |
| `13` | `LINE_CFG` | `lut_cfg` (4-state Mealy), `od_cfg`, `rlc_cfg`, `evt_cfg` | `LINE` | `{line_p, line_s1, rlc_hit, rlc_cnt}` |
| `14` | `LOOP_NCO` | Zero-bubble HW loop (`imm[0]=0`) or `nco_inc` (`imm[0]=1`) | `TIME` | `global_cyc` (`imm[0]=0`) or `delta_q` (`imm[0]=1`) |
| `15` | `HALT_TRAP` | `halt` (`imm[8]=0`) or fail-safe Hi-Z `trap(imm[7:0])` (`imm[8]=1`) | `STAT` | `{xbar_v, rx_full, rx_empty, tx_full, tx_empty}` |

## 3. Lossless Text Assembly (`crates/chronos_tta/src/asm.rs`)

Guaranteed lossless round-trip across **all `2^32` words** (`4,096/4,096` random words + `28/28` flagships verified by `cargo test -p chronos_tta`):

```asm
; Labels, comments, orthogonal guards/side-set/delay
pin_oe_byte 0x01
movi r3, 8
bit_lp:
  shf_out 0 lsb
  djnz bit_lp dly=8
halt
```

See all 28 assembled flagship programs in [`firmware_tta/`](../firmware_tta/).
