# Chronos-7 ISA Reference (1-Format 32-Bit TTA — Complete Programmer's Manual)

**RTL Implementation:** [`src/chronos_tta_lane.sv`](../src/chronos_tta_lane.sv) (`462` lines, `PIPE_IR=1` zero-bubble `IF|EX` prefetch)  
**Rust SSOT & Assembler:** [`crates/chronos_tta/src/lib.rs`](../crates/chronos_tta/src/lib.rs) · [`crates/chronos_tta/src/asm.rs`](../crates/chronos_tta/src/asm.rs)  
**Lean 4 Specification:** [`formal/lean/ChronosMin.lean`](../formal/lean/ChronosMin.lean) · [`formal/lean/ChronosExec/`](../formal/lean/ChronosExec/)

> This document is self-contained: a human engineer or coding agent with **only this file** can write cycle-exact, assembler-clean Chronos-7 programs for arbitrary protocols.

---

## 1. Architecture & Reset State (Single Lane)

Each of the 5 identical lanes is a Transport-Triggered Architecture (TTA) engine executing **one uniform 32-bit instruction format** from a private `256 × 32`-bit SRAM (addresses `0..255`).

| State Element | Width / Depth | Reset Value | Notes |
| :--- | :--- | :--- | :--- |
| Instruction SRAM | `256 × 32`-bit | Loaded by host | Program MUST fit in `<= 256` words (`PC = 0..255`) |
| `r0`, `r1`, `r2`, `r3` | `4 × 16`-bit unsigned | `0` | `r0` is implicit operand/shifter for ALU & `shf_out`/`shf_in`; `r3` is implicit counter for `djnz` |
| `flag_z` | `1`-bit | `0` | Updated **ONLY** on writes to `r0..r3` (`flag_z <= (new_val == 0)`) and by `djnz` (`flag_z <= (old_r3 == 1)`). ALU instructions writing `r0..r3` update `flag_z`; `pin_*`, `shf_*`, `push`, `jmp`, `wait_*`, `nop` do **NOT** modify `flag_z`. |
| TX FIFO | `16 × 8`-bit | Empty | Host pushes bytes; lane pops via `pull` / `pull_nb` |
| RX FIFO | `16 × 8`-bit | Empty | Lane pushes low 8 bits via `push`; host pops |
| `pin_out`, `pin_oe` | `8`-bit each | `0x00`, `0x00` | Registered outputs; `pin_oe[k]=1` drives pin `k` |
| `od_mask` | `8`-bit | `0x00` | Bit `k=1` puts pin `k` in hardware-enforced open-drain mode |
| `prev_pin` | `8`-bit | `0x00` | Previous cycle's synchronized `pin_in`, used by `wait_edge` |
| `global_cyc`, `delta` | `16`-bit each | `0`, `0` | Free-running cycle counter; `delta` latches elapsed cycles between `wait_edge` hits |
| `lut16`, `line_p`, `line_s1` | `16`-bit, `1`, `1` | `0x000A`, `0`, `0` | 4-state Mealy line coder (`0x000A` = identity pass-through) |
| `rlc_en/tgt/thr/cnt/hit` | `1,1,3,3,1` | `0` | Run-length counter on line coder input |
| `lfsr`, `poly`, `crc_wm1`, `crc_refl` | `32,32,5,1` | `0xFFFFFFFF`, `0x04C11DB7`, `31`, `0` | Hardware MSB-first or reflected CRC (1..32-bit) |

### Lane 0 Physical Pad Mapping

| Lane 0 Signal | Physical Top-Level Pad | Notes |
| :--- | :--- | :--- |
| `pin_out[0]`, `pin_oe[0]` | `uio[0]` (bidir) and `uo_out[2]` (`pin_out[0]` mirror) | Primary data / `D0` / TX / 1-wire pin |
| `pin_out[1]`, `pin_oe[1]` | `uio[1]` (bidir) | Secondary data / `D1` / clock pin |
| `pin_in[0]`, `pin_in[1]` | 2-FF synchronized `uio_in[0]`, `uio_in[1]` | Adds 2-cycle sync latency uniformly to all input edges |
| `pin_in[2]`, `pin_in[3]` | 2-FF synchronized `ui_in[3]`, `ui_in[7]` | Dedicated / shared inputs |

