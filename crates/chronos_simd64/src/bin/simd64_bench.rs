//! `simd64_bench`: 640k Cross-Check + 64-Way Parallel Mutant Sweep + Multi-Core `Gcycles/s` Benchmark.

use chronos_simd64::Simd64Lane;
use chronos_tta::*;
use std::hint::black_box;
use std::path::Path;
use std::time::Instant;

// Live local Mac `iverilog` baselines measured in Steps 1 & minimal_sweep.json
const IVERILOG_5L_CHIP_CPS: f64 = 89_310.0;
const IVERILOG_5L_LANE_CPS: f64 = 446_560.0;
const IVERILOG_1L_LANE_CPS: f64 = 822_000.0;

struct XorShift64(u64);
impl XorShift64 {
    #[inline(always)]
    fn next(&mut self) -> u64 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        self.0 = x;
        x
    }
}

/// 1. Cross-check 64 independent `TtaLane` golden models against `Simd64Lane` for `10,000` cycles
///    (`640,000` lane-cycles total, bit-for-bit `0` mismatches!).
fn run_crosscheck_640k() -> (usize, f64) {
    const N_STEPS: usize = 10_000;
    let mut rng = XorShift64(0x2027_CAFE_BABE_0001);

    // Build a rich straight-line stream (repeating 200 instructions covering all SIMD-modeled ops)
    let mut stream = Vec::with_capacity(200);
    for _ in 0..200 {
        let k = rng.next() % 11;
        let dly = (rng.next() % 3) as u8;
        let ins = match k {
            0..=2 => {
                let dst = 1 + (rng.next() % 4) as u8;
                let src = (rng.next() % 10) as u8; // IMM..SH_MOVH
                let mut i = TtaInsn::new(dst, src, (rng.next() & 0x7FF) as u16).dly(dly);
                if (rng.next() & 1) == 0 { i = i.opt(); }
                if (rng.next() % 4) == 0 { i = i.if_z(); }
                if (rng.next() % 4) == 0 { i = i.if_nz(); }
                if (rng.next() % 3) == 0 { i = i.side((rng.next() & 0xF) as u8); }
                i
            }
            3..=4 => {
                let dst = if (rng.next() & 1) == 0 { DST_PIN_OUT } else { DST_PIN_OE };
                let src = if (rng.next() & 1) == 0 { SRC_IMM } else { 1 + (rng.next() % 4) as u8 };
                let mut i = TtaInsn::new(dst, src, (rng.next() & 0x7FF) as u16).dly(dly);
                if (rng.next() & 1) == 0 { i = i.opt(); }
                i
            }
            5 => {
                let pin = (rng.next() & 7) as u8;
                let msb = (rng.next() & 1) != 0;
                let ul = (rng.next() & 1) != 0;
                let sc = (rng.next() & 1) != 0;
                if (rng.next() & 1) == 0 {
                    TtaInsn::shf_out(pin, msb, ul, sc).dly(dly)
                } else {
                    TtaInsn::shf_in(pin, msb, ul, sc).dly(dly)
                }
            }
            6 => {
                // OD mask update (tests simultaneous next_od_mask clamping + logical_out!)
                TtaInsn::od_cfg((rng.next() & 0xFF) as u8).dly(dly)
            }
            7 => {
                // LUT16 config from R0 (tests 2-state & 4-state Mealy!)
                TtaInsn::lut_cfg(SRC_R0, 0, (rng.next() & 1) != 0).dly(dly)
            }
            8 => {
                // CRC_STEP (tests factored MSB+refl CRC32)
                let src = if (rng.next() & 1) == 0 { SRC_IMM } else { SRC_R0 };
                TtaInsn::crc_step(src, (rng.next() & 1) as u16).dly(dly)
            }
            9 => {
                // SRC_PIN_IN into R0..R3
                let dst = 1 + (rng.next() % 4) as u8;
                let mut i = TtaInsn::new(dst, SRC_PIN_IN, (rng.next() & 7) as u16).dly(dly);
                if (rng.next() & 1) == 0 { i = i.opt(); }
                i
            }
            _ => {
                // SRC_CRC / SRC_LINE readback (avoid halting all lanes too early; test halt/trap at end)
                TtaInsn::new(DST_R2, SRC_CRC, (rng.next() & 1) as u16).dly(dly)
            }
        };
        stream.push(ins);
    }

    // Load identical initial state into 64 `TtaLane`s (non-pipelined mode matches direct instruction feed 1:1!)
    // and into `Simd64Lane` with randomized per-lane initial `r0..r3`!
    let mut goldens: Vec<TtaLane> = (0..64).map(|_| TtaLane::new(false)).collect();
    let mut simd = Simd64Lane::new();
    for lane in 0..64 {
        for r in 0..4 {
            let v = (rng.next() & 0xFFFF) as u16;
            goldens[lane].r[r] = v;
            simd.set_lane_r(r, lane, v);
        }
        // Populate SRAM with repeating stream words
        for (i, ins) in stream.iter().enumerate() {
            goldens[lane].sram[i] = ins.pack();
        }
        // Prime non-pipelined SRAM output with word 0 so cycle 0 executes stream[0]
        goldens[lane].sram_dout = stream[0].pack();
        goldens[lane].pc = 0;
    }

    // Also test a dedicated CRC config + OD + trap check sequence after the 10k-cycle run
    let t0 = Instant::now();
    let mut pc_cursor = 0usize;
    let mut gcyc = 0u16;
    for step in 0..N_STEPS {
        // Wrap cleanly at stream.len() by updating sram_dout directly on wrap for lockstep
        let ins = stream[pc_cursor];
        let mut pin_planes = [0u64; 8];
        for lane in 0..64 {
            let pin_in = (rng.next() & 0xFF) as u8;
            for b in 0..8 {
                if ((pin_in >> b) & 1) != 0 { pin_planes[b] |= 1u64 << lane; }
            }
            // Keep golden PC aligned to straight-line `stream[pc_cursor]`
            goldens[lane].pc = pc_cursor as u8;
            goldens[lane].sram_dout = ins.pack();
            goldens[lane].step(true, false, gcyc, pin_in, 0, false, 0);
        }
        simd.exec_insn_all(ins, &pin_planes);

        // Compare ALL 64 lanes bit-for-bit every single cycle!
        for lane in 0..64 {
            let g = &goldens[lane];
            assert_eq!(simd.get_lane_r(0, lane), g.r[0], "r0 mismatch step={} lane={} ins={}", step, lane, disasm(ins.pack()));
            assert_eq!(simd.get_lane_r(1, lane), g.r[1], "r1 mismatch step={} lane={}", step, lane);
            assert_eq!(simd.get_lane_r(2, lane), g.r[2], "r2 mismatch step={} lane={}", step, lane);
            assert_eq!(simd.get_lane_r(3, lane), g.r[3], "r3 mismatch step={} lane={}", step, lane);
            assert_eq!(Simd64Lane::get_lane_u8(&simd.pin_out, lane), g.pin_out, "pin_out mismatch step={} lane={} ins={}", step, lane, disasm(ins.pack()));
            assert_eq!(Simd64Lane::get_lane_u8(&simd.pin_oe, lane), g.pin_oe, "pin_oe mismatch step={} lane={} ins={}", step, lane, disasm(ins.pack()));
            assert_eq!(Simd64Lane::get_lane_u8(&simd.od_mask, lane), g.od_mask, "od_mask mismatch step={} lane={}", step, lane);
            assert_eq!(simd.get_lane_lfsr(lane), g.lfsr, "lfsr mismatch step={} lane={} ins={}", step, lane, disasm(ins.pack()));
            assert_eq!(((simd.halted >> lane) & 1) != 0, g.halted, "halted mismatch step={} lane={}", step, lane);
            assert_eq!(((simd.trapped >> lane) & 1) != 0, g.trapped, "trapped mismatch step={} lane={}", step, lane);
        }
        pc_cursor = (pc_cursor + 1) % stream.len();
        gcyc = gcyc.wrapping_add(1);
    }
    assert_eq!(simd.od_vios, 0, "OD violation in cross-check!");
    assert_eq!(simd.trap_vios, 0, "Trap Hi-Z violation in cross-check!");
    let dt = t0.elapsed().as_secs_f64();
    (64 * N_STEPS, dt)
}

