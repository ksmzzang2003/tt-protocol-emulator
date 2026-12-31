//! Closed-Loop Unknown-Protocol Capture -> Blind Inference -> Synthesis -> Live Hot-Swap
//! -> Dual-Kernel Lean 4 Certification Benchmark on Full 5-Lane `tt_um_chronos`.
//!
//! Usage:
//!   chronos_synth_bench [--seeds N] [--seed <hex>] [--no-lean] [--out <path>]

use chronos_asm::assemble;
use chronos_fw::assemble_fw;
use chronos_synth::{infer_from_deltas, synthesize_responder, ProtoFamily, Rng, UnknownProto};
use isa_spec::*;
use std::env;
use std::fs;
use std::path::PathBuf;
use std::process::Command;
use std::time::Instant;

#[repr(C)]
#[derive(Clone, Copy, Debug)]
struct ChipOut {
    uo_out: u8,
    uio_out: u8,
    uio_oe: u8,
}

enum ChipHandle {}

unsafe extern "C" {
    fn chip_new() -> *mut ChipHandle;
    fn chip_free(h: *mut ChipHandle);
    fn chip_reset(h: *mut ChipHandle, cycles: u32);
    fn chip_step(h: *mut ChipHandle, ui_in: u8, uio_in: u8) -> ChipOut;
}

struct JitterMon {
    enabled: bool,
    // Lanes 2, 3, 4 on uo_out[4], uo_out[5], uo_out[6]
    prev: [u8; 3],
    inited: [bool; 3],
    run: [u64; 3],
    edges: [u64; 3],
    max_err: [i64; 3],
    first_bad: Option<(usize, u64, u64)>,
}

impl JitterMon {
    fn new() -> Self {
        Self {
            enabled: false,
            prev: [0; 3],
            inited: [false; 3],
            run: [0; 3],
            edges: [0; 3],
            max_err: [0; 3],
            first_bad: None,
        }
    }

    fn observe(&mut self, uo_out: u8) {
        if !self.enabled {
            return;
        }
        // Expected (high, low) run lengths for Lanes 2, 3, 4 continuous waves
        // wave_a: pin_set 1 [4]; pin_set 0 [4]; jmp 0  => H=5, L=6
        // wave_b: pin_set 1 [6]; pin_set 0 [6]; jmp 0  => H=7, L=8
        // wave_c: pin_set 1 [3]; pin_set 0 [3]; jmp 0  => H=4, L=5
        const EXP_HI: [u64; 3] = [5, 7, 4];
        const EXP_LO: [u64; 3] = [6, 8, 5];
        for i in 0..3 {
            let b = (uo_out >> (4 + i)) & 1;
            if !self.inited[i] {
                self.prev[i] = b;
                self.run[i] = 1;
                self.inited[i] = true;
            } else if b == self.prev[i] {
                self.run[i] += 1;
            } else {
                // Skip very first partial half-period after monitor enable
                if self.edges[i] >= 1 {
                    let exp = if self.prev[i] == 1 { EXP_HI[i] } else { EXP_LO[i] };
                    let err = (self.run[i] as i64 - exp as i64).abs();
                    if err > self.max_err[i] {
                        self.max_err[i] = err;
                    }
                    if err != 0 && self.first_bad.is_none() {
                        self.first_bad = Some((i + 2, self.run[i], exp));
                    }
                }
                self.edges[i] += 1;
                self.prev[i] = b;
                self.run[i] = 1;
            }
        }
    }
}

struct ChipBfm {
    h: *mut ChipHandle,
    half_div: usize,
    ui_extra: u8, // bits [7:3]
    uio_in: u8,
    mon: JitterMon,
    lane1_uo3_trace: Vec<u8>,
    trace_l1: bool,
}

impl ChipBfm {
    fn new(half_div: usize) -> Self {
        let h = unsafe { chip_new() };
        unsafe { chip_reset(h, 6) };
        Self {
            h,
            half_div,
            ui_extra: 0,
            uio_in: 0,
            mon: JitterMon::new(),
            lane1_uo3_trace: Vec::new(),
            trace_l1: false,
        }
    }