*(Lanes 1–3 map `pin[1:0]` to `uio[3:2]`, `uio[5:4]`, `uio[7:6]` and mirror `pin_out[0]` to `uo_out[3..5]`. Lane 4 mirrors `pin_out[1:0]` to `uo_out[7:6]`.)*

---

## 2. Uniform 32-Bit Word Format

Every Chronos-7 instruction uses **one fixed 32-bit encoding** (with `delay` strictly inside the lower 16 bits for single-word Meta-Lane DMA synthesis):

| Bits | Field | Description |
| :--- | :--- | :--- |
| `[31:28]` | `dst` | Destination transport port (`0..15`) |
| `[27:24]` | `src` | Source transport port (`0..15`) |
| `[23]` | `cond` | `1` = guard execution on `flag_z` |
| `[22]` | `cinv` | `1` = invert guard (`!flag_z`) |
| `[21]` | `side` | `1` = apply `sval[3:0]` to `pin_out[3:0]` *before* `dst` pin write |
| `[20:17]` | `sval` | 4-bit side-set value |
| `[16]` | `opt` | Modifier (`byte`-mode, `djnz`, `movh`, `wait_at`, `crc_seed_hi`, `crc_step`, `init1`) |
| `[15:11]` | `delay` | `0..31` stall cycles after execute |
| `[10:0]` | `imm11` | 11-bit unsigned immediate (`0..2047`) or sub-field |

### Transport Port IDs (`dst` and `src`)

| ID | `dst` | Effect | `src` | Value Read |
| :---: | :--- | :--- | :---: | :--- |
| `0` | `NOP` | Side-set / delay only | `IMM` | `{5'd0, imm11}` (`0..2047`) |
| `1..4` | `R0..R3` | Write `r0..r3` + update `flag_z` | `R0..R3` | Current value of `r0..r3` |
| `5` | `PIN_OUT` | Set single bit (`opt=0`) or full byte (`opt=1`) | `ADD` | `(r0 + r1) mod 65536` |
| `6` | `PIN_OE` | Set single bit (`opt=0`) or full byte (`opt=1`) | `SUB` | `(r0 - r1) mod 65536` |
| `7` | `TX_XBAR` | Push `src[7:0]` to RX FIFO (`imm[3]=0`) or XBAR send (`imm[3]=1`, `dst=imm[2:0]`; `5..7` = Meta-Lane DMA) | `XOR` | `r0 ^ r1` |
| `8` | `PC_BR` | `jmp` (`opt=0`) or `djnz` on `r3` (`opt=1`) | `AND` | `r0 & r1` |
| `9` | `WAIT` | Stall until `edge` / `pin` / `evt` / `nco` / `wait_at` | `SH_MOVH` | `opt=0`: `imm[0]=1 ? r0<<1 : r0>>1`; `opt=1`: `{imm[7:0], r0[7:0]}` |
| `10` | `SHF_OUT` | Drive pin from `r0` (or line coder), shift `r0`, opt. step CRC | `PIN_IN` | `opt=0`: `pin_in[imm[2:0]]`; `opt=1`: `{8'd0, pin_in}` |
| `11` | `SHF_IN` | Sample pin (or line coder) into `r0`, opt. step CRC | `RX_XBAR` | `imm[0]=0`: TX FIFO head; `imm[0]=1`: XBAR data (`imm[1]=1` non-blocking) |
| `12` | `CRC_CFG` | `poly_lo`, `poly_hi`, `seed_lo`/`hi`, `width+refl`, `crc_step` | `CRC` | `imm[0]=0`: `lfsr[15:0]`; `imm[0]=1`: `lfsr[31:16]` |
| `13` | `LINE_CFG` | `lut_cfg`, `od_cfg`, `rlc_cfg`, `evt_cfg` | `LINE` | `{10'd0, line_p, line_s1, rlc_hit, rlc_cnt}` |
| `14` | `LOOP_NCO` | HW loop (`imm[0]=0`) or `nco_inc` (`imm[0]=1`) | `TIME` | `imm[0]=0`: `global_cyc`; `imm[0]=1`: `delta` |
| `15` | `HALT_TRAP` | `halt` (`imm[8]=0`) or fail-safe Hi-Z `trap(imm[7:0])` (`imm[8]=1`) | `STAT` | `{11'd0, xbar_v, rx_full, rx_empty, tx_full, tx_empty}` |

---

## 3. Exact Cycle Timing Rules (`PIPE_IR = 1`)

Read this section carefully — every cycle is deterministic and exact.