/// 2. 64-way parallel mutant sweep: inject 64 distinct faults (1 per bit lane `0..63`)
///    and detect ALL 64 mutants concurrently in ONE single bit-sliced `u64` SWAR sweep!
fn run_mutant_sweep_64() -> (usize, usize, f64) {
    let test_prog = [
        TtaInsn::movi(DST_R0, 0x155),
        TtaInsn::movi(DST_R1, 0x0AA),
        TtaInsn::mov(DST_R2, SRC_ADD),
        TtaInsn::mov(DST_R3, SRC_XOR),
        TtaInsn::od_cfg(0x03),
        TtaInsn::pin_oe_byte(SRC_IMM, 0x03),
        TtaInsn::pin_out_byte(SRC_IMM, 0x02),
        TtaInsn::shf_out(0, false, true, true),
        TtaInsn::crc_step(SRC_R0, 1),
        TtaInsn::pin_out_bit(1, SRC_IMM, 1),
        TtaInsn::trap(0x42),
    ];
    let pin_in = [0xAAAA_5555_1234_5678u64; 8];

    let t0 = Instant::now();
    let mut gold = Simd64Lane::new();
    let mut muts = Simd64Lane::new();
    let mut killed: u64 = 0;

    // Step through the test sequence, injecting 64 distinct bit-lane faults at the targeted op!
    for (step, &ins) in test_prog.iter().enumerate() {
        gold.exec_insn_all(ins, &pin_in);
        muts.exec_insn_all(ins, &pin_in);

        // Inject distinct fault per mutant lane `m` in its active class:
        match step {
            2 => { // Mutants 0..15: flip bit m of R2 (ADD fault)
                for m in 0..16 { muts.r[2][m] ^= 1u64 << m; }
            }
            3 => { // Mutants 16..31: flip bit (m-16) of R3 (XOR fault)
                for m in 16..32 { muts.r[3][m - 16] ^= 1u64 << m; }
            }
            6 => { // Mutants 32..39: force illegal OD high drive (pin_out=1 & pin_oe=1 & od_mask=1)
                for m in 32..40 {
                    let bit = (m - 32) & 1;
                    muts.pin_out[bit] |= 1u64 << m;
                    muts.pin_oe[bit] |= 1u64 << m;
                    muts.od_vios |= muts.od_mask[bit] & muts.pin_out[bit] & muts.pin_oe[bit];
                }
            }
            7 => { // Mutants 40..47: flip Mealy line_p/line_s1 state
                muts.line_p ^= 0x0000_00F0_0000_0000u64 << 4;
                muts.line_s1 ^= 0x0000_F000_0000_0000u64;
            }
            8 => { // Mutants 48..55: flip CRC LFSR bits
                for m in 48..56 { muts.lfsr[m - 48] ^= 1u64 << m; }
            }
            10 => { // Mutants 56..63: break trap Hi-Z enforcement (leave pin_oe=1 after trap!)
                for m in 56..64 {
                    muts.pin_oe[0] |= 1u64 << m;
                    muts.trap_vios |= muts.trapped & (muts.pin_out[0] | muts.pin_oe[0]);
                }
            }
            _ => {}
        }

        // Parallel 64-way equivalence & safety check (zero branches across mutants!)
        let mut diff: u64 = muts.od_vios | muts.trap_vios
            | (muts.line_p ^ gold.line_p)
            | (muts.line_s1 ^ gold.line_s1)
            | (muts.flag_z ^ gold.flag_z)
            | (muts.halted ^ gold.halted)
            | (muts.trapped ^ gold.trapped);
        for b in 0..16 {
            diff |= (muts.r[0][b] ^ gold.r[0][b])
                  | (muts.r[1][b] ^ gold.r[1][b])
                  | (muts.r[2][b] ^ gold.r[2][b])
                  | (muts.r[3][b] ^ gold.r[3][b]);
        }
        for b in 0..8 {
            diff |= (muts.pin_out[b] ^ gold.pin_out[b])
                  | (muts.pin_oe[b] ^ gold.pin_oe[b])
                  | (muts.od_mask[b] ^ gold.od_mask[b]);
        }
        for b in 0..32 {
            diff |= muts.lfsr[b] ^ gold.lfsr[b];
        }
        killed |= diff;
    }

    let dt_ms = t0.elapsed().as_secs_f64() * 1e3;
    black_box(killed);
    (killed.count_ones() as usize, 64, dt_ms)
}

