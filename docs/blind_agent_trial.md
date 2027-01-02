# Blind Coding-Agent Flexibility Trial (`$0`, Zero-Tool, Try-1)

**Thesis tested:** A protocol emulator's third-party flexibility depends on whether **`docs/isa_reference.md`** is precise and unambiguous enough that *any* isolated coding agent—with zero repository access, zero example firmwares, zero simulator feedback, and zero tools—can write cycle-exact firmware for never-before-seen wire protocols that runs on **both Verilated RTL and the frozen 28,210-cell post-PnR gate-level netlist (`tt_submission/tt_um_chronos.v`)** on the **very first try**.

## Headline Result

| Model Tier | Exact Model ID (from transcript) | Try-1 Assembled & Round-Tripped | Verilated RTL Pass | Frozen Post-PnR GL Pass (`tt_um_chronos.v`) | RTL ↔ GL Parity |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **`pro`** | `gemini-helium-tiered-xhigh` | **6 / 6 (100.0%)** | **6 / 6 (100.0%)** | **6 / 6 (100.0%)** | **6 / 6** |
| **`flash`** | `gemini-4-hydrogen-tiered-high` | **6 / 6 (100.0%)** | **4 / 6 (66.7%)** | **4 / 6 (66.7%)** | **6 / 6** |
| **Combined** | **2 model tiers × 6 unseen protocols** | **12 / 12 (100.0%)** | **10 / 12 (83.3%)** | **10 / 12 (83.3%)** | **12 / 12** |

- **Hardware freeze:** `0` changes to `src/`, `info.yaml`, `tt_submission/`, or `.github/` (all 17/17 freeze SHA-256 hashes unchanged).
- **Zero manual edits:** Every submission under [`docs/blind_agent_submissions/`](blind_agent_submissions/) is the verbatim, unedited Try-1 ```` ```asm ... ``` ```` block returned by the subagent.
- **Zero tool calls (`0` across all 12 transcripts):** Verified mechanically by auditing all 12 JSONL transcripts — every single subagent executed exactly `2` steps (`SYSTEM_MESSAGE`, `PLANNER_RESPONSE`) with `tool_calls=0`.
- **Single shared failure mode:** Both `flash` misses (`nec_ir_tx` and `hdlc_stuff_tx`) had **exact framing, timing, and bit-stuffing** on Try 1, failing *only* because `flash` assumed `movi r1, 8; shl r0` shifts by `r1` instead of by `1` bit.

---

## Experimental Design & Isolation Audit

1. **6 never-before-seen protocols** (verified absent from `firmware_tta/` and `docs/isa_reference.md` via grep):
   - `wiegand26_tx`: Dual-line `D0`/`D1` active-low 26-bit MSB-first access-control signaling (`0x0B42468`, zero collisions).
   - `dmx512_tx`: RS-485 lighting frame (`BREAK >= 88c`, `MAB >= 8c`, 5 bytes `8N2` at `10c/bit`, `[00, FF, 80, 40, 01]`).
   - `nec_ir_tx`: Pulse-distance IR frame (`64c` lead mark, `32c` lead space, 32 LSB-first bits `[55, AA, 13, EC]`, stop mark).
   - `sent_j2716_tx`: Automotive SAE J2716 variable-period nibble stream (`112c` sync + 4 nibbles `[5, 10, 3, 15]`, `2*(12+n)` period).
   - `hdlc_stuff_tx`: HDLC `0x7E` framing with **dynamic 5-ones zero-bit stuffing** on `[FF, 3E]` (`>= 2` stuffed zeros, zero `6`-one runs inside payload).
   - `dht22_sensor_od`: Bidirectional **open-drain** sensor responder waiting on an external host `30c` start pulse, checking `(uio_out & uio_oe & 1) == 0` every cycle (`od_vios = 0`), then replying `20c/20c` presence + 16 MSB-first pulse-width bits `[A5, 3C]`.