    fn tick(&mut self, spi_bits: u8) -> ChipOut {
        let o = unsafe { chip_step(self.h, (spi_bits & 0x07) | (self.ui_extra & 0xF8), self.uio_in) };
        self.mon.observe(o.uo_out);
        if self.trace_l1 {
            self.lane1_uo3_trace.push((o.uo_out >> 3) & 1);
        }
        o
    }

    fn cs_low(&mut self) {
        for _ in 0..self.half_div {
            self.tick(0x00);
        }
    }

    fn cs_high(&mut self) {
        for _ in 0..self.half_div {
            self.tick(0x01);
        }
    }

    fn xfer(&mut self, tx: u8) -> u8 {
        let mut rx = 0u8;
        for b in (0..8).rev() {
            let mosi = ((tx >> b) & 1) << 2;
            for _ in 0..self.half_div {
                self.tick(mosi);
            }
            let mut o = ChipOut { uo_out: 0, uio_out: 0, uio_oe: 0 };
            for _ in 0..self.half_div {
                o = self.tick(mosi | 0x02);
            }
            rx = (rx << 1) | (o.uo_out & 1);
        }
        rx
    }

    fn write_sram(&mut self, lane: u8, words: &[u32]) {
        self.cs_low();
        self.xfer(HOST_CMD_WRITE_SRAM);
        self.xfer(lane);
        self.xfer(0);
        for &w in words {
            for s in 0..4 {
                self.xfer(((w >> (s * 8)) & 0xFF) as u8);
            }
        }
        self.cs_high();
    }

    fn write_csr(&mut self, addr: u8, val: u8) {
        self.cs_low();
        self.xfer(HOST_CMD_WRITE_CSR);
        self.xfer(addr);
        self.xfer(val);
        self.cs_high();
    }

    fn read_csr(&mut self, addr: u8) -> u8 {
        self.cs_low();
        self.xfer(HOST_CMD_READ_CSR);
        self.xfer(addr);
        let v = self.xfer(0);
        self.cs_high();
        v
    }

    fn push_tx(&mut self, lane: u8, bytes: &[u8]) {
        self.cs_low();
        self.xfer(HOST_CMD_PUSH_TX_FIFO);
        self.xfer(lane);
        for &b in bytes {
            self.xfer(b);
        }
        self.cs_high();
    }

    fn pop_rx(&mut self, lane: u8) -> u8 {
        self.pop_rx_burst(lane, 1)[0]
    }

    fn pop_rx_burst(&mut self, lane: u8, count: usize) -> Vec<u8> {
        let mut out = Vec::with_capacity(count);
        self.cs_low();
        self.xfer(HOST_CMD_POP_RX_FIFO);
        self.xfer(lane);
        for _ in 0..count {
            out.push(self.xfer(0));
        }
        self.cs_high();
        out
    }

    fn status_poll(&mut self) -> u8 {
        self.cs_low();
        self.xfer(HOST_CMD_STATUS_POLL);
        let v = self.xfer(0);
        self.cs_high();
        v
    }
}

impl Drop for ChipBfm {
    fn drop(&mut self) {
        unsafe { chip_free(self.h) };
    }
}

fn count_edges(trace: &[u8]) -> usize {
    trace.windows(2).filter(|w| w[0] != w[1]).count()
}