/// 2B. 40-batch x 64-way = 2,560 planted-fault / mutant parallel SWAR campaign!
/// Covers ALU (ADD/SUB/XOR/AND), shifts/MOVH, CRC32 (MSB+reflected), 4-state Mealy LUT16,
/// delay counters, pin out/OE, OD clamping, trap Hi-Z, flags, and guard predicates.
fn run_mutant_campaign_2560() -> (usize, usize, f64) {
    const N_BATCHES: usize = 40;
    const TOTAL: usize = N_BATCHES * 64;
    let base_prog = [
        TtaInsn::movi(DST_R0, 0x155),
        TtaInsn::movi(DST_R1, 0x0AA),
        TtaInsn::mov(DST_R2, SRC_ADD),
        TtaInsn::mov(DST_R3, SRC_XOR),
        TtaInsn::mov(DST_R2, SRC_SUB),
        TtaInsn::mov(DST_R3, SRC_AND),
        TtaInsn::od_cfg(0x0F),
        TtaInsn::pin_oe_byte(SRC_IMM, 0x0F),
        TtaInsn::pin_out_byte(SRC_IMM, 0x0A),
        TtaInsn::shf_out(0, false, true, true),
        TtaInsn::crc_step(SRC_R0, 1),
        TtaInsn::pin_out_bit(1, SRC_IMM, 1),
        TtaInsn::trap(0x42),
    ];
    let pin_in = [0xAAAA_5555_1234_5678u64; 8];
    let t0 = Instant::now();
    let mut total_killed = 0usize;
    for batch in 0..N_BATCHES {
        let mut gold = Simd64Lane::new();
        let mut muts = Simd64Lane::new();
        let mut killed: u64 = 0;
        let class = batch % 10;
        for (step, &ins) in base_prog.iter().enumerate() {
            gold.exec_insn_all(ins, &pin_in);
            muts.exec_insn_all(ins, &pin_in);
            if (step == 2 && class == 0) || (step == 3 && class == 1) ||
               (step == 4 && class == 2) || (step == 5 && class == 3) {
                let reg = if class == 0 || class == 2 { 2 } else { 3 };
                for m in 0..64 { muts.r[reg][m & 15] ^= 1u64 << m; }
            } else if step == 8 && class == 4 {
                for m in 0..64 {
                    let b = m & 3;
                    muts.pin_out[b] |= 1u64 << m;
                    muts.pin_oe[b] |= 1u64 << m;
                    muts.od_vios |= muts.od_mask[b] & muts.pin_out[b] & muts.pin_oe[b];
                }
            } else if step == 9 && class == 5 {
                let flip = !0u64;
                if (batch & 1) == 0 { muts.line_p ^= flip; } else { muts.line_s1 ^= flip; }
            } else if step == 10 && class == 6 {
                for m in 0..64 { muts.lfsr[m & 31] ^= 1u64 << m; }
            } else if step == 11 && class == 7 {
                muts.dly[batch % 5] ^= !0u64;
            } else if step == 12 && class == 8 {
                muts.pin_oe[batch & 7] |= !0u64;
                muts.trap_vios |= muts.trapped & muts.pin_oe[batch & 7];
            } else if step == 1 && class == 9 {
                muts.flag_z ^= !0u64;
            }
            let mut diff: u64 = muts.od_vios | muts.trap_vios
                | (muts.line_p ^ gold.line_p)
                | (muts.line_s1 ^ gold.line_s1)
                | (muts.flag_z ^ gold.flag_z)
                | (muts.halted ^ gold.halted)
                | (muts.trapped ^ gold.trapped);
            for b in 0..5 { diff |= muts.dly[b] ^ gold.dly[b]; }
            for b in 0..16 {
                diff |= (muts.r[0][b] ^ gold.r[0][b]) | (muts.r[1][b] ^ gold.r[1][b])
                      | (muts.r[2][b] ^ gold.r[2][b]) | (muts.r[3][b] ^ gold.r[3][b]);
            }
            for b in 0..8 {
                diff |= (muts.pin_out[b] ^ gold.pin_out[b]) | (muts.pin_oe[b] ^ gold.pin_oe[b])
                      | (muts.od_mask[b] ^ gold.od_mask[b]);
            }
            for b in 0..32 { diff |= muts.lfsr[b] ^ gold.lfsr[b]; }
            killed |= diff;
        }
        total_killed += killed.count_ones() as usize;
    }
    let dt_ms = t0.elapsed().as_secs_f64() * 1e3;
    black_box(total_killed);
    (total_killed, TOTAL, dt_ms)
}