2. **Exact prompt given to each isolated subagent:**
   - 1 protocol specification block above (with symbolic/generic contract, test payload injected later via Host SPI TX FIFO at runtime — no hardcoded test bytes leaked into firmware!).
   - A condensed verbatim extract of [`docs/isa_reference.md`](isa_reference.md) (Sections 1–6: registers, `flag_z`, pin map, 32-bit word layout, `PIPE_IR=1` timing rules, `od_cfg`, complete assembler mnemonic list, `STAT`, Idioms A & B, and the 11-item Pitfall Checklist; omitted only the redundant transport-port ID matrix and CRC register sub-details, since none of these 6 protocols use hardware CRC).
   - **Zero** tools (`EnableWriteTools=false`, `EnableMCPTools=false`, `EnableSubagentTools=false`), **zero** repository file reads, **zero** example firmwares from `firmware_tta/`, **zero** retries/compiler feedback.
3. **Zero-trust evaluation harness:**
   - [`sim/tta/tta_gl_run.cpp`](../sim/tta/tta_gl_run.cpp): Generic post-PnR gate-level runner loading any assembled `.hex` into Lane 0 of the frozen 28,210-cell `tt_submission/tt_um_chronos.v` netlist over real Host SPI Mode 0, applying external open-drain host stimulus for `dht22_sensor_od`, and recording `uio_out`, `uio_oe`, `uo_out` every cycle.
   - [`crates/chronos_tta/src/bin/blind_agent_eval.rs`](../crates/chronos_tta/src/bin/blind_agent_eval.rs): Assembles verbatim `.asm`, checks lossless `disassemble -> assemble` round-trip, simulates both Verilated RTL (`tta_lane_sim`) and frozen post-PnR GL (`Vtt_um_chronos_run`), runs strict independent wire decoders, and emits [`docs/results/blind_agent_trial.json`](results/blind_agent_trial.json).

---

## Full 12-Run Try-1 Scorecard

| Model | Protocol | Words | ASM + RT | Verilated RTL | Post-PnR GL | Independent Decoder Output / Root-Cause Diagnosis |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| `pro` | [`wiegand26_tx`](blind_agent_submissions/pro/wiegand26_tx.asm) | 84 | PASS | PASS | PASS | `26/26 pulses exact (0x0B42468, 0 collisions)` |
| `pro` | [`dmx512_tx`](blind_agent_submissions/pro/dmx512_tx.asm) | 21 | PASS | PASS | PASS | `BREAK=96c MAB=12c 5B 8N2 exact [00, FF, 80, 40, 01]` |
| `pro` | [`nec_ir_tx`](blind_agent_submissions/pro/nec_ir_tx.asm) | 99 | PASS | PASS | PASS | `lead=64c/32c 32b exact [55, AA, 13, EC]` |
| `pro` | [`sent_j2716_tx`](blind_agent_submissions/pro/sent_j2716_tx.asm) | 118 | PASS | PASS | PASS | `sync=112c nibbles=[5, 10, 3, 15]` |
| `pro` | [`hdlc_stuff_tx`](blind_agent_submissions/pro/hdlc_stuff_tx.asm) | 215 | PASS | PASS | PASS | `0x7E..0x7E unstuffed=[FF, 3E] stuffed_zeros=2` |
| `pro` | [`dht22_sensor_od`](blind_agent_submissions/pro/dht22_sensor_od.asm) | 54 | PASS | PASS | PASS | `presence=20c/20c 16b exact [A5, 3C] od_vios=0` |
| `flash` | [`wiegand26_tx`](blind_agent_submissions/flash/wiegand26_tx.asm) | 64 | PASS | PASS | PASS | `26/26 pulses exact (0x0B42468, 0 collisions)` |
| `flash` | [`dmx512_tx`](blind_agent_submissions/flash/dmx512_tx.asm) | 21 | PASS | PASS | PASS | `BREAK=96c MAB=12c 5B 8N2 exact [00, FF, 80, 40, 01]` |
| `flash` | [`nec_ir_tx`](blind_agent_submissions/flash/nec_ir_tx.asm) | 47 | PASS | **FAIL** | **FAIL** | `got=[A9, 01, EB, 01]` vs `[55, AA, 13, EC]` (`(0xAA<<1)+0x55=0x01A9`, `(0xEC<<1)+0x13=0x01EB` — assumed `shl r0` shifts by `r1=8`) |
| `flash` | [`sent_j2716_tx`](blind_agent_submissions/flash/sent_j2716_tx.asm) | 45 | PASS | PASS | PASS | `sync=112c nibbles=[5, 10, 3, 15]` |
| `flash` | [`hdlc_stuff_tx`](blind_agent_submissions/flash/hdlc_stuff_tx.asm) | 197 | PASS | **FAIL** | **FAIL** | `got=[7B, 01]` vs `[FF, 3E]` (`(0x3E<<1)+0xFF=0x017B` — exact same `shl r0` 1-bit shift assumption; `0x7E` flags & stuffing worked!) |
| `flash` | [`dht22_sensor_od`](blind_agent_submissions/flash/dht22_sensor_od.asm) | 48 | PASS | PASS | PASS | `presence=20c/20c 16b exact [A5, 3C] od_vios=0` |

