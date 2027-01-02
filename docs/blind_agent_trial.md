# Blind Coding-Agent Flexibility Trial (`$0`, Zero-Tool, Try-1, Phase A + Phase B Ablation)

**Thesis tested:** A protocol emulator's third-party flexibility depends on whether **`docs/isa_reference.md`** is precise and unambiguous enough that *any* isolated coding agent—with zero repository access, zero example firmwares, zero simulator feedback, and zero tools—can write cycle-exact firmware for never-before-seen wire protocols that runs on **both Verilated RTL and the frozen 28,210-cell post-PnR gate-level netlist (`tt_submission/tt_um_chronos.v`)** on the **very first try**.

## Headline Result (20 Isolated Try-1 Runs, `TOTAL_TOOL_CALLS = 0`)

| Cohort | Exact Model ID (from transcript) | Try-1 ASM + Round-Trip | Verilated RTL Pass | Frozen Post-PnR GL (`tt_um_chronos.v`) | RTL ↔ GL Parity |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **Phase A — `pro`** (6 TX + OD) | `gemini-helium-tiered-xhigh` | **6 / 6 (100.0%)** | **6 / 6 (100.0%)** | **6 / 6 (100.0%)** | **6 / 6** |
| **Phase A — `flash`** (6 TX + OD) | `gemini-4-hydrogen-tiered-high` | **6 / 6 (100.0%)** | **4 / 6 (66.7%)** | **4 / 6 (66.7%)** | **6 / 6** |
| **Phase B — `pro`** (4 CRC/RX/Duplex) | `gemini-helium-tiered-xhigh` | **4 / 4 (100.0%)** | **4 / 4 (100.0%)** | **4 / 4 (100.0%)** | **4 / 4** |
| **Phase B — `flash`** (4 CRC/RX/Duplex) | `gemini-4-hydrogen-tiered-high` | **4 / 4 (100.0%)** | **4 / 4 (100.0%)** | **4 / 4 (100.0%)** | **4 / 4** |
| **Combined `pro`** | `gemini-helium-tiered-xhigh` | **10 / 10 (100.0%)** | **10 / 10 (100.0%)** | **10 / 10 (100.0%)** | **10 / 10** |
| **Combined `flash`** | `gemini-4-hydrogen-tiered-high` | **10 / 10 (100.0%)** | **8 / 10 (80.0%)** | **8 / 10 (80.0%)** | **10 / 10** |
| **Grand Total** | **2 tiers × 10 unseen protocols** | **20 / 20 (100.0%)** | **18 / 20 (90.0%)** | **18 / 20 (90.0%)** | **20 / 20** |

### Controlled Doc-Precision Ablation (Phase A → Phase B)
- **Phase A** revealed a single shared failure mode across both `flash` misses (`nec_ir_tx`, `hdlc_stuff_tx`): `flash` wrote `movi r1, 8; shl r0`, assuming `shl` shifts by `r1` instead of by `1` bit. Even those two runs got every timing pulse, flag, and 5-ones bit-stuff right on Try 1.
- Between Phase A and Phase B, we made **three strictly general clarifications** to [`docs/isa_reference.md`](isa_reference.md) (zero protocol spoilers, zero hardware changes):
  1. `shl`/`shr` always shift `r0` by **EXACTLY 1 bit — never by `r1`!**
  2. `shf_in` byte placement (`msb` → `r0[7:0]` ready for `push r0`; `lsb` → `r0[15:8]`, shift right 8× before `push r0`).
  3. Added explicit table row for `mov <r0..r3>, crc` / `mov <r0..r3>, crc, 1`.
- **Phase B result on 4 harder held-out protocols** (HW CRC-8, asynchronous self-clocked Bi-Phase Mark RX, master-clocked SSI encoder RX, and full-duplex 3-wire Microwire slave): **`8 / 8` (100.0%) PASS on Try 1 across BOTH `pro` (`4/4`) and `flash` (`4/4`)** on both Verilated RTL and the frozen 28,210-cell post-PnR gate-level netlist (`flash` lifted from `66.7%` → **`100.0%`**, and beat `pro` on code compactness: `18–38` words vs `37–253` words!).