1. **Normal instruction with `dly=D` (`0 <= D <= 31`):**
   - Takes **`1 + D` cycles** total (`1` execute cycle + `D` stall cycles).
   - Output changes (`pin_out`, `pin_out_byte`, `pin_oe`, `pin_oe_byte`, `shf_out`, `side=`) latch on the **execute cycle** and remain **held constant for all `1 + D` cycles**.
   - Example: `pin_out 0, 1 dly=5` holds `pin 0 = 1` for **`6` cycles**.
   - Example: `pin_out 0, 1` (no `dly`, i.e., `dly=0`) holds `pin 0 = 1` for **`1` cycle**.

2. **Immediate branches (`jmp label [dly=D]` and taken `djnz label [dly=D]`):**
   - Because `PIPE_IR=1` hides the 1-cycle SRAM prefetch fill inside `dly`:
     - If `D == 0`: taken branch takes **`2` cycles** (`1` exec + `1` fill).
     - If `D >= 1`: taken branch takes **`1 + D` cycles** (`1` exec + `1` fill + `D - 1` stall) — **zero branch penalty!**
   - Not-taken `djnz` (when `old_r3 == 1`) always takes **`1 + D` cycles**.
   - **Golden Rule:** Always put `dly >= 1` on `jmp` and `djnz` when exact cycle counts matter (then taken and not-taken paths both take `1 + D` cycles!).

3. **Guarded instructions (`ifz` / `ifnz`):**
   - The guard prefix (`ifz` or `ifnz` / `if!z`) goes at the **very start of the line**.
   - When the guard is **TRUE**: the instruction executes normally (including blocking if it is `wait_*` or `pull`).
   - When the guard is **FALSE**: NO register, pin, FIFO, `side=`, or branch effect occurs, and `wait_*`/`pull` do **NOT** block — **HOWEVER, the instruction STILL consumes `1 + D` cycles!**
   - **Golden Rule:** For conditional branches with different pulse widths, guard a `jmp`:
     ```asm
     ifz jmp is_zero dly=1     ; 2 cycles whether taken or NOT taken!
     ; ... fall-through path for flag_z == 0 ...
     ```

4. **`djnz label [dly=D]` loop counter:**
   - Reads `old_r3 = r3`. Writes `r3 <= (old_r3 - 1) mod 65536`. Sets `flag_z <= (old_r3 == 1)`.
   - Jumps to `label` if `old_r3 != 1`; falls through if `old_r3 == 1`.
   - Therefore, loading `movi r3, N` (`N >= 1`) before the loop executes the loop body **exactly `N` times**.
   - **Do NOT** reuse `r3` inside a `djnz` loop! Also note `djnz` overwrites `flag_z` on every iteration.

5. **Zero-bubble hardware loop (`loop end_label, <r0..r3>`):**
   - Repeats instructions `PC+1 .. end_label` (**inclusive** — place `end_label:` **on the last instruction of the body**, not after it!) `count` times with **0 branch overhead**.
   - Requires `count_src` to be a register `r0..r3` holding `>= 2`.
   - The `loop` instruction itself executes in `1 + D` cycles (normally `dly=0`).

6. **Blocking waits & FIFO stalls:**
   - `pull reg`: blocks until `!tx_empty`, then latches `tx_dout` into `reg` (sets `flag_z <= (val == 0)`), pops TX FIFO, and executes `1 + D` cycles (so `pull r0 dly=0` consumes `1` cycle once data is ready).
   - `wait_pin <pin>, <0|1>`: executes immediately on the cycle `pin_in[pin] == level`, then stalls `D` cycles.
   - `wait_edge <pin>, <mode>`: executes immediately on the cycle `prev_pin[pin] -> pin_in[pin]` matches `mode` (`0`=rising `0→1`, `1`=falling `1→0`, `2`=either), latches `delta = global_cyc - last_edge` and `last_edge = global_cyc`, then stalls `D` cycles.
   - Remember: when `run_en` rises, `prev_pin` starts at `0`. To wait for a falling edge on an idle-high open-drain bus, the line must first be seen high for >= 1 cycle (through the 2-FF synchronizer) so `prev_pin` becomes `1` before the falling edge arrives.

---

## 4. Open-Drain Safety (`od_cfg`)

Hardware enforces **`(od_mask & pin_out & pin_oe) == 0`** every single clock cycle (it is physically impossible for an open-drain pin to actively drive high!).

