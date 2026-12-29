# Chronos-6 vs. Public Competitor Benchmark

Head-to-head comparison against publicly documented entries for the **Tiny Tapeout × Jane Street Protocol Emulator ASIC Competition** (`ihp-sg13cmos5l`, 8×4 tiles, 24 digital I/Os, March 2027 shuttle), evaluated across the four official judging axes.

> [!NOTE]
> Competitor attributes below reflect publicly available repositories/write-ups gathered during Phase 4 research. Chronos-6 figures are exact measurements from the verified Phase 4 build (`phase4-ppa-opt-v1`). Competitor PPA/gate-level numbers that are not publicly reported are marked `—` rather than estimated.

---

## 1. Architecture & Judging-Criteria Matrix

| Entry | HDL / Flow | Architecture & SRAM | Target / Est. Clock | Timing & Safety Model | Publicly Documented Protocol Scope | Verification Rigor |
|---|---|---|---|---|---|---|
| **Chronos-6** *(this repo)* | SystemVerilog + Rust SSOT (`isa_spec`, `chronos_asm`, `chronos_golden`) + Lean 4.38 | **6 independent zero-bubble direct-SRAM lanes**, `6 × 256×32` (48 Kbit) foundry macros, 16b LUT16 line encoder + sticky RLC + programmable 1..32b GF(2) CRC/LFSR + FF→FF NCO + 4-deep HW loops + 6-lane mailbox/event crossbar + 24-pin autonomous reclaim | **84.6 MHz** slow-corner `speed` (`75.2 MHz` `area`; `60 MHz` nominal, `48 MHz` USB) | Cycle-exact deadline certs (`wait_at`), HW open-drain clamp across all 8 `uio` pads, **fail-safe trap pin disengage (hi-Z)** | **23 assembled firmwares, 16 BFM suites:** UART TX/RX auto-baud (±3.3%), SPI M0–3/Slave/QSPI (60 Mbps), I²C M+S (stretch/arb/NACK), USB 1.1 LS TX+RX (NRZI/stuff/CRC16/drift/enum), 10BASE-T TX+RX (CRC32/NLP/jitter), CAN 2.0B (stuff/CRC15/ACK/arb), 1-Wire (CRC8), WS2812B, I²S, SWD, PS/2, JTAG TAP, zero-host SPI→XBar→UART bridge, 6-lane concurrent, 24-pin reclaim | **5-layer stack:** Verilator 5.055 C++20↔Rust-FFI (**31.8 Mcycles/s**, 1.024M-cycle fuzz, 0 mismatches + 50k X-pess), **8/8 SBY** (`aiger rIC3` unbounded + `bitwuzla`), **6/6 EQY** (incl. 1-hot FSM recoding via `rIC3`) + 2 smoke EQY, **Lean 4.38** proofs (`0` forbidden axioms) re-checked by **`pluplu-clang` & `aitp`** (`68,818` decls) |
| **`MarcosAsh/protocol-emulator`** | Hardcaml (OCaml) | 8×4 slot, deadline-driven ISA (`t`/`p` registers, `wait t+`), on-chip timing-certificate verifier kernel | 48 MHz | On-chip cert verifier; halts & releases pins on missed deadline | Deadline-driven serial protocols (public baseline/demo focus) | SymbiYosys formal verification |
| **`akln0401` / Nuntius** ("Cat on a Chip") | Verilog/RTL | 8×4 slot, corner-placed SRAMs, cycle-exact engines, LUT encoding, SPI-loaded programs, metal-layer cat artwork ("Sprint") | 60 MHz | Cycle-exact engine scheduling | SPI-loaded multi-protocol LUT emulation | Simulation + layout/artwork polish |
| **`pivotvlsi/jane_street_asic_protocol_emulator`** | Verilog/RTL | 10-core 8-bit accumulator architecture + `256×16` IHP SRAM macros | — | Multi-core program execution | General-purpose accumulator programs | Standard RTL flow |
| **`Sameerakhatoon/...`** | Verilog/RTL | 2-lane 16-instruction ISA + `tsec` compiler-side timing checker | — | Static compiler timing checks (`tsec`) | Narrow 2-lane protocol programs | Static compiler check |
| **`WilliamZhang20/protocol-emulator`** | Verilog/RTL | SRAM bytecode engine + TX/RX FIFOs + register file/ALU | — | Bytecode execution + FIFO buffering | FIFO-buffered serial protocols | Standard RTL flow |
| **`juanmaneo/protocol_emulator`** ("Matriochki") | Verilog/RTL | Hierarchical 4-bit slice CPU / eTPU-inspired architecture | — | Hierarchical eTPU-style microcode | eTPU-style timed pin programs | Standard RTL flow |

---

## 2. Official Judging Criteria Scorecard

### Axis 1 — Post-Fabrication Flexibility *(Primary Criterion)*
- **What judges reward:** Truly programmable engines that adapt to *unplanned* protocols after tapeout — explicitly **not** hardcoded UART/SPI/I²C blocks.
- **Chronos-6 edge:** Zero hardcoded protocol blocks. Instead, every lane combines orthogonal, composable hardware primitives:
  - **16-entry LUT line-code engine + sticky run-length counter (RLC):** Covers NRZ, NRZI, Manchester, differential Manchester, and bit-stuffing/unstuffing (USB, CAN, 10BASE-T) in a single cycle.
  - **Programmable 1..32-bit GF(2) LFSR/CRC unit:** Handles PS/2 1-bit odd parity, 1-Wire Maxim CRC8, CAN CRC15, USB CRC5/CRC16, and IEEE 802.3 Ethernet CRC32 inline at wire speed.
  - **FF→FF 16-bit NCO + `wait_at` / `wait_edge` / `edge_delta`:** Enables arbitrary fractional baud rates, auto-baud recovery (±3.3% UART, ±1.5% USB LS), and ±1-cycle jitter tolerance (10BASE-T).
  - **6-lane event bus & 16-bit mailbox crossbar + autonomous 24-pin reclaim:** Enables zero-host protocol bridges (e.g., SPI→XBar→UART `"CHRONOS!"`) and **6 simultaneous heterogeneous protocols** without external MCU intervention.