- **Hardware freeze:** `0` changes to `src/`, `info.yaml`, `tt_submission/`, or `.github/` (all 17/17 freeze SHA-256 hashes unchanged).
- **Zero manual edits:** Every submission under [`docs/blind_agent_submissions/`](blind_agent_submissions/) is the verbatim, unedited Try-1 ```` ```asm ... ``` ```` block returned by the subagent.
- **Zero tool calls (`0` across all 20 transcripts):** Audited mechanically across all 20 JSONL transcripts — every single subagent executed exactly `2` steps (`SYSTEM_MESSAGE`, `PLANNER_RESPONSE`) with `tool_calls=0`.

---

## Experimental Design

1. **10 never-before-seen protocols** (verified absent from `firmware_tta/` and `docs/isa_reference.md` via grep):
   - **Phase A (6 TX + Open-Drain protocols, baseline manual):**
     - `wiegand26_tx`: Dual-line `D0`/`D1` active-low 26-bit MSB-first access-control signaling (`0x0B42468`, zero collisions).
     - `dmx512_tx`: RS-485 lighting frame (`BREAK >= 88c`, `MAB >= 8c`, 5 bytes `8N2` at `10c/bit`, `[00, FF, 80, 40, 01]`).
     - `nec_ir_tx`: Pulse-distance IR frame (`64c` lead mark, `32c` lead space, 32 LSB-first bits `[55, AA, 13, EC]`, stop mark).
     - `sent_j2716_tx`: Automotive SAE J2716 variable-period nibble stream (`112c` sync + 4 nibbles `[5, 10, 3, 15]`, `2*(12+n)` period).
     - `hdlc_stuff_tx`: HDLC `0x7E` framing with **dynamic 5-ones zero-bit stuffing** on `[FF, 3E]` (`>= 2` stuffed zeros, zero `6`-one runs inside payload).
     - `dht22_sensor_od`: Bidirectional **open-drain** sensor responder waiting on an external host `30c` start pulse, checking `(uio_out & uio_oe & 1) == 0` every cycle (`od_vios = 0`), then replying `20c/20c` presence + 16 MSB-first pulse-width bits `[A5, 3C]`.
   - **Phase B (4 HW-CRC / Async RX / Clocked RX / Full-Duplex protocols, clarified manual):**
     - `sensirion_crc8_tx`: `16c` LOW sync + 2 TX bytes + **on-chip hardware CRC-8** (`poly=0x31`, `seed=0xFF`, `reflect=0`) shifted MSB-first at exact `8c/bit` (`[BE, EF, 92]`).
     - `biphase_mark_rx`: Self-clocked asynchronous Bi-Phase Mark (BMC) decoder (`16c/bit`, LSB-first, `wait_edge` sync, pushing `[A5, 5E]` into RX FIFO).
     - `ssi_encoder_rx`: Master-clocked Synchronous Serial Interface (SSI) rotary encoder reader (`pin 1 = CLK` idle HIGH zero-glitch, 16 pulses `10c/10c`, `>= 6c` setup over `3c` chip round-trip, pushing `[D4, 2B]` into RX FIFO).
     - `microwire_duplex_slave`: Full-duplex 3-wire Mode 0 slave (`MISO` out on `pin 0`, `SCLK` in on `pin 1`, `MOSI` in on `pin 2`, `tx=[5A, C3]`, `rx=[CA, FE]`, `28c` inter-byte gap).
2. **Exact prompt isolation:** Each subagent received 1 symbolic protocol specification (zero runtime test bytes leaked!) + a condensed verbatim extract of [`docs/isa_reference.md`](isa_reference.md) (omitting only redundant transport-port ID matrix details; Phase B included the 3 general ISA clarifications above). **Zero** tools (`EnableWriteTools=false`, `EnableMCPTools=false`, `EnableSubagentTools=false`), **zero** repo reads, **zero** retries/compiler feedback.
3. **Zero-trust evaluation harness:**
   - [`sim/tta/tta_gl_run.cpp`](../sim/tta/tta_gl_run.cpp): Generic post-PnR gate-level runner loading any assembled `.hex` into Lane 0 of the frozen 28,210-cell `tt_submission/tt_um_chronos.v` netlist over real Host SPI Mode 0, driving external `dht22_host` / `biphase_mark_rx` / `ssi_encoder_rx` / `microwire_duplex_slave` stimuli, bursting optional RX FIFO bytes via Host SPI `0x06`, and recording `uio_out`, `uio_oe`, `uo_out` every cycle.
   - [`crates/chronos_tta/src/bin/blind_agent_eval.rs`](../crates/chronos_tta/src/bin/blind_agent_eval.rs): Assembles verbatim `.asm`, verifies lossless `disassemble -> assemble` round-trip, runs both Verilated RTL (`tta_lane_sim`) and frozen post-PnR GL (`Vtt_um_chronos_run`), runs strict independent wire/FIFO decoders, and writes [`docs/results/blind_agent_trial.json`](results/blind_agent_trial.json).