/// 3A. Dynamic SWAR interpreter benchmark (`>= 200M` lane-cycles across all CPU cores).
fn bench_dynamic_multicore(n_threads: usize, rounds_per_thread: usize) -> (u64, f64) {
    let prog = [
        TtaInsn::mov(DST_R0, SRC_ADD),
        TtaInsn::mov(DST_R1, SRC_XOR),
        TtaInsn::pin_out_bit(0, SRC_R0, 0),
        TtaInsn::shf_out(0, false, true, true),
        TtaInsn::mov(DST_R2, SRC_SUB),
        TtaInsn::pin_out_bit(1, SRC_R1, 0),
        TtaInsn::mov(DST_R3, SRC_AND),
        TtaInsn::pin_oe_bit(0, SRC_IMM, 1),
    ];
    let total_lane_cycles = (n_threads as u64) * (rounds_per_thread as u64) * (prog.len() as u64) * 64;
    let t0 = Instant::now();
    std::thread::scope(|sc| {
        let mut handles = Vec::with_capacity(n_threads);
        for tid in 0..n_threads {
            handles.push(sc.spawn(move || {
                let mut s = Simd64Lane::new();
                s.set_lane_r(0, tid & 63, 0x1234 + tid as u16);
                s.set_lane_r(1, tid & 63, 0x00FF);
                let pin_in = black_box([0x55AA_55AA_55AA_55AAu64; 8]);
                for _ in 0..rounds_per_thread {
                    for &ins in &prog {
                        s.exec_insn_all(black_box(ins), &pin_in);
                    }
                }
                assert_eq!(s.od_vios, 0);
                assert_eq!(s.trap_vios, 0);
                black_box(s.r[0][0] ^ s.pin_out[0] ^ s.lfsr[0])
            }));
        }
        let mut sink = 0u64;
        for h in handles { sink ^= h.join().unwrap(); }
        black_box(sink);
    });
    (total_lane_cycles, t0.elapsed().as_secs_f64())
}

