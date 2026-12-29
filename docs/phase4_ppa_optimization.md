# Phase 4 PPA Optimization, Safety & 96 Kbit Feasibility Report

**Target Process:** IHP 130 nm CMOS5L (`ihp-sg13cmos5l`, 5 metal layers)  
**Macro Slot:** Tiny Tapeout 8×4 tiles (`1,724.16 × 710.64 µm` = `1,225,257.13 µm²`)  
**Corner & Delay Model:** `sg13cmos5l_stdcell_slow_1p08V_125C.lib`, direct-SRAM worst-case path  
`crit_ns = SRAM clk→Q (5.44 ns @ 256×32 | 5.75 ns @ 512×32) + abc_delay + setup (0.35 ns) + wire (1.50 ns)`  
**Default Committed Macro:** `6 × RM_IHPSG13_1P_256x32_c2_bm_bist` (**48 Kbit**, `296,931 µm²` macros, `377,507 µm²` w/ 12 µm halo)

---

## 1. End-to-End Chip PPA Progression (`tt_um_chronos`)

| Milestone | Cells | FFs | Stdcell Area (`µm²`) | Non-Halo `eff_util` | Total Die | ABC Delay (`ps`) | Crit Path (`ns`) | Slow-Corner `Fmax` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Phase 2 baseline (`golden-rtl-v1`) | 44,837 | 3,949 | 541,108 | 63.8% | 68.4% | 6,809 | 14.10 | 70.9 MHz |
| Phase 3 (`phase3-compliance-v1`) | 44,912 | 3,957 | 542,202 | 64.0% | 68.5% | 6,098 | 13.39 | 74.7 MHz |
| Phase 4 Sprint 1+2 (shared WB/ALU/shifter + 16b OSR/ISR + trap disengage) | 37,727 | 3,857 | 478,783 | 56.5% | 63.3% | 6,610 | 13.90 | 71.9 MHz |
| **Phase 4 Final — `speed` mode** (`5.0 ns`, `dch+map+buffer`) | **37,357** (−16.7%) | **3,819** (−130) | **472,909** (−12.6%) | **55.8%** (−8.0 pts) | **62.8%** | **4,532** (−33.4%) | **11.82** | **84.6 MHz** (+19.3%) |
| **Phase 4 Final — `area` mode** (`5.0 ns`, `dc2+dretime+&nf`) | **30,491** (−32.0%) | **3,819** (−130) | **447,333** (−17.3%) | **52.8%** (−11.0 pts) | **60.7%** | **6,006** | **13.30** | **75.2 MHz** (+6.1%) |

- Both Phase 4 final syntheses report **`0` `Drivers conflicting` warnings** and **`0` lint warnings** under `verilator --lint-only -Wall`.
- Even in ultra-compact `area` mode (`30,491` cells, `52.8%` non-halo utilization), pessimistic slow-corner `Fmax` (`75.2 MHz`) exceeds the Tiny Tapeout mux/demo board clock ceiling (~66.7 MHz) by **+8.5 MHz**, while `speed` mode clears it by **+17.9 MHz** (`84.6 MHz`).
- Sequential area in the final netlist is `187,088 µm²` (`3,819 × sg13cmos5l_dfrbpq_1 @ 48.99 µm²`), i.e., **39.6%** of `speed` stdcell area and **41.8%** of `area` stdcell area.

---

## 2. Breakdown of Phase 4 Optimizations (100% Cycle-Exact Lockstep)

Every optimization preserves exact ISA compatibility and passed 1,024,000-cycle Verilator↔Rust lockstep fuzzing (`0` mismatches), 50k-cycle X-pessimism testing, all 16/16 compliance BFM suites, 8/8 SBY proofs (`aiger rIC3` + `smtbmc bitwuzla`), and 6/6 EQY RTL-to-SG13CMOS5L-Gate proofs:

1. **Single unified register writeback port (`chronos_lane.sv`):** Collapsed duplicate per-instruction writeback muxes into one `wb_en` / `wb_val` port.
2. **Single shared 17-bit add/sub (`chronos_lane.sv`):** Shared across `OP_ALU_R`, `OP_ALU_I`, `OP_BR_COND` (`djnz`), `OP_NOP_WAIT` (`edge_delta`), `OP_EVT_OP` (deadline arithmetic and `SUB_EVT_DL_CHK` borrow check), and `OP_NCO_OP` (`SUB_NCO_ADD_PHASE`).
3. **Decoupled FF→FF `nco_sum` incrementer (`chronos_lane.sv`):** Measured during Sprint 3 — sharing `nco_sum` onto `addsub_res` temporarily dropped `speed` Fmax from `80.4 MHz` to `76.3–78.8 MHz` because it coupled `SUB_WAIT_NCO` (`sram_dout → addsub_res[16] → blocking_stall → sram_men/ren`) onto the SRAM-to-FF critical path. Restoring the dedicated FF→FF `nco_sum` wire immediately lifted `speed` mode to **`84.6 MHz` (`4,532 ps`)**.
4. **Single shared 16-bit barrel shifter via zero-gate `bitrev16` (`chronos_lane.sv`):** Replaced separate left and right shifters with one right shifter bracketed by pure wire bit-reversal.
5. **16-bit `osr_q`/`isr_q`, `osr_cnt_q[4:0]`, and removed unused `crc_reflect_q` (`chronos_lane.sv` + `chronos_golden`):** Cut 192+ unobservable FFs chip-wide (upper 16 bits of OSR/ISR were never observable) and removed dead state.
6. **Async active-low `RESET_B` across all 5 sequential modules:** `sg13cmos5l` has no smaller non-reset DFF; every FF maps to `sg13cmos5l_dfrbpq_1` (`48.99 µm²`) with a built-in `.RESET_B` pin. Moving from synchronous reset to `always @(posedge clk or negedge rst_n)` frees all external reset mux logic: **`3,051 / 3,051` resettable FFs** connect directly to `.RESET_B(rst_n)`, and only the **`768` FIFO array FFs** (`6 × 2 × 8 × 8`) stay unreset (`.RESET_B(1'h1)`) with `empty`-gated `dout` (`chronos_fifo.sv`). Soft `lane_rst` resets only control/output registers, avoiding reset muxes on datapath registers.
7. **`djnz` off the SRAM critical path (`chronos_lane.sv`):** Replaced `(djnz_val != 16'd0)` with the mathematically identical `(rd_val != 16'd1)`, eliminating the 17-bit ripple-carry adder from `sram_dout → next_pc_c → sram_addr`.
8. **Hardware loop & pin-write simplification (`chronos_lane.sv`):** Replaced two 16-bit comparators per lane with `at_loop_end && lcnt_gt1` (`|loop_cnt_q[15:1]`), shared `pc_p1` and `osr_sh1`, and factored one shared 1-bit open-drain pin write (`wr_1bit_en`).
9. **Thermometric `chronos_crc32` mask:** Replaced variable barrel shift + subtract (`(32'd1 << (width_m1 + 1)) - 1`) with a 32-bit thermometric compare (`b[4:0] <= width_m1`).
10. **Balanced `casez` 6:1 priority mux (`chronos_xbar.sv`):** Replaced the 6-deep linear loop chain with a balanced priority selector and split loop indices (`0` conflicting-driver warnings).
11. **Host SPI buffer shrink (`chronos_host_spi.sv`):** Narrowed `wbuf_q` to `[23:0]` and `rbuf_q` to `rbuf_hi_q[23:0]` (LSB goes directly to `tx_next_q`).
12. **Dual-mode ABC synthesis (`scripts/ppa_chip.sh`):**
    - `speed`: `+strash;scorr;ifraig;strash;dch,-f;map,-D,5000;buffer;topo;upsize;dnsize;stime,-p`
    - `area`: `+strash;ifraig;scorr;dc2;dretime;strash;&get,-n;&dch,-f;&nf,-D,5000;&put;buffer,-N,16;topo;upsize;dnsize;stime,-p`

---

## 3. 48 Kbit (`6×256×32`) vs 96 Kbit (`6×512×32`) Feasibility Study

Using the final measured Phase 4 stdcell areas (`472,909 µm²` `speed`, `447,333 µm²` `area`) on the fixed `1,225,257.13 µm²` 8×4 die:

| SRAM Macro Config | Macro Area (`µm²`) | Halo Area (`µm²`) | Central Highway | `clk→Q` | Synth Mode | `eff_util` (non-halo) | Total Die | `est_slow_fmax` |
|---|---:|---:|---:|---:|---|---:|---:|---:|
| **`6 × 256×32` (48 Kbit) — DEFAULT** | 296,931 | 377,507 | **465.52 µm** | 5.44 ns | `speed` | **55.8%** | **62.8%** | **84.6 MHz** |
| **`6 × 256×32` (48 Kbit) — DEFAULT** | 296,931 | 377,507 | **465.52 µm** | 5.44 ns | `area` | **52.8%** | **60.7%** | **75.2 MHz** |
| `6 × 512×32` (96 Kbit) — stretch | 441,514 | 530,520 | 349.84 µm | 5.75 ns | `speed` | 68.1% | 74.6% | 82.4 MHz |
| `6 × 512×32` (96 Kbit) — stretch | 441,514 | 530,520 | 349.84 µm | 5.75 ns | `area` | 64.4% | 72.5% | 73.5 MHz |

**Decision:** Keep **`6 × 256×32` (48 Kbit)** as the committed RTL default:
- Every single one of the **23 assembled firmwares** fits inside 256 words (largest: `eth_10base_t_tx` at **158 / 256 = 61.7%**, `can_node` at **149 / 256 = 58.2%**, `usb_ls_rx` at **88 / 256 = 34.4%**, `ps2_host` at **30 / 256**, `jtag_master` at **35 / 256**), leaving ≥ 98 words of spare headroom per lane.
- `465.52 µm` central routing highway and `52.8–55.8%` non-halo utilization provide generous 5-metal (`sg13cmos5l`) congestion margin for Phase 5 LibreLane place-and-route, while delivering `+2.2 MHz` higher slow-corner `Fmax`.
- Thanks to Phase 4's −17.3% stdcell cut, **96 Kbit (`6×512×32`) is now physically feasible** (`64.4%` non-halo util in `area` mode) as a future stretch option if multi-protocol resident images are ever desired.

---

## 4. Safety & Equivalence Hardening Added in Phase 4

- **Fail-safe hardware trap pin disengage:** On any `SUB_TRAP` instruction or while `trapped == 1`, `chronos_lane.sv` forces `pin_out = 8'd0` and `pin_oe = 8'd0` (guaranteed hi-Z on all 8 pins so a faulted lane can never contend on a shared bus). Verified across:
  - Rust golden simulator (`crates/chronos_golden/src/lib.rs`)
  - Lean 4.38 machine-checked theorems (`trap_disengages_pins`, `trap_disengage_openDrainSafe`) with 0 forbidden axioms, re-checked by `pluplu-clang` and `aitp`
  - Unbounded `aiger rIC3` SBY proof (`formal/sby/chronos_lane.sby`)
  - Compliance BFM Suite `[15]` (`ps2_host` bad-parity trap `0xB1` hi-Z check)
- **6/6 EQY RTL-to-SG13CMOS5L-Gate equivalence (`scripts/eqy_chronos.sh`):**
  - `chronos_crc32`, `chronos_line_unit` (`sat` depth 12)
  - `chronos_pin_matrix`, `chronos_fifo`, `chronos_xbar` (`[collect *] group *` + `smtbmc bitwuzla` depth 8)
  - `chronos_host_spi` — Yosys `synth` recodes 3-bit `state_q` into a 6-bit one-hot FSM, so `eqy_chronos.sh` hides `state_q` and proves full input/output equivalence via **unbounded `aiger rIC3`** (`async2sync`, `PASS`).
- **Expanded protocol suite:** Added `firmware/ps2_host.asm` (open-drain PS/2 Host RX with 1-bit GF(2) odd parity & `ps2_inhibit_exact` 60c cert) and `firmware/jtag_master.asm` (IEEE 1149.1 JTAG TAP Master @ 7.5 MHz TCK, full FSM → 32-bit `IDCODE = 0x1BA0_0477` → RTI & `jtag_bit_exact` 8c cert), bringing the portfolio to **23 firmwares / 16 BFM compliance suites**.