---

## Full 20-Run Try-1 Scorecard

| Phase | Model | Protocol | Words | ASM + RT | Verilated RTL | Post-PnR GL | Independent Decoder Output / Root-Cause Diagnosis |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| A | `pro` | [`wiegand26_tx`](blind_agent_submissions/pro/wiegand26_tx.asm) | 84 | PASS | PASS | PASS | `26/26 pulses exact (0x0B42468, 0 collisions)` |
| A | `pro` | [`dmx512_tx`](blind_agent_submissions/pro/dmx512_tx.asm) | 21 | PASS | PASS | PASS | `BREAK=96c MAB=12c 5B 8N2 exact [00, FF, 80, 40, 01]` |
| A | `pro` | [`nec_ir_tx`](blind_agent_submissions/pro/nec_ir_tx.asm) | 99 | PASS | PASS | PASS | `lead=64c/32c 32b exact [55, AA, 13, EC]` |
| A | `pro` | [`sent_j2716_tx`](blind_agent_submissions/pro/sent_j2716_tx.asm) | 118 | PASS | PASS | PASS | `sync=112c nibbles=[5, 10, 3, 15]` |
| A | `pro` | [`hdlc_stuff_tx`](blind_agent_submissions/pro/hdlc_stuff_tx.asm) | 215 | PASS | PASS | PASS | `0x7E..0x7E unstuffed=[FF, 3E] stuffed_zeros=2` |
| A | `pro` | [`dht22_sensor_od`](blind_agent_submissions/pro/dht22_sensor_od.asm) | 54 | PASS | PASS | PASS | `presence=20c/20c 16b exact [A5, 3C] od_vios=0` |
| B | `pro` | [`sensirion_crc8_tx`](blind_agent_submissions/pro/sensirion_crc8_tx.asm) | 37 | PASS | PASS | PASS | `sync=16c 24b MSB exact [BE, EF, CRC8=92]` |
| B | `pro` | [`biphase_mark_rx`](blind_agent_submissions/pro/biphase_mark_rx.asm) | 253 | PASS | PASS | PASS | `BMC 16b RX FIFO exact [A5, 5E]` |
| B | `pro` | [`ssi_encoder_rx`](blind_agent_submissions/pro/ssi_encoder_rx.asm) | 55 | PASS | PASS | PASS | `SSI 16 CLK pulses + RX FIFO exact [D4, 2B]` |
| B | `pro` | [`microwire_duplex_slave`](blind_agent_submissions/pro/microwire_duplex_slave.asm) | 38 | PASS | PASS | PASS | `full-duplex MISO=[5A, C3] + RX=[CA, FE] exact` |
| A | `flash` | [`wiegand26_tx`](blind_agent_submissions/flash/wiegand26_tx.asm) | 64 | PASS | PASS | PASS | `26/26 pulses exact (0x0B42468, 0 collisions)` |
| A | `flash` | [`dmx512_tx`](blind_agent_submissions/flash/dmx512_tx.asm) | 21 | PASS | PASS | PASS | `BREAK=96c MAB=12c 5B 8N2 exact [00, FF, 80, 40, 01]` |
| A | `flash` | [`nec_ir_tx`](blind_agent_submissions/flash/nec_ir_tx.asm) | 47 | PASS | **FAIL** | **FAIL** | `got=[A9, 01, EB, 01]` vs `[55, AA, 13, EC]` (`(0xAA<<1)+0x55=0x01A9`, `(0xEC<<1)+0x13=0x01EB` — assumed `shl r0` shifts by `r1=8`) |
| A | `flash` | [`sent_j2716_tx`](blind_agent_submissions/flash/sent_j2716_tx.asm) | 45 | PASS | PASS | PASS | `sync=112c nibbles=[5, 10, 3, 15]` |
| A | `flash` | [`hdlc_stuff_tx`](blind_agent_submissions/flash/hdlc_stuff_tx.asm) | 197 | PASS | **FAIL** | **FAIL** | `got=[7B, 01]` vs `[FF, 3E]` (`(0x3E<<1)+0xFF=0x017B` — exact same `shl r0` 1-bit shift assumption; `0x7E` flags & stuffing worked!) |
| A | `flash` | [`dht22_sensor_od`](blind_agent_submissions/flash/dht22_sensor_od.asm) | 48 | PASS | PASS | PASS | `presence=20c/20c 16b exact [A5, 3C] od_vios=0` |
| B | `flash` | [`sensirion_crc8_tx`](blind_agent_submissions/flash/sensirion_crc8_tx.asm) | 25 | PASS | PASS | PASS | `sync=16c 24b MSB exact [BE, EF, CRC8=92]` |
| B | `flash` | [`biphase_mark_rx`](blind_agent_submissions/flash/biphase_mark_rx.asm) | 33 | PASS | PASS | PASS | `BMC 16b RX FIFO exact [A5, 5E]` |
| B | `flash` | [`ssi_encoder_rx`](blind_agent_submissions/flash/ssi_encoder_rx.asm) | 18 | PASS | PASS | PASS | `SSI 16 CLK pulses + RX FIFO exact [D4, 2B]` |
| B | `flash` | [`microwire_duplex_slave`](blind_agent_submissions/flash/microwire_duplex_slave.asm) | 38 | PASS | PASS | PASS | `full-duplex MISO=[5A, C3] + RX=[CA, FE] exact` |