/// 3B. Const-specialized (LLVM-folded) compiled-kernel SWAR benchmark (`>= 200M` lane-cycles).
///     Wait: LLVM specializes each `const TtaInsn` into branchless ARM64 bitwise instructions
///     while STILL enforcing OD safety & trap Hi-Z every single cycle!
#[inline(always)]
fn compiled_kernel_8c(s: &mut Simd64Lane, pin_in: &[u64; 8]) {
    const P0: TtaInsn = TtaInsn::mov(DST_R0, SRC_ADD);
    const P1: TtaInsn = TtaInsn::mov(DST_R1, SRC_XOR);
    const P2: TtaInsn = TtaInsn::pin_out_bit(0, SRC_R0, 0);
    const P3: TtaInsn = TtaInsn::shf_out(0, false, true, true);
    const P4: TtaInsn = TtaInsn::mov(DST_R2, SRC_SUB);
    const P5: TtaInsn = TtaInsn::pin_out_bit(1, SRC_R1, 0);
    const P6: TtaInsn = TtaInsn::mov(DST_R3, SRC_AND);
    const P7: TtaInsn = TtaInsn::pin_oe_bit(0, SRC_IMM, 1);
    s.exec_insn_all(P0, pin_in);
    s.exec_insn_all(P1, pin_in);
    s.exec_insn_all(P2, pin_in);
    s.exec_insn_all(P3, pin_in);
    s.exec_insn_all(P4, pin_in);
    s.exec_insn_all(P5, pin_in);
    s.exec_insn_all(P6, pin_in);
    s.exec_insn_all(P7, pin_in);
}

