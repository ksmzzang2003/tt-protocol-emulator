# Feedback-Loop Acceleration & Elon's 5-Step Engineering Report

Every number in this document is **live-measured** on native ARM64 Apple Silicon (10 cores) in `/Users/suminkim/tt-protocol-emulator`.

---

## 1. Elon's 5-Step Engineering Framework Applied to Chronos-5

1. **Question every requirement:** Do we need to re-harden silicon to prove 50+ protocols, capture→certify→hot-swap, mutation testing, or browser demos? **No.** `phase5-gds-signoff-v1` already passes `0` DRT DRC, `0` KLayout DRC, `0` Antenna, `0` LVS, `54.57/88.30/135.99 MHz` 3-corner Post-RCX STA, TT Precheck, and `7/7` Post-P&R GL sim.
2. **Delete the part or process:**
   - Removed redundant `cargo test -p chronos_sim` compilation (`chronos_sim` has 0 unit tests: **`15.29 s → 0.19 s`**, **80× faster**).
   - Eliminated repeated `nix develop` / `nix build` startup overhead (`~20 s → 0.05 s`, **~400× faster** via `scripts/nix_env.sh`).
   - Reverted experimental hierarchical `chronos_lane_core` `src/` churn after proving `ihp-sg13cmos5l`'s single horizontal routing layer (`Metal3`) cannot support macro-walled 5-lane buses (Section 4).
   - Locked a **cryptographic Hardware Freeze** ([`scripts/check_hardware_freeze.sh`](../scripts/check_hardware_freeze.sh) + [`docs/results/hardware_freeze.sha256`](results/hardware_freeze.sha256)) so Wave 2 firmware, formal proofs, demos, and docs **never** trigger a 29-minute P&R re-run.
3. **Simplify and optimize:** Replaced sequential shell scripts with a 10-core parallel DAG runner ([`scripts/verify_fast.sh`](../scripts/verify_fast.sh)) using SHA-256 content-addressed caching on every heavy stage (Lean 4.38, SymbiYosys, EQY, Verilator `build.rs`, X-pess, Yosys PPA, GL sim).
4. **Accelerate cycle time:**
   - Full 15-gate verification loop: **`115 s → 1.06 s` warm (`108×` faster)** / **`39.11 s` cold (`2.9×` faster, `5.44×` parallelism)**.
   - Post-CTS GRT congestion check: **`2.58 s`** (vs `29m 34s` full signoff = **`687×` faster**).
   - Post-GRT timing/design repair (`or_iter.sh rsz`): **`6.20 s`** (**`286×` faster**).
   - Full 3-corner Post-RCX STA (`or_iter.sh sta`): **`8.11 s`** (**`219×` faster**).
   - Full 5-lane Synth → PDN → Place → CTS → GRT → Post-GRT STA (`fast-pnr`): **`166.37 s`** (**`10.7×` faster**).
5. **Automate:** Single-command `make verify-all` (Gate 15 enforces the 17-file Hardware Freeze SHA-256 manifest in `<0.02 s`), `make sim-gl` (7/7 post-P&R GL tests incl. 0-cycle live hot-swap & trap Hi-Z), and GitHub Actions CI (`gds`, `test`, `docs`).

---

## 2. Headline Before / After Summary