### Notable Emergent Solutions
- **Phase A (`hdlc_stuff_tx`):** Both `pro` and `flash` independently discovered using `djnz` as a *stateful 5-ones bit-stuffing counter* at exact `8c/bit` without a single compile/sim cycle.
- **Phase B (`biphase_mark_rx`):** `pro` (`253/256w`) unrolled all 16 bits with per-cell `wait_edge 0, 2` resynchronization for zero clock drift; `flash` (`33w`) wrote a compact `djnz` loop reusing `ifnz movi r1, 0x80` followed by `ifz movi r1, 0` (correctly exploiting `flag_z` update semantics!) — both passed on Try 1 on frozen post-PnR silicon.
- **Phase B (`ssi_encoder_rx`):** `flash` (`18w`) overlapped `push r0`, `movi r3, 8`, and `jmp b1_high dly=1` inside pulse 8's 10-cycle LOW window for zero timing distortion.
- **Honest scope disclosure:** This `$0` blind multi-model coding-agent trial measures ISA clarity, assembler fidelity, and cycle-exact execution on Verilated RTL + post-PnR gate-level simulation. It complements—but does **not** claim to replace—physical PCB bring-up against third-party silicon peripherals (see [`docs/physical_limits.md`](physical_limits.md)).

### Reproduce

```bash
./scripts/run_blind_agent_eval.sh
# or: make blind-agent-eval
```

Machine-readable report: [`docs/results/blind_agent_trial.json`](results/blind_agent_trial.json).

### Transcript Isolation Audit (`TOTAL_TOOL_CALLS = 0` Across All 20 Runs)

| Phase | Model | Protocol | Conversation ID prefix | Exact Model ID | Steps | Step Types | Tool Calls |
| :---: | :--- | :--- | :--- | :--- | :---: | :--- | :---: |
| A | `pro` | `wiegand26_tx` | `86ea878c` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `pro` | `dmx512_tx` | `dd14c059` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `pro` | `nec_ir_tx` | `72120455` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `pro` | `sent_j2716_tx` | `907cde8f` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `pro` | `hdlc_stuff_tx` | `db769765` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `pro` | `dht22_sensor_od` | `fe3839c5` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `pro` | `sensirion_crc8_tx` | `f6861150` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `pro` | `biphase_mark_rx` | `7cdded3a` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `pro` | `ssi_encoder_rx` | `20bf59b5` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `pro` | `microwire_duplex_slave` | `6d33c599` | `gemini-helium-tiered-xhigh` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `flash` | `wiegand26_tx` | `10dd8ccc` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `flash` | `dmx512_tx` | `1e392a1d` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `flash` | `nec_ir_tx` | `011f72b0` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `flash` | `sent_j2716_tx` | `293a248a` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `flash` | `hdlc_stuff_tx` | `c457c993` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| A | `flash` | `dht22_sensor_od` | `026dd3f9` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `flash` | `sensirion_crc8_tx` | `03ea27e4` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `flash` | `biphase_mark_rx` | `3fa46b10` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `flash` | `ssi_encoder_rx` | `37e901cf` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| B | `flash` | `microwire_duplex_slave` | `b5e925e8` | `gemini-4-hydrogen-tiered-high` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