### Axis 2 — Area Utilization & PPA (`ihp-sg13cmos5l`, 8×4 slot)
- **Chronos-6 measurements (`phase4-ppa-opt-v1`):**
  - `speed` mode: **`37,357` cells**, **`3,819` FFs**, **`472,909 µm²` stdcell** + `296,931 µm²` SRAM, **`55.8%` non-halo util**, **`62.8%` total die**, **`84.6 MHz` slow-corner `Fmax`** (`4,532 ps` ABC delay).
  - `area` mode: **`30,491` cells**, **`447,333 µm²` stdcell**, **`52.8%` non-halo util**, **`60.7%` total die**, **`75.2 MHz` slow-corner `Fmax`**.
  - High lane density (**6× 32-bit lanes + 48 Kbit SRAM**) vs `Sameerakhatoon` (2 lanes) and wider instruction/datapath per lane than `pivotvlsi`'s 8-bit `256×16` cores — while leaving **44–47% non-halo routing margin** (`465.52 µm` central highway) for clean 5-metal closure.
  - Every single one of the 23 firmwares fits in **10–158 words / 256** (≤61.7% of lane instruction RAM).

### Axis 3 — Verification & Modern Design Methods
- **What sets #1 apart:** `MarcosAsh` uses Hardcaml + SymbiYosys and `Sameerakhatoon` uses a compiler timing checker (`tsec`). **Chronos-6 combines every strongest practice into one automated, reproducible `make verify-all` pipeline:**
  1. **Rust Single Source of Truth (`crates/isa_spec`):** Auto-generates SV headers, Lean 4 ISA definitions, assembler tables, and Rust golden decoders (`--check` enforced).
  2. **Lean 4.38 machine-checked proofs + independent kernel re-checking:** Proves ISA semantics, timing certificates for **all timed firmwares** (`FirmwareCerts.lean`), `trap_disengages_pins`, and `trap_disengage_openDrainSafe` with **zero `sorryAx`, zero `Lean.ofReduceBool`, zero `Lean.trustCompiler`**, independently re-verified by both **`pluplu-clang` (~209 ms)** and **`aitp` (~433 ms, 68,818 declarations)**.
  3. **Hyper-fast native ARM64 differential fuzzing:** Verilator 5.055 C++20↔Rust-FFI hits **~32 Mcycles/s** (`1,024,000` cycles in `0.032s`, `0` mismatches) plus 50k-cycle X-pessimism testing (`--x-assign unique --x-initial unique`).
  4. **Unbounded formal safety (`SBY`):** **8/8 PASS** using `aiger rIC3` inductive proofs and `smtbmc bitwuzla` (global open-drain non-contention, trap hi-Z disengage, FIFO no-underflow/overflow/empty-dout-zero, host SPI run-mask write protection, pin reclaim isolation, xbar non-interference, zero-bubble HW loop invariants).
  5. **Gate-level equivalence (`EQY`):** **6/6 submodules + 2 smoke configs PASS** against `sg13cmos5l_stdcell_slow_1p08V_125C.lib`, including proving `chronos_host_spi` equivalent across Yosys 3-bit→6-bit one-hot FSM recoding via unbounded `aiger rIC3`.
  6. **16/16 Behavioral BFM compliance suites (`0.040s`):** Full protocol-level TX/RX testing including clock drift, jitter, clock stretching, arbitration loss, bad CRC, bad parity trap disengage, zero-host bridge, 6-lane concurrent execution, and 24-pin reclaim.

### Axis 4 — Deliverables & Differentiators
- Complete Rust assembler (`chronos_asm`), certificate generator (`chronos_certgen`), 23 `.asm` protocol firmwares, auto-generated `docs/protocol_portfolio.md`, architecture/Pareto/PPA/competitor reports, and single-command `make verify-all`.

---

## 3. Competitive Gaps to Close in Phase 5 & Phase 6 (Winning #1)

| Area | Competitor Strength | Chronos-6 Action Plan |
|---|---|---|
| **Silicon Signoff (Phase 5)** | `MarcosAsh` & `Nuntius` target full RTL→GDS closure | Run full 5-metal **LibreLane** flow on `ihp-sg13cmos5l` (`465.52 µm` central highway), multi-corner **OpenSTA** (slow/typ/fast), DRC/LVS/antenna clean, and **SDF-annotated gate-level simulation** of key protocol BFMs |
| **On-Chip Timing Safety Story** | `MarcosAsh` has an on-chip cert verifier kernel | Emphasize Chronos-6's complementary **proof-carrying firmware** (compile-time Lean 4.38 + `pluplu-clang`/`aitp` zero-axiom certificates) **plus** runtime hardware safety (**global HW open-drain clamp + fail-safe trap hi-Z disengage**) — zero area/cycle overhead for runtime cert verification! |
| **Host SDK & Live Demo (Phase 6)** | Plug-and-play demo stories win judge mindshare | Ship RP2350 C/MicroPython SDK, host SPI loader, and repeatable live demo scripts (6-lane simultaneous analyzer capture + USB LS + 10BASE-T + zero-host SPI→UART bridge) |
| **Visual / Documentation Polish (Phase 6)** | `Nuntius` uses top-metal cat artwork | Add optional clean top-metal Chronos-6 logo/emblem (only if zero DRC/density risk) plus crisp architecture diagrams and interactive waveform gallery in submission README |