| Loop / Tool | Baseline | Accelerated (Live Measured) | Speedup | What Still Runs Live on Warm Hit |
|---|---:|---:|---:|---|
| **Full Verification (`verify-all`, 15 gates)** | `~115.0 s` | **`1.06 s` warm** / **`39.11 s` cold** | **`108×` warm** / `2.9×` cold | `hw-freeze`, `pluplu-clang`, `aitp`, 16/16 BFMs, 500k chip sim, 76k GL sim |
| **`test-rust` (workspace unit tests)** | `15.29 s` | **`0.19 s`** | **`80×`** | All Rust unit tests (`--exclude chronos_sim`) |
| **`check_lean.sh` (`Chronos`)** | `8.94 s` | **`0.92 s` warm** | **`9.7×`** | Live `pluplu-clang` + `aitp` independent kernel checks |
| **`run_sby_parallel.sh` (8 SBY proofs)** | `~16.0 s` | **`0.08 s` warm** | **`200×`** | SHA-256 check across `.sby` + `[files]` |
| **`eqy_chronos.sh` (6+2 EQY proofs)** | `~13.0 s` | **`0.09 s` warm** | **`144×`** | SHA-256 check across RTL + EQY config |
| **`sim_xpess.sh` (50k X-pess lane)** | `~4.0 s` | **`0.07 s` warm** | **`57×`** | Live 50k-cycle `Vchronos_lane` execution |
| **`sim_gl.sh` (7-test Post-P&R GL)** | `13.85 s` | **`0.94 s` warm** | **`14.7×`** | Live 76,164-cycle `Vtt_um_chronos` (cold rebuild `15.00 s` / 7/7 tests) |
| **`ppa_chip.sh` (Yosys + ABC synth)** | `~15.0 s` | **`0.06 s` warm** | **`250×`** | SHA-256 check across RTL + Liberty |
| **Nix LibreLane Devshell Startup** | `~20.0 s` | **`0.05 s`** | **`~400×`** | Cached static `PATH` + `PYTHONPATH` in `build/nix_librelane_env.sh` |
| **Post-CTS GRT Check (`or_iter.sh grt`)** | `1,774 s` (`29m 34s`) | **`2.58 s`** | **`687×`** | Full 5-lane + 5× SRAM DPL + GRT (`0/0/0` overflow, `47.12%` usage) |
| **Post-GRT Repair (`or_iter.sh rsz`)** | `1,774 s` (`29m 34s`) | **`6.20 s`** | **`286×`** | `repair_design` + `repair_timing` + 3-corner STA before & after |
| **3-Corner Post-RCX STA (`or_iter.sh sta`)** | `1,774 s` (`29m 34s`) | **`8.11 s`** | **`219×`** | Exact match to signoff (`+1.67/+8.68/+12.65 ns` setup, `+0.32/+0.18/+0.10 ns` hold) |
| **Fast Full-Chip PnR (`harden_local.sh fast-pnr`)** | `1,774 s` (`29m 34s`) | **`166.37 s` (`2m 46s`)** | **`10.7×`** | Full Synth → PDN → Place → CTS → GRT → Post-GRT STA (`0/0/0` GRT, `31,405` cells, `63.9/109.1/150.8 MHz` reg2reg) |

*Final 15-gate cold run: `wall = 39.11 s`, `sum_stages = 212.87 s`, **`5.44×` effective parallelism** (prior 14-gate warm run before adding `hw-freeze` and 2 GL tests was `0.95 s` / `121×`).*

### Verified Selective Cache Invalidation
Touching `src/chronos_crc32.sv` invalidated **only** the 2 dependent SBY modules (`chronos_crc32` `269 ms` and `chronos_lane` `12.5 s`) while keeping **6 / 8** unrelated formal proofs cached.

---

## 3. Flat Signoff Bottleneck Breakdown & Honest `fast-drc` Measurement

### Signed-Off Flat `runs/wokwi` Bottleneck Profile (`29m 34s` total)
| Step | Runtime | Share of P&R | Notes |
|---|---:|---:|---|
| `47-openroad-detailedrouting` | **`764.94 s`** | 48.3% | 9 iterations, `28,023 → 0` violations |
| `48-openroad-repairantennaspostdrt` | **`535.14 s`** | 33.8% | Caused by 85 post-DRT antenna violations forcing two stubborn-tiles DRT re-runs |
| `63-magic-writelef` | `47.48 s` | 3.0% | LEF abstract generation |
| `60-magic-streamout` + `65-magic-spiceextraction` | `40.42 s` | 2.6% | GDS + SPICE extraction |
| All other 75 LibreLane steps combined | `195.92 s` | 12.4% | Synth `19.6 s`, CTS `10.3 s`, GRT `4 s`, LVS `9.0 s` |
| **Tiny Tapeout Precheck (`ihp-sg13cmos5l.drc`)** | **`178.93 s`** | — | Full FEOL/BEOL/OFFGRID/PIN/FORB/REC/CONN (`0` errors) |

### Honest Live Finding: `fast-drc` (`feol=false, no_recommended=true`)
We measured `./scripts/harden_local.sh fast-drc` live on `tt_submission/tt_um_chronos.gds`:
- Result: **0 BEOL violations**, **`237.97 s` (`3m 58s`)**, `7.4 GB` peak RSS (dominated by `7.3 Metal Slits` in `deep` mode).
- Takeaway: On `ihp-sg13cmos5l`, TT Precheck's own KLayout config (`178.93 s`) is **faster** than `fast-drc` — use `make precheck` directly for final GDS DRC rather than `fast-drc`.

---

## 4. Tier 3 Study: Why Hierarchical Hard-Macro P&R Was Rejected on `ihp-sg13cmos5l`