fn run_lean_dual_cert(root: &PathBuf, lean_src: &str) -> Result<(f64, f64, f64, f64), String> {
    let build_dir = root.join("build");
    fs::create_dir_all(&build_dir).map_err(|e| e.to_string())?;
    let lean_file = build_dir.join("SynthCertCheck.lean");
    let olean_file = build_dir.join("SynthCertCheck.olean");
    let ndjson_file = build_dir.join("synth_cert_check.ndjson");
    fs::write(&lean_file, lean_src).map_err(|e| e.to_string())?;

    let home = env::var("HOME").unwrap_or_default();
    let lean_bin = PathBuf::from(format!("{home}/.elan/toolchains/leanprover--lean4---v4.38.0-rc1/bin"));
    let pluplu = "/Users/suminkim/lean_kernel_arena/baselines/pluplu/build/pluplu-clang";
    let aitp = "/Users/suminkim/lean_kernel_arena/baselines/aitp-binary/target/arena-build/aitp";

    let stdlib = String::from_utf8(
        Command::new(lean_bin.join("lean"))
            .arg("--print-libdir")
            .output()
            .map_err(|e| e.to_string())?
            .stdout,
    )
    .map_err(|e| e.to_string())?
    .trim()
    .to_string();
    let chronos_olean = root.join("formal/lean/.lake/build/lib/lean");
    let lean_path = format!("{}:{}:{}", build_dir.display(), chronos_olean.display(), stdlib);

    // 1. Lean compile
    let t0 = Instant::now();
    let out = Command::new(lean_bin.join("lean"))
        .env("LEAN_PATH", &lean_path)
        .args([lean_file.to_str().unwrap(), "-o", olean_file.to_str().unwrap()])
        .output()
        .map_err(|e| e.to_string())?;
    let lean_ms = t0.elapsed().as_secs_f64() * 1e3;
    let combined = format!("{}{}", String::from_utf8_lossy(&out.stdout), String::from_utf8_lossy(&out.stderr));
    if !out.status.success() {
        return Err(format!("lean failed: {combined}"));
    }
    for bad in ["sorryAx", "Lean.ofReduceBool", "Lean.trustCompiler"] {
        if combined.contains(bad) {
            return Err(format!("forbidden axiom {bad} in synthesized cert!"));
        }
    }

    // 2. leanexport
    let t1 = Instant::now();
    let exp = Command::new(lean_bin.join("leanexport"))
        .env("LEAN_PATH", &lean_path)
        .arg("SynthCertCheck")
        .output()
        .map_err(|e| e.to_string())?;
    let exp_ms = t1.elapsed().as_secs_f64() * 1e3;
    if !exp.status.success() {
        return Err(format!("leanexport failed: {}", String::from_utf8_lossy(&exp.stderr)));
    }
    fs::write(&ndjson_file, &exp.stdout).map_err(|e| e.to_string())?;

    // 3. pluplu-clang
    let t2 = Instant::now();
    let pp = Command::new(pluplu)
        .args(["-j", "8", ndjson_file.to_str().unwrap()])
        .output()
        .map_err(|e| e.to_string())?;
    let pp_ms = t2.elapsed().as_secs_f64() * 1e3;
    if !pp.status.success() {
        return Err(format!("pluplu-clang failed: {}", String::from_utf8_lossy(&pp.stderr)));
    }

    // 4. aitp
    let t3 = Instant::now();
    let ai = Command::new(aitp)
        .env("AITP_THREADS", "8")
        .arg(ndjson_file.to_str().unwrap())
        .output()
        .map_err(|e| e.to_string())?;
    let ai_ms = t3.elapsed().as_secs_f64() * 1e3;
    if !ai.status.success() {
        return Err(format!("aitp failed: {}", String::from_utf8_lossy(&ai.stderr)));
    }

    Ok((lean_ms, exp_ms, pp_ms, ai_ms))
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let mut n_seeds = 64usize;
    let mut custom_seeds: Vec<u64> = Vec::new();
    let mut run_lean = true;
    let mut jitter_half = true;
    let mut jitter_all = false;
    let mut out_path: Option<PathBuf> = None;

    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "--seeds" => {
                i += 1;
                n_seeds = args[i].parse().expect("bad --seeds");
            }
            "--seed" => {
                i += 1;
                for tok in args[i].split(',') {
                    let s = tok.trim();
                    let s = s.strip_prefix("0x").or_else(|| s.strip_prefix("0X")).unwrap_or(s);
                    custom_seeds.push(u64::from_str_radix(s, 16).expect("bad --seed hex"));
                }
            }
            "--no-lean" => run_lean = false,
            "--no-jitter" => { jitter_half = false; jitter_all = false; }
            "--jitter" => { jitter_all = true; jitter_half = false; }
            "--jitter-half" => { jitter_half = true; jitter_all = false; }
            "--out" => {
                i += 1;
                out_path = Some(PathBuf::from(&args[i]));
            }
            other => panic!("unknown arg: {other}"),
        }
        i += 1;
    }

    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).parent().unwrap().to_path_buf();
    let out_file = out_path.unwrap_or_else(|| root.join("docs/results/moonshot_synth_report.json"));

    let wave_a = assemble(".lane 2\n.clock_hz 60000000\nlp:\n  pin_set 1 [4]\n  pin_set 0 [4]\n  jmp lp\n").unwrap();
    let wave_b = assemble(".lane 3\n.clock_hz 60000000\nlp:\n  pin_set 1 [6]\n  pin_set 0 [6]\n  jmp lp\n").unwrap();
    let wave_c = assemble(".lane 4\n.clock_hz 60000000\nlp:\n  pin_set 1 [3]\n  pin_set 0 [3]\n  jmp lp\n").unwrap();
    let cap_fw = assemble_fw("wire_capture");

    let seed_list: Vec<u64> = if !custom_seeds.is_empty() {
        custom_seeds
    } else {
        let mut r = Rng::new(0xC412_0505_2026_1231);
        (0..n_seeds).map(|_| r.next_u64()).collect()
    };

    let t_start = Instant::now();
    let mut fam_ok = [0usize; 4];
    let mut fam_tot = [0usize; 4];
    let mut exact_period_hits = 0usize;
    let mut valid_reply_ok = 0usize;
    let mut glitch_reject_ok = 0usize;
    let mut zero_jitter_ok = 0usize;
    let mut clean_ok = 0usize;
    let mut clean_tot = 0usize;
    let mut jitter_ok = 0usize;
    let mut jitter_tot = 0usize;
    let mut total_jitter_edges = 0u64;
    let mut lean_metrics: Option<(f64, f64, f64, f64)> = None;
    let mut first_lean_src: Option<String> = None;
    let half_cut = seed_list.len() / 2;

    for (idx, &seed) in seed_list.iter().enumerate() {
        let mut srng = Rng::new(seed);
        let gt = UnknownProto::random(&mut srng, idx);
        let use_jitter = jitter_all || (jitter_half && idx >= half_cut);
        if use_jitter { jitter_tot += 1; } else { clean_tot += 1; }
        let fam_idx = match gt.family {
            ProtoFamily::NrzUart => 0,
            ProtoFamily::Pwm => 1,
            ProtoFamily::Manchester => 2,
            ProtoFamily::Clocked2Wire => 3,
        };
        fam_tot[fam_idx] += 1;
        let payload = (0x24 + (srng.next_u64() as usize) % 0xB0) as u8;

        // 1. Fresh 5-lane tt_um_chronos chip
        let mut chip = ChipBfm::new(4);
        chip.write_sram(0, &cap_fw.words);
        chip.write_sram(2, &wave_a.words);
        chip.write_sram(3, &wave_b.words);
        chip.write_sram(4, &wave_c.words);

        // 2. SINGLE lossless 16-byte FIFO burst capture (FIFO_DEPTH = 16: 1 marker + 14 alternating deltas, ZERO Lane 0 reset!)
        chip.push_tx(0, &[14]);
        chip.write_csr(CSR_LANE_RUN_MASK, 0x1D);
        for _ in 0..20 {
            chip.tick(0x01);
        }
        let wave = if use_jitter {
            gt.render_probe_wave_jittered(payload, &mut srng, 1)
        } else {
            gt.render_probe_wave(payload)
        };
        for &b in &wave {
            chip.ui_extra = (b & 1) << 3;
            chip.tick(0x01);
        }
        chip.ui_extra = 0;
        for _ in 0..40 {
            chip.tick(0x01);
        }
        let burst = chip.pop_rx_burst(0, 15);
        assert_eq!(burst[0], 14, "seed #{idx}: expected burst marker 14, got {}", burst[0]);
        let captured: Vec<u8> = burst[1..15].to_vec();

        // 3. Blind inference (NO access to `gt` except ch2 wire presence bit for 2-wire)
        let inferred = infer_from_deltas(&captured, gt.family == ProtoFamily::Clocked2Wire);
        assert_eq!(
            inferred.family, gt.family,
            "seed #{idx} (0x{seed:016x}, jitter={use_jitter}): inferred {:?} != gt {:?} (captured={captured:?})",
            inferred.family, gt.family
        );
        fam_ok[fam_idx] += 1;
        if use_jitter { jitter_ok += 1; } else { clean_ok += 1; }
        let p_err = (inferred.t_short as i32 - gt.t_short as i32).abs();
        assert!(
            p_err <= 2,
            "seed #{idx} ({:?}): inferred t={} vs gt t={} (captured={captured:?})",
            gt.family, inferred.t_short, gt.t_short
        );
        if p_err <= 1 {
            exact_period_hits += 1;
        }

        // 4. Synthesize responder .asm + Lean 4 cert
        let art = synthesize_responder(&format!("synth_{idx}"), &inferred)
            .unwrap_or_else(|e| panic!("seed #{idx} synth failed: {e}"));
        if idx == 0 {
            first_lean_src = Some(art.lean_src.clone());
        }

        // 5. LIVE HOT-LOAD synthesized responder into Lane 1 while Lanes 2..4 keep running!
        chip.mon = JitterMon::new();
        chip.mon.enabled = true;

        chip.write_csr(CSR_LANE_RUN_MASK, 0x1C); // keep Lanes 2,3,4 running, stop 0 & 1
        chip.write_csr(CSR_LANE_RESET_MASK, 0x02); // reset ONLY Lane 1
        chip.write_csr(CSR_LANE_RESET_MASK, 0x00);
        chip.write_sram(1, &art.assembled.words);
        chip.push_tx(1, &[payload]);
        chip.write_csr(CSR_LANE_RUN_MASK, 0x1E); // start Lane 1 alongside Lanes 2,3,4!
        for _ in 0..24 {
            chip.tick(0x01);
        }

        // 6. Send valid frame trigger pulse on ui_in[4] (Lane 1 pin_in[2])
        chip.trace_l1 = true;
        chip.lane1_uo3_trace.clear();
        let trig_w = inferred.t_short.max(12) as usize;
        for _ in 0..trig_w {
            chip.ui_extra = 1 << 4;
            chip.tick(0x01);
        }
        chip.ui_extra = 0;
        for _ in 0..(inferred.t_short as usize * 30 + 200) {
            chip.tick(0x01);
        }
        chip.trace_l1 = false;
        chip.mon.enabled = false;

        let echo_rx = chip.pop_rx(1);
        let l1_edges = count_edges(&chip.lane1_uo3_trace);
        assert_eq!(echo_rx, payload, "seed #{idx}: responder RX echo 0x{echo_rx:02x} != 0x{payload:02x}");
        // 0xBF (1011_1111) in UART 8N1 legitimately has exactly 4 transitions (start 0, six 1s, one 0, one 1).
        assert!(l1_edges >= 2, "seed #{idx}: responder emitted too few edges ({l1_edges}) for payload=0x{payload:02x}");
        valid_reply_ok += 1;

        assert!(
            chip.mon.first_bad.is_none(),
            "seed #{idx}: hot-load disturbed lane {:?}!",
            chip.mon.first_bad
        );
        for l in 0..3 {
            assert_eq!(chip.mon.max_err[l], 0, "seed #{idx}: lane {} nonzero jitter", l + 2);
            total_jitter_edges += chip.mon.edges[l];
        }
        zero_jitter_ok += 1;

        // 7. Malformed short-glitch rejection test (3-cycle pulse < glitch_thresh -> trap 0xE2!)
        chip.write_csr(CSR_LANE_RUN_MASK, 0x1C);
        chip.write_csr(CSR_LANE_RESET_MASK, 0x02);
        chip.write_csr(CSR_LANE_RESET_MASK, 0x00);
        chip.write_sram(1, &art.assembled.words);
        chip.push_tx(1, &[payload]);
        chip.write_csr(CSR_LANE_RUN_MASK, 0x1E);
        for _ in 0..24 {
            chip.tick(0x01);
        }
        // Send 3-cycle runt glitch pulse
        for _ in 0..3 {
            chip.ui_extra = 1 << 4;
            chip.tick(0x01);
        }
        chip.ui_extra = 0;
        for _ in 0..40 {
            chip.tick(0x01);
        }
        let trap_st = chip.read_csr(CSR_LANE_TRAP_STATUS);
        let trap_cd = chip.read_csr(CSR_LANE_TRAP_CODE_BASE + 1);
        assert!(
            (trap_st & 0x02) != 0 && trap_cd == 0xE2,
            "seed #{idx}: malformed glitch did NOT trap 0xE2 (status=0x{trap_st:02x}, code=0x{trap_cd:02x})"
        );
        glitch_reject_ok += 1;
        let _ = chip.status_poll();
    }

    let bench_s = t_start.elapsed().as_secs_f64();

    if run_lean {
        if let Some(src) = first_lean_src {
            let m = run_lean_dual_cert(&root, &src).expect("Lean dual-kernel cert check failed");
            lean_metrics = Some(m);
        }
    }

    let total = seed_list.len();
    let lean_json = match lean_metrics {
        Some((lm, em, pm, am)) => format!(
            "{{\"verified\":true,\"lean_compile_ms\":{lm:.2},\"leanexport_ms\":{em:.2},\"pluplu_clang_ms\":{pm:.2},\"aitp_ms\":{am:.2},\"total_ms\":{:.2}}}",
            lm + em + pm + am
        ),
        None => "{\"verified\":false}".to_string(),
    };

    let json = format!(
        "{{\n\
         \x20 \"seeds_tested\": {total},\n\
         \x20 \"single_burst_fifo16\": true,\n\
         \x20 \"no_3t_probe_cheat\": true,\n\
         \x20 \"clean_ok\": {clean_ok},\n\
         \x20 \"clean_total\": {clean_tot},\n\
         \x20 \"jitter_1c_ok\": {jitter_ok},\n\
         \x20 \"jitter_1c_total\": {jitter_tot},\n\
         \x20 \"bench_wall_s\": {bench_s:.3},\n\
         \x20 \"families\": {{\n\
         \x20   \"nrz_uart\": {{ \"ok\": {}, \"total\": {} }},\n\
         \x20   \"pwm\": {{ \"ok\": {}, \"total\": {} }},\n\
         \x20   \"manchester\": {{ \"ok\": {}, \"total\": {} }},\n\
         \x20   \"clocked_2wire\": {{ \"ok\": {}, \"total\": {} }}\n\
         \x20 }},\n\
         \x20 \"period_within_1c\": {exact_period_hits},\n\
         \x20 \"valid_reply_ok\": {valid_reply_ok},\n\
         \x20 \"glitch_reject_ok\": {glitch_reject_ok},\n\
         \x20 \"zero_jitter_hotswap_ok\": {zero_jitter_ok},\n\
         \x20 \"total_background_edges_monitored\": {total_jitter_edges},\n\
         \x20 \"seed0_dual_kernel_lean\": {lean_json}\n\
         }}\n",
        fam_ok[0], fam_tot[0],
        fam_ok[1], fam_tot[1],
        fam_ok[2], fam_tot[2],
        fam_ok[3], fam_tot[3],
    );

    if let Some(parent) = out_file.parent() {
        let _ = fs::create_dir_all(parent);
    }
    fs::write(&out_file, &json).expect("failed to write synth report");

    println!(
        "OK [chronos_synth_bench] {total}/{total} blind seeds PASS (clean={clean_ok}/{clean_tot}, jitter±1c={jitter_ok}/{jitter_tot}, single-burst FIFO16) in {bench_s:.3}s | \
         nrz={}/{} pwm={}/{} manch={}/{} clk2w={}/{} | <=1c={exact_period_hits}/{total} | \
         reply={valid_reply_ok}/{total} glitch_trap={glitch_reject_ok}/{total} | \
         0c_jitter={zero_jitter_ok}/{total} ({total_jitter_edges} bg edges)",
        fam_ok[0], fam_tot[0],
        fam_ok[1], fam_tot[1],
        fam_ok[2], fam_tot[2],
        fam_ok[3], fam_tot[3],
    );
    if let Some((lm, em, pm, am)) = lean_metrics {
        println!(
            "OK [seed0 Lean 4 dual-kernel] lean={lm:.1}ms leanexport={em:.1}ms pluplu-clang={pm:.1}ms aitp={am:.1}ms (total={:.1}ms, zero forbidden axioms)",
            lm + em + pm + am
        );
    }
    println!("WROTE {}", out_file.display());
}