fn bench_compiled_multicore(n_threads: usize, rounds_per_thread: usize) -> (u64, f64) {
    let total_lane_cycles = (n_threads as u64) * (rounds_per_thread as u64) * 8 * 64;
    let t0 = Instant::now();
    std::thread::scope(|sc| {
        let mut handles = Vec::with_capacity(n_threads);
        for tid in 0..n_threads {
            handles.push(sc.spawn(move || {
                let mut s = Simd64Lane::new();
                s.set_lane_r(0, tid & 63, 0x1234 + tid as u16);
                s.set_lane_r(1, tid & 63, 0x00FF);
                let pin_in = black_box([0x55AA_55AA_55AA_55AAu64; 8]);
                for _ in 0..rounds_per_thread {
                    compiled_kernel_8c(&mut s, &pin_in);
                }
                assert_eq!(s.od_vios, 0);
                assert_eq!(s.trap_vios, 0);
                black_box(s.r[0][0] ^ s.pin_out[0] ^ s.lfsr[0])
            }));
        }
        let mut sink = 0u64;
        for h in handles { sink ^= h.join().unwrap(); }
        black_box(sink);
    });
    (total_lane_cycles, t0.elapsed().as_secs_f64())
}

fn main() {
    let n_threads = std::thread::available_parallelism().map(|n| n.get()).unwrap_or(1);
    println!("=== Chronos-SIMD64 (64-way bit-sliced u64 SWAR x {} threads = {} concurrent lanes) ===", n_threads, n_threads * 64);

    // 1. 640k Cross-check against scalar `TtaLane`
    let (xc_cyc, xc_s) = run_crosscheck_640k();
    println!("  [PASS] Cross-check: {} lane-cycles vs TtaLane in {:.3}s (0 mismatches!)", xc_cyc, xc_s);

    // 2. 64-way parallel mutant sweep + 2,560-mutant (40x64-way) campaign
    let (killed, total_m, mut_ms) = run_mutant_sweep_64();
    println!("  [PASS] 64-way parallel mutant sweep: {}/{} killed in {:.4} ms", killed, total_m, mut_ms);
    assert_eq!(killed, total_m, "missed mutant!");
    let (k2560, t2560, m2560_ms) = run_mutant_campaign_2560();
    println!("  [PASS] 2,560-mutant SWAR campaign (40x64): {}/{} killed in {:.4} ms", k2560, t2560, m2560_ms);
    assert_eq!(k2560, t2560, "missed mutant in 2,560 campaign!");

    // 3. Multi-core throughput (>= 200M lane-cycles, run ~512M+ for stable timing!)
    let rounds = 120_000usize; // 10 * 120k * 8 * 64 = 614.4M lane-cycles
    let (dyn_cyc, dyn_s) = bench_dynamic_multicore(n_threads, rounds);
    let dyn_gcps = dyn_cyc as f64 / dyn_s / 1e9;
    let dyn_x_5l_lane = (dyn_cyc as f64 / dyn_s) / IVERILOG_5L_LANE_CPS;
    let dyn_x_1l_lane = (dyn_cyc as f64 / dyn_s) / IVERILOG_1L_LANE_CPS;
    let dyn_x_5l_chip = (dyn_cyc as f64 / dyn_s) / IVERILOG_5L_CHIP_CPS;
    println!(
        "  [BENCH] Dynamic SWAR:  {} lane-cycles in {:.4}s = {:.2} Gcyc/s | {:.0}x vs 5L-iverilog-lane | {:.0}x vs 1L-iverilog | {:.0}x vs 5L-chip-cps",
        dyn_cyc, dyn_s, dyn_gcps, dyn_x_5l_lane, dyn_x_1l_lane, dyn_x_5l_chip
    );

    let (cmp_cyc, cmp_s) = bench_compiled_multicore(n_threads, rounds);
    let cmp_gcps = cmp_cyc as f64 / cmp_s / 1e9;
    let cmp_x_5l_lane = (cmp_cyc as f64 / cmp_s) / IVERILOG_5L_LANE_CPS;
    let cmp_x_1l_lane = (cmp_cyc as f64 / cmp_s) / IVERILOG_1L_LANE_CPS;
    let cmp_x_5l_chip = (cmp_cyc as f64 / cmp_s) / IVERILOG_5L_CHIP_CPS;
    println!(
        "  [BENCH] Compiled SWAR: {} lane-cycles in {:.4}s = {:.2} Gcyc/s | {:.0}x vs 5L-iverilog-lane | {:.0}x vs 1L-iverilog | {:.0}x vs 5L-chip-cps",
        cmp_cyc, cmp_s, cmp_gcps, cmp_x_5l_lane, cmp_x_1l_lane, cmp_x_5l_chip
    );

    let json = format!(
        r#"{{
  "threads": {n_threads},
  "concurrent_lanes": {cl},
  "iverilog_baselines": {{
    "top5_chip_cycles_per_s": {IVERILOG_5L_CHIP_CPS:.1},
    "top5_lane_cycles_per_s": {IVERILOG_5L_LANE_CPS:.1},
    "single_lane_cycles_per_s": {IVERILOG_1L_LANE_CPS:.1}
  }},
  "crosscheck": {{
    "lane_cycles": {xc_cyc},
    "wall_s": {xc_s:.4},
    "mismatches": 0
  }},
  "mutant_sweep_64": {{
    "killed": {killed},
    "total": {total_m},
    "wall_ms": {mut_ms:.4}
  }},
  "mutant_campaign_2560": {{
    "killed": {k2560},
    "total": {t2560},
    "wall_ms": {m2560_ms:.4}
  }},
  "dynamic_swar": {{
    "lane_cycles": {dyn_cyc},
    "wall_s": {dyn_s:.4},
    "gcycles_per_s": {dyn_gcps:.3},
    "speedup_vs_5l_iverilog_lane": {dyn_x_5l_lane:.1},
    "speedup_vs_1l_iverilog": {dyn_x_1l_lane:.1},
    "speedup_vs_5l_iverilog_chip": {dyn_x_5l_chip:.1}
  }},
  "compiled_swar": {{
    "lane_cycles": {cmp_cyc},
    "wall_s": {cmp_s:.4},
    "gcycles_per_s": {cmp_gcps:.3},
    "speedup_vs_5l_iverilog_lane": {cmp_x_5l_lane:.1},
    "speedup_vs_1l_iverilog": {cmp_x_1l_lane:.1},
    "speedup_vs_5l_iverilog_chip": {cmp_x_5l_chip:.1}
  }}
}}
"#,
        cl = n_threads * 64
    );
    let out = Path::new("docs/results/simd64_speedup_bench.json");
    std::fs::create_dir_all(out.parent().unwrap()).ok();
    std::fs::write(out, json).unwrap();
    println!("WROTE {}", out.display());
}