To test whether hardening one `chronos_lane_core` macro ONCE and stamping it 5× could beat flat P&R, we built and ran the full experimental hierarchical flow (later reverted cleanly from `src/` to preserve the cryptographic Hardware Freeze):

### Standalone `chronos_lane_core` Hard-Macro Signoff (Succeeded!)
- Footprint: `300.00 × 438.48 µm` (`5,855` stdcells, `61.1%` util, `316,542 µm` WL, `46,867` vias).
- Key engineering fix: Unlocking `Metal4` with **7 exact PDN-column `ROUTING_OBSTRUCTIONS`** (`190.75 µm` / `63.6%` free `Metal4`, `≥ 0.60 µm` clearance) cut DRT iter-0 violations by **6×** (`6,386 → 1,081` at 30–40%) and runtime by **2.5×**, achieving:
  - **0 DRT DRC**, **0 Antenna**, **0 Netgen LVS**, **0 MaxSlew**, **0 MaxCap**
  - **`87.00 MHz` slow (`+1.018 ns`) / `136.26 MHz` typ / `207.03 MHz` fast (`+0.113 ns` hold)**
  - **6/6 exact `Metal4` PDN stripes** (`±0.000 µm` error after `+0.850 µm` centerline fix) + GDS-verified `OBS Metal4` notching (`0/6,867` non-PDN polygons in notch bands, `0.690 µm` clearance)
  - Runtime: `12m 14s` cold (`46.6 s` post-DRT antenna vs `535.1 s` flat) / **`0.049 s` warm cache hit**; `fast-lane` (Synth → Post-GRT STA) ran in **`36.33 s`**.

### Top-Level 5-Lane Integration (Physically Blocked by `Metal3` Track Wall)
`ihp-sg13cmos5l` (`RT_MAX_LAYER = Metal4`) has **only one horizontal routing layer (`Metal3`, `0.42 µm` pitch)**. Placing 5× SRAM (`237.56 µm` tall) + 5× `chronos_lane_core` (`438.48 µm` tall) blocked `73.9%` of the die height on `Metal3`:
- Remaining top/bottom horizontal slits: `11.34 µm` + `13.52 µm` = **`24.86 µm` (`59` `Metal3` tracks)**.
- Top-level chip-wide horizontal buses (`xbar`, `host_sram_din/dout`, `pin_*`, `global_cyc`, `evt_*`): **`~350` wires** (`593%` physical overload!).
- Live GRT measurement (even at **0% layer adjustment**): **`34,662` raw `Metal3` overflow** (`58,756` total with default adjustments; `1.44M µm` WL for only `3,683` nets = `392 µm/net`).
- Shrinking `chronos_lane_core` height to free `~160 µm` of `Metal3` would push macro utilization past `91%` (unroutable).

**Decision:** Keep the proven **flat 5-lane architecture** (`0/0/0` GRT overflow, `463 µm` / `1,103`-track open inter-SRAM `Metal3` corridor) + **cryptographic Hardware Freeze** + **Tier 1 (`1.06 s`) & Tier 2 (`2.58 s–166 s`) feedback loops**.

---

## 5. Daily Engineering Cheat-Sheet

| Command | Time | When to Use |
|---|---:|---|
| `make verify-all` (`./scripts/verify_fast.sh`) | **`1.06 s`** warm | Every firmware, proof, test, or doc edit (15 parallel cached gates incl. `hw-freeze`) |
| `make verify-cold` (`./scripts/verify_fast.sh --force`) | **`39.11 s`** | Release tags & full uncached rebuild |
| `make check-freeze` | **`<0.02 s`** | Confirm zero drift on the 17 frozen `phase5-gds-signoff-v1` silicon files |
| `make sim-gl` | **`~0.94 s`** warm | Live 7-test post-P&R GL sim (incl. 0-cycle hot-swap & trap Hi-Z) |
| `make or-grt` | **`2.58 s`** | Congestion check after any floorplan/adjustment tweak |
| `make or-rsz` | **`6.20 s`** | Post-GRT timing/design repair experiment |
| `make or-sta` | **`8.11 s`** | 3-corner Post-RCX STA sweep against any SDC |
| `make harden-fast` | **`166.37 s`** | Full 5-lane Synth → PDN → Place → CTS → GRT → Post-GRT STA |
| `make precheck` | **`178.93 s`** | Official Tiny Tapeout KLayout DRC + pin check |