When bit `k` of `od_mask` is `1` and `pin_oe[k] == 1`:
- **Write `pin_out[k] = 1` (or `pin_out_byte` bit `k=1`):** **releases** pin `k` to **Hi-Z** (`pin_oe[k]` forced `0`, `pin_out[k]` forced `0`; external pull-up pulls the wire HIGH).
- **Write `pin_out[k] = 0` (or `pin_out_byte` bit `k=0`):** **actively pulls LOW** (`pin_oe[k] = 1`, `pin_out[k] = 0`).
- **Logical value preservation:** The hardware maintains `logical_out = (pin_out & ~od_mask) | (~pin_oe & od_mask)`, so writing one pin does **not** accidentally pull down a different released open-drain pin.
- **Required setup for open-drain output:** Configure **both** `od_cfg <mask>` **and** `pin_oe_byte <mask>` (or `pin_oe <k>, 1`) so your `pin_out` values control pull-low (`0`) vs. release Hi-Z (`1`).

---

## 5. Complete Assembler Syntax Reference (`crates/chronos_tta/src/asm.rs`)

- **Labels:** `label_name:` (must have no spaces before `:`; refers to the PC of the next instruction).
- **Comments:** `; ...` or `// ...` to end of line.
- **Numbers:** decimal (`10`), hex (`0x0a`), or binary (`0b1010`). Commas between operands are optional.
- **Orthogonal modifiers:**
  - Start of line: `ifz` | `ifnz` (alias `if!z`)
  - End of line: `dly=<0..31>`, `side=<0..15|0x0..0xf>` (writes `pin_out[3:0]` **before** the instruction's own `dst` write on `do_move`, e.g., `jmp top side=0x0 dly=5`).
  - **Note:** `side=` writes all 4 bits `pin_out[3:0]` simultaneously — do **not** use `side=` to set `pin 0` if you need to preserve `pin 1..3` unless you include their desired values in the 4-bit nibble!

| Mnemonic & Exact Syntax | Semantics |
| :--- | :--- |
| `nop` | No operation (useful for `dly=` or `side=`) |
| `halt` | Stop lane cleanly, hold pins |
| `trap <code>` | Halt & **force `pin_out=0, pin_oe=0` (Hi-Z)**, latch `trap_code` |
| `movi <r0..r3>, <imm11>` | `dst <= imm11` (`0..2047`), sets `flag_z` |
| `movh <r0..r3>, <imm8>` | `dst <= {imm8, r0[7:0]}` (reads low byte of **`r0`**, NOT `dst`!), sets `flag_z` |
| `mov <dst>, <src>` | Generic transport `dst <= src` (updates `flag_z` if `dst` is `r0..r3`) |
| `add <r0..r3>` | `dst <= (r0 + r1) mod 65536`, sets `flag_z` (**1 operand only!**) |
| `sub <r0..r3>` | `dst <= (r0 - r1) mod 65536`, sets `flag_z` (**1 operand only!**) |
| `xor <r0..r3>` | `dst <= r0 ^ r1`, sets `flag_z` (**1 operand only!**) |
| `and <r0..r3>` | `dst <= r0 & r1`, sets `flag_z` (**1 operand only!**) |
| `shl <r0..r3>` | `dst <= (r0 << 1) mod 65536`, sets `flag_z` (**always shifts `r0` left by EXACTLY 1 bit — never by `r1`!**) |
| `shr <r0..r3>` | `dst <= r0 >> 1`, sets `flag_z` (**always shifts `r0` right by EXACTLY 1 bit — never by `r1`!**) |
| `pin_out <pin>, <src\|0\|1>` | Drive single bit `pin` (`0..7`) from `src[0]` or literal `0`/`1` |
| `pin_out_byte <src\|imm>` | Drive all 8 bits of `pin_out` (with `od_mask` clamp) |
| `pin_oe <pin>, <src\|0\|1>` | Set single bit `pin_oe[pin]` |
| `pin_oe_byte <src\|imm>` | Set all 8 bits of `pin_oe` |
| `pin_in <r0..r3>, <pin>` | Read `pin_in[pin]` (`0` or `1`) into reg, sets `flag_z` |
| `pin_in_byte <r0..r3>` | Read full 8-bit `pin_in` into reg, sets `flag_z` |
| `pull <r0..r3>` | Blocking pop TX FIFO byte (`0..255`) into reg, sets `flag_z` |
| `pull_nb <r0..r3>` | Non-blocking pop TX FIFO byte (`0` if empty), sets `flag_z` |
| `push <src>` | Push `src[7:0]` into RX FIFO |
| `xbar_send <lane>, <src>` | Send 16-bit `src` to lane `0..4` (or `5..7` = Meta-Lane DMA) |
| `xbar_recv <r0..r3>` | Blocking receive 16-bit XBAR word, sets `flag_z` |
| `xbar_recv_nb <r0..r3>` | Non-blocking receive 16-bit XBAR word, sets `flag_z` |
| `shf_out <pin> [msb\|lsb] [line] [crc]` | Output `r0[7]` (`msb`, `r0 <<= 1`) **or** `r0[0]` (`lsb`, default, `r0 >>= 1`) to `pin_out[pin]`. Optional `line` routes bit through 4-state Mealy `LUT16`; optional `crc` steps `lfsr`. |
| `shf_in <pin> [msb\|lsb] [line] [crc]` | Sample `pin_in[pin]` (or `line` output) into `r0[0]` (`msb`, `r0 <<= 1`: after 8 calls byte is in `r0[7:0]`, ready for `push r0`) **or** `r0[15]` (`lsb`, default, `r0 >>= 1`: after 8 calls byte is in **`r0[15:8]`** — shift right 8× via `shr r0` before `push r0`!). Optional `crc` steps `lfsr`. |
| `jmp <target\|label>` | Unconditional jump (`2c` if `dly=0`, **`1 + dly`** if `dly >= 1`) |
| `djnz <target\|label>` | `r3 <= r3 - 1`, `flag_z <= (old_r3 == 1)`, jump if `old_r3 != 1` |
| `wait_edge <pin>, <mode>` | `mode`: `0`=rising, `1`=falling, `2`=both. Latches `delta`. |
| `wait_pin <pin>, <0\|1>` | Wait until `pin_in[pin] == level` |
| `wait_evt <mask>` | Wait until `(evt_in & mask) != 0` |
| `wait_nco` / `wait_at` | Wait for NCO carry / `global_cyc >= r0` (wrap-safe signed diff) |
| `crc_cfg <width>, <refl01>` | Set CRC width (`1..32`) and reflection (`0`=MSB-first, `1`=reflected) |
| `crc_poly_lo <src\|imm>` | Write `poly[15:0]` (imm max 9-bit `0..511`; use `r0` for larger!) |
| `crc_poly_hi <src\|imm>` | Write `poly[31:16]` (imm max 9-bit `0..511`; use `r0` for larger!) |
| `crc_seed_lo <src\|imm>` | Zero-extend write `lfsr <= {16'd0, val}` |
| `crc_seed_hi <src\|imm>` | Write `lfsr[31:16]` |
| `crc_step <src\|imm>` | Manually step CRC with bit `0` of `src`/`imm` |
| `mov <r0..r3>, crc` / `mov <r0..r3>, crc, 1` | Read hardware CRC result: `lfsr[15:0]` (`imm=0`, default) or `lfsr[31:16]` (`imm=1`) |
| `lut_cfg <src\|imm> [init1]` | Write `lut16` (`init1` sets `line_p=1`, else `0`; clears `line_s1`) |
| `od_cfg <src\|imm>` | Write 8-bit `od_mask` (imm max `255`) |
| `rlc_cfg <en> <tgt> <thr>` | Configure run-length counter (`en`/`tgt` in `0..1`, `thr` in `0..7`) |
| `evt_cfg <src\|imm>` | Set/clear event bus bits (`set = val[7:0]`, `clr = val[15:8]`) |
| `loop <end_label>, <r0..r3>` | Zero-bubble HW loop `PC+1 .. end_label` inclusive, count from reg (`>= 2`) |
| `nco_inc <src\|imm> [clr]` | Set NCO increment (`clr` resets `nco_acc <= 0`) |
| `tta dst=<d> src=<s> imm=<i11> [opt]` | Universal raw fallback encoding any of the `2^32` words |

### `STAT` & `LINE` Source Bits

- **`mov r0, stat`:** bit `0` = `tx_empty`, bit `1` = `tx_full`, bit `2` = `rx_empty`, bit `3` = `rx_full`, bit `4` = `xbar_in_valid`.
- **`mov r0, line`:** bits `[2:0]` = `rlc_cnt`, bit `3` = `rlc_hit`, bit `4` = `line_s1`, bit `5` = `line_p`.

---

## 6. Two Generic Idioms

### Idiom A: Exact Multi-Cycle Delay (> 32 cycles) Using `djnz`

Because `dly` maxes out at `31` (giving `32` cycles per instruction), hold a pin level for e.g. `100` cycles with `djnz`:

```asm
pin_out 0, 1 dly=3     ; 4 cycles (pin 0 = 1)
movi r3, 12            ; 1 cycle  (loop runs 12 times)
hold_lp:
  djnz hold_lp dly=7   ; 12 * (1 + 7) = 96 cycles -> total wait = 100? Wait: 4 + 1 + 96 = 101c!
                       ; (Adjust initial dly=2 -> 3 + 1 + 96 = 100 exact cycles!)
```

### Idiom B: Safe Open-Drain Pull-Low & Release-High

```asm
od_cfg 0x01            ; pin 0 is hardware open-drain (cannot drive active HIGH)
pin_oe_byte 0x01       ; enable open-drain control on pin 0
pin_out 0, 1 dly=9     ; logical 1 -> Hi-Z released (pulled HIGH) for 10 cycles
pin_out 0, 0 dly=9     ; logical 0 -> actively pulled LOW for 10 cycles
pin_out 0, 1           ; release back to Hi-Z HIGH
```

---

## 7. Common Pitfall Checklist (Verify Before Returning Code!)

1. **ALU syntax & 1-bit shifts:** `add r0`, `sub r0`, `xor r0`, `and r0`, `shl r0`, `shr r0` take **ONE** register operand (destination). Binary ops always read `r0` and `r1`; **`shl <dst>` and `shr <dst>` ALWAYS shift `r0` by EXACTLY 1 BIT (`r0 << 1` or `r0 >> 1`) — they NEVER use `r1` as a shift count!** To shift by 8 bits (e.g., packing `{b1, b0}`), run `shl r0` 8 times (or in a `djnz` loop).
2. **`shf_in` byte placement:** `shf_in <pin> msb` shifts into `r0[0]`, so after 8 bits the byte is already in `r0[7:0]` (ready for `push r0`). `shf_in <pin> lsb` shifts into `r0[15]`, so after 8 bits the byte is in **`r0[15:8]`** — you MUST execute 8× `shr r0` before `push r0` (which pushes `r0[7:0]`)!
3. **`dly` range:** `0 <= dly <= 31`. Never write `dly=32` or higher!
4. **`movi` range:** `0 <= imm <= 2047` (`0x7FF`). Use `movi r0, lo8` + `movh dst, hi8` for 16-bit values `> 2047`.
5. **Testing a single bit of `r0`:** Save `r0` in `r2`, load bitmask into `r1`, do `and r0`, check `ifz`/`ifnz jmp ... dly=1`, then restore `mov r0, r2`!
6. **`shf_out msb` uses `r0[7]`**, NOT `r0[15]`! And it shifts `r0` left by 1, so after 8 calls on a byte loaded via `pull r0`, all 8 bits MSB-first have been sent.
7. **Guard placement & cycle cost:** Put `ifz` / `ifnz` at the **start** of the line. Remember a skipped guarded instruction still takes `1 + dly` cycles!
8. **Counting `djnz` iterations:** `movi r3, N` followed by `djnz` executes the body **exactly `N` times** (not `N+1`). Always use `dly >= 1` on `jmp`/`djnz` when exact cycle alignment is required.
9. **Preserving `r3`:** Never clobber `r3` inside a `djnz` loop (e.g., for an inner delay — save outer count in `r2` or unroll!).
10. **Checking `pin_in` after `wait_edge`:** `pin_in[1:0]` passes through a 2-FF synchronizer (both edges shifted equally by +2 cycles). On open-drain buses, wait for the line to be observed high before waiting for a falling edge if `prev_pin` starts at `0`.
11. **Open-drain polarity:** With `od_cfg 0x01` and `pin_oe_byte 0x01`, `pin_out 0, 1` releases to Hi-Z HIGH and `pin_out 0, 0` pulls LOW.
12. **Zero invented mnemonics:** Only use mnemonics listed in Section 5 above (e.g., no `cmp`, `beq`, `bne`, `call`, `ret`, `inc`, `dec`, `or`, `not`, `push_imm`).
13. **Program length:** Total instructions MUST be `<= 256` words.

---

See all 28 assembled flagship programs in [`firmware_tta/`](../firmware_tta/) (none of which are used in the isolated blind coding-agent benchmark).