### Key Takeaways (and One Actionable ISA-Manual Lesson)

- **Notable architectural proof:** Both `pro` and `flash` independently discovered using `djnz` as a *stateful 5-ones bit-stuffing counter* for `hdlc_stuff_tx`, keeping every branch cycle-exact at `8c/bit` without a single compile/sim cycle! `pro`'s `hdlc_stuff_tx` (`215/256w`) passed both RTL and frozen 28,210-cell post-PnR silicon on Try 1.
- **Exact diagnostic on `docs/isa_reference.md`:** Although [`docs/isa_reference.md`](isa_reference.md) states `shl <r0..r3>: dst <= (r0 << 1) mod 65536`, adding an explicit pitfall line (*"`shl`/`shr` always shift by exactly 1 bit, never by `r1`"*) directly eliminates the single misconception behind both `flash` misses. We intentionally leave `docs/isa_reference.md` unchanged alongside this snapshot so the committed manual matches the text tested; any future manual revision should be benchmarked on a fresh held-out protocol set.
- **Honest scope disclosure:** This `$0` blind multi-model coding-agent trial measures ISA clarity, assembler fidelity, and cycle-exact execution on Verilated RTL + post-PnR gate-level simulation. It complements—but does **not** claim to replace—physical PCB bring-up against third-party silicon peripherals (see [`docs/physical_limits.md`](physical_limits.md)).

### Reproduce

```bash
./scripts/run_blind_agent_eval.sh
# or: make blind-agent-eval
```

Machine-readable report: [`docs/results/blind_agent_trial.json`](results/blind_agent_trial.json).

### Transcript Isolation Audit (`TOTAL_TOOL_CALLS = 0`)

| Model | Protocol | Conversation ID prefix | Steps | Step Types | Tool Calls |
| :--- | :--- | :--- | :---: | :--- | :---: |
| `pro` | `wiegand26_tx` | `86ea878c` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `pro` | `dmx512_tx` | `dd14c059` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `pro` | `nec_ir_tx` | `72120455` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `pro` | `sent_j2716_tx` | `907cde8f` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `pro` | `hdlc_stuff_tx` | `db769765` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `pro` | `dht22_sensor_od` | `fe3839c5` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `flash` | `wiegand26_tx` | `10dd8ccc` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `flash` | `dmx512_tx` | `1e392a1d` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `flash` | `nec_ir_tx` | `011f72b0` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `flash` | `sent_j2716_tx` | `293a248a` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `flash` | `hdlc_stuff_tx` | `c457c993` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
| `flash` | `dht22_sensor_od` | `026dd3f9` | 2 | `SYSTEM_MESSAGE, PLANNER_RESPONSE` | `0` |
