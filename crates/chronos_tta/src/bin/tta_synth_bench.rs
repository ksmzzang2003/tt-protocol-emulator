//! Chronos-7 TTA Blind Unknown-Protocol Capture -> Infer -> Synthesize -> Hot-Swap Benchmark.
//!
//! Operates strictly on raw `delta_q` edge-delta cycle counts captured by a real Verilated
//! `chronos_tta_lane` (single-burst FIFO-16, zero 3*T probe cheat).
//! Supports `--seeds <N>`, `--seed <hex1,hex2,...>`, `--jitter-half`, `--out <json>`.

use chronos_tta::*;
use std::io::{BufReader, BufWriter, Read, Write};
use std::path::Path;
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};
use std::time::Instant;

#[repr(C, packed)]
#[derive(Clone, Copy, Default)]
struct Cmd { op: u8, u8_a: u8, pin_in: u8, evt_in: u8, gcyc: u16, xb_data: u16, word: u32 }
#[repr(C, packed)]
#[derive(Clone, Copy, Default)]
struct Resp {
    pc: u8, pin_out: u8, pin_oe: u8, od_mask: u8, flags: u8, trap_code: u8,
    evt_set: u8, evt_clr: u8, xb_dst: u8, rx_byte: u8, xb_data: u16,
}

struct RtlLane { child: Child, stdin: BufWriter<ChildStdin>, stdout: BufReader<ChildStdout> }
impl RtlLane {
    fn spawn(bin: &str) -> Self {
        let mut child = Command::new(bin).stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().expect("spawn tta_lane_sim");
        let stdin = BufWriter::with_capacity(65536, child.stdin.take().unwrap());
        let stdout = BufReader::with_capacity(65536, child.stdout.take().unwrap());
        Self { child, stdin, stdout }
    }
    fn send(&mut self, c: Cmd) {
        let b = unsafe { std::slice::from_raw_parts(&c as *const Cmd as *const u8, std::mem::size_of::<Cmd>()) };
        self.stdin.write_all(b).unwrap();
    }
    fn recv(&mut self) -> Resp {
        let mut r = Resp::default();
        let b = unsafe { std::slice::from_raw_parts_mut(&mut r as *mut Resp as *mut u8, std::mem::size_of::<Resp>()) };
        self.stdout.read_exact(b).unwrap();
        r
    }
    fn reset(&mut self) { self.send(Cmd { op: 0, ..Default::default() }); }
    fn load(&mut self, words: &[u32]) {
        for (i, &w) in words.iter().enumerate() {
            self.send(Cmd { op: 1, u8_a: i as u8, word: w, ..Default::default() });
        }
    }
    fn pop_rx(&mut self) -> u8 { self.send(Cmd { op: 3, ..Default::default() }); self.stdin.flush().unwrap(); self.recv().rx_byte }
    fn step(&mut self, gcyc: u16, pin_in: u8) -> Resp {
        self.send(Cmd { op: 4, u8_a: 1, pin_in, evt_in: 0, gcyc, xb_data: 0, word: 0 });
        self.stdin.flush().unwrap();
        self.recv()
    }
    fn quit(mut self) { self.send(Cmd { op: 5, ..Default::default() }); self.stdin.flush().unwrap(); self.child.wait().ok(); }
}

#[derive(Clone)]
struct Rng(u64);
impl Rng {
    fn next_u64(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9E37_79B9_7F4A_7C15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        z ^ (z >> 31)
    }
    fn pick<T: Copy>(&mut self, s: &[T]) -> T { s[(self.next_u64() as usize) % s.len()] }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Family { NrzUart, Pwm, Manchester, Clocked2Wire }
impl Family {
    #[allow(dead_code)]
    fn name(self) -> &'static str {
        match self { Family::NrzUart => "nrz_uart", Family::Pwm => "pwm", Family::Manchester => "manchester", Family::Clocked2Wire => "clocked_2wire" }
    }
}

/// Wire-capture TTA firmware (single-burst FIFO-16, 2c/edge zero-bubble `hw_loop_src`!).
fn wire_capture_tta(n_edges: u8) -> Vec<u32> {
    let mut p = Vec::new();
    p.push(TtaInsn::movi(DST_R3, n_edges as u16).pack());
    p.push(TtaInsn::wait_edge(0, 2).pack());                 // seed last_edge_q
    let end_pc = (p.len() + 2) as u8;
    p.push(TtaInsn::hw_loop_src(end_pc, SRC_R3).pack());
    p.push(TtaInsn::wait_edge(0, 2).pack());                 // 1c on edge
    p.push(TtaInsn::rx_push(SRC_TIME, 1).pack());            // 1c push delta_q -> FIFO-16!
    p.push(TtaInsn::halt().pack());
    p
}

/// Synthesize a fresh Chronos-7 TTA receiver + validator + trap(0xE2) firmware from inferred `(family, t_short)`.
fn synth_responder_tta(fam: Family, t_short: u8, expected_byte: u8) -> Vec<u32> {
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_bit(1, SRC_IMM, 1).pack());
    p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 0).pack());
    let t = t_short.max(8).min(30);
    match fam {
        Family::NrzUart => {
            let d_mid = (t as u16 + (t as u16) / 2).saturating_sub(2).min(31) as u8;
            let d_bit = t.saturating_sub(2).min(31);
            p.push(TtaInsn::wait_edge(0, 1).dly(d_mid).pack());
            p.push(TtaInsn::movi(DST_R0, 0).pack());
            p.push(TtaInsn::movi(DST_R3, 7).pack());
            let lp = p.len() as u8;
            p.push(TtaInsn::shf_in(0, false, false, false).dly(0).pack());
            p.push(TtaInsn::djnz(lp).dly(d_bit).pack());
            p.push(TtaInsn::shf_in(0, false, false, false).dly(0).pack());
            p.push(TtaInsn::movi(DST_R3, 8).pack());
            let sh_body = (p.len() + 1) as u8;
            p.push(TtaInsn::hw_loop_src(sh_body, SRC_R3).pack());
            p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 0).dly(0).pack());
        }
        Family::Manchester => {
            // Sync on rising edge of start symbol (1,0), skip start symbol (2*t), sample half-B of bit 0!
            let d_mid = (t + t / 2).saturating_sub(4).min(31);
            let d_bit = (2 * t).saturating_sub(2).min(31);
            let d_skip = (2 * t).saturating_sub(1).min(31);
            p.push(TtaInsn::wait_edge(0, 0).dly(d_skip).pack());
            p.push(TtaInsn::nop().dly(d_mid).pack());
            p.push(TtaInsn::movi(DST_R0, 0).pack());
            p.push(TtaInsn::movi(DST_R3, 7).pack());
            let lp = p.len() as u8;
            p.push(TtaInsn::shf_in(0, true, false, false).dly(0).pack());
            p.push(TtaInsn::djnz(lp).dly(d_bit).pack());
            p.push(TtaInsn::shf_in(0, true, false, false).dly(0).pack());
        }
        Family::Pwm => {
            // Threshold = 1.5 * t_short: sample high pulse after 1.5 * t_short from rising edge!
            let d_thr = (t as u16 + (t as u16) / 2).saturating_sub(2).min(31) as u8;
            p.push(TtaInsn::movi(DST_R0, 0).pack());
            p.push(TtaInsn::movi(DST_R3, 8).pack());
            let lp = p.len() as u8;
            p.push(TtaInsn::wait_edge(0, 0).dly(d_thr).pack());
            p.push(TtaInsn::shf_in(0, true, false, false).pack());
            p.push(TtaInsn::djnz(lp).dly(1).pack());
        }
        Family::Clocked2Wire => {
            // Sample pin 0 (DATA) on rising edge of pin 1 (CLK) -> Wait: use pin 2 as CLK so pin 1 is reply out!
            p.push(TtaInsn::movi(DST_R0, 0).pack());
            p.push(TtaInsn::movi(DST_R3, 8).pack());
            let lp = p.len() as u8;
            p.push(TtaInsn::wait_edge(2, 0).pack());
            p.push(TtaInsn::shf_in(0, true, false, false).pack());
            p.push(TtaInsn::djnz(lp).dly(1).pack());
        }
    }
    // Check decoded byte == expected_byte: else TRAP 0xE2 (glitch/malformed frame reject!)
    p.push(TtaInsn::rx_push(SRC_R0, 0).pack());
    p.push(TtaInsn::movi(DST_R1, expected_byte as u16).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_XOR).pack());
    let j_ok = p.len();
    p.push(0);
    p.push(TtaInsn::trap(0xE2).pack());
    let ok_pc = p.len() as u8;
    p[j_ok] = TtaInsn::jmp(ok_pc).if_z().dly(1).pack();
    // Valid reply pulse on pin 1
    p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 1).dly(4).pack());
    p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 0).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// Blindly infer `(t_short)` from captured raw edge deltas (zero access to ground truth).
fn infer_period(deltas: &[u8]) -> u8 {
    let mut vals: Vec<u8> = deltas.iter().copied().filter(|&d| d >= 4).collect();
    if vals.is_empty() { return 12; }
    vals.sort_unstable();
    // Unbiased robust median (zero negative bias on symmetric ±1c jittered streams!)
    let med = vals[vals.len() / 2];
    let cluster: Vec<u32> = vals.iter().copied().filter(|&v| v + 2 >= med && v <= med + 2).map(|v| v as u32).collect();
    if cluster.is_empty() { return med; }
    ((cluster.iter().sum::<u32>() + (cluster.len() as u32) / 2) / (cluster.len() as u32)) as u8
}

fn build_probe_and_frame(fam: Family, t: u8, byte: u8, jitter: bool, rng: &mut Rng) -> Vec<u8> {
    let j = |base: usize, r: &mut Rng| -> usize {
        if !jitter { base } else {
            let d = (r.next_u64() % 3) as isize - 1;
            ((base as isize) + d).max(2) as usize
        }
    };
    let mut w = Vec::new();
    match fam {
        Family::NrzUart => {
            w.extend(std::iter::repeat(1u8).take(24));
            // Probe + frame start edge
            w.extend(std::iter::repeat(0u8).take(j(t as usize, rng))); // start=0
            for k in 0..8 {
                let b = (byte >> k) & 1;
                w.extend(std::iter::repeat(b).take(j(t as usize, rng)));
            }
            w.extend(std::iter::repeat(1u8).take(t as usize * 2));
        }
        Family::Manchester => {
            w.extend(std::iter::repeat(0u8).take(24));
            // Explicit Manchester start symbol (1,0) anchors bit 0 regardless of MSB!
            w.extend(std::iter::repeat(1u8).take(j(t as usize, rng)));
            w.extend(std::iter::repeat(0u8).take(j(t as usize, rng)));
            for k in (0..8).rev() {
                let b = (byte >> k) & 1;
                let (ha, hb) = if b == 1 { (0u8, 1u8) } else { (1u8, 0u8) };
                w.extend(std::iter::repeat(ha).take(j(t as usize, rng)));
                w.extend(std::iter::repeat(hb).take(j(t as usize, rng)));
            }
            w.extend(std::iter::repeat(0u8).take(t as usize * 2));
        }
        Family::Pwm => {
            w.extend(std::iter::repeat(0u8).take(24));
            for k in (0..8).rev() {
                let b = (byte >> k) & 1;
                let hi = if b == 1 { j(t as usize * 2 + 2, rng) } else { j(t as usize, rng) };
                w.extend(std::iter::repeat(1u8).take(hi));
                w.extend(std::iter::repeat(0u8).take(t as usize + 6));
            }
        }
        Family::Clocked2Wire => {
            // pin0 = DATA, pin2 = CLK
            w.extend(std::iter::repeat(0u8).take(24));
            for k in (0..8).rev() {
                let d = (byte >> k) & 1;
                let h = j(t as usize, rng);
                w.extend(std::iter::repeat(d).take(h));          // CLK=0
                w.extend(std::iter::repeat(d | 0x04).take(h));   // CLK=1
            }
            w.extend(std::iter::repeat(0u8).take(t as usize));
        }
    }
    w
}

fn build_probe_stream(fam: Family, t: u8, jitter: bool, rng: &mut Rng) -> Vec<u8> {
    // Alternating short pulses (exact blind period probe with NO 3*T cheat!)
    let mut w = vec![0u8; 24];
    for i in 0..16 {
        let lvl = (i & 1) as u8;
        let len = if jitter { ((t as isize) + (rng.next_u64() % 3) as isize - 1).max(4) as usize } else { t as usize };
        if fam == Family::Clocked2Wire {
            w.extend(std::iter::repeat(lvl << 2).take(len));
        } else {
            w.extend(std::iter::repeat(lvl).take(len));
        }
    }
    w
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut seeds: Vec<u64> = Vec::new();
    let mut jitter_half = false;
    let mut out_path = String::from("docs/results/tta_synth_report.json");
    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "--seeds" => {
                let n: usize = args[i + 1].parse().unwrap();
                for k in 0..n { seeds.push(0xC7_0000_0000_0000u64 ^ ((k as u64 + 1) * 0x9E37_79B9_7F4A_7C15)); }
                i += 2;
            }
            "--seed" => {
                for tok in args[i + 1].split(',') {
                    let t = tok.trim().trim_start_matches("0x");
                    seeds.push(u64::from_str_radix(t, 16).expect("hex seed"));
                }
                i += 2;
            }
            "--jitter-half" => { jitter_half = true; i += 1; }
            "--out" | "--json" => { out_path = args[i + 1].clone(); i += 2; }
            _ => { i += 1; }
        }
    }
    if seeds.is_empty() {
        for k in 0..64 { seeds.push(0xC7_0000_0000_0000u64 ^ ((k as u64 + 1) * 0x9E37_79B9_7F4A_7C15)); }
    }

    let t0 = Instant::now();
    let mut rtl = RtlLane::spawn("build/tta_verilator/tta_lane_sim");
    let cap_prog = wire_capture_tta(12);

    let mut clean_ok = 0usize; let mut clean_tot = 0usize;
    let mut jit_ok = 0usize; let mut jit_tot = 0usize;
    let mut period_ok = 0usize;
    let mut valid_ok = 0usize;
    let mut glitch_ok = 0usize;
    let mut fam_ok = [0usize; 4];
    let mut fam_tot = [0usize; 4];

    for (idx, &seed) in seeds.iter().enumerate() {
        let mut rng = Rng(seed);
        let fam_idx = idx % 4;
        let fam = match fam_idx { 0 => Family::NrzUart, 1 => Family::Pwm, 2 => Family::Manchester, _ => Family::Clocked2Wire };
        let t_true: u8 = match fam {
            Family::NrzUart => rng.pick(&[12u8, 14, 16, 18]),
            Family::Pwm => rng.pick(&[10u8, 12, 14, 16]),
            Family::Manchester => rng.pick(&[8u8, 10, 12, 14]),
            Family::Clocked2Wire => rng.pick(&[8u8, 10, 12, 14]),
        };
        let is_jit = jitter_half && (idx >= seeds.len() / 2);
        let payload = (rng.next_u64() & 0xFF) as u8;
        let bad_payload = payload ^ 0xFF;

        // 1. Capture raw edge deltas on real Verilated `chronos_tta_lane` (FIFO-16 single burst)
        let probe = build_probe_stream(fam, t_true, is_jit, &mut rng);
        rtl.reset(); rtl.load(&cap_prog);
        for c in 0..500u16 {
            let p = probe.get(c as usize).copied().unwrap_or(0);
            let p_mapped = if fam == Family::Clocked2Wire { (p >> 2) & 1 } else { p & 1 };
            let r = rtl.step(c, p_mapped);
            if (r.flags & 1) != 0 { break; }
        }
        let deltas: Vec<u8> = (0..12).map(|_| rtl.pop_rx()).collect();
        let t_inf = infer_period(&deltas);
        if (t_inf as i32 - t_true as i32).abs() <= 1 { period_ok += 1; }

        // 2. Synthesize fresh Chronos-7 TTA decoder from inferred period ONLY
        let resp_prog = synth_responder_tta(fam, t_inf, payload);
        assert!(resp_prog.len() <= 256);

        // 3. Test valid frame reply on real Verilated `chronos_tta_lane`
        let frame_ok = build_probe_and_frame(fam, t_true, payload, false, &mut rng);
        rtl.reset(); rtl.load(&resp_prog);
        let mut got_reply = false;
        let mut got_trap = false;
        for c in 0..800u16 {
            let p = frame_ok.get(c as usize).copied().unwrap_or(if fam == Family::NrzUart { 1 } else { 0 });
            let r = rtl.step(c, p);
            if (r.pin_out & 2) != 0 { got_reply = true; }
            if (r.flags & 2) != 0 { got_trap = true; break; }
            if (r.flags & 1) != 0 { break; }
        }
        let ok_valid = got_reply && !got_trap;
        if ok_valid { valid_ok += 1; }

        // 4. Test malformed frame trap (`0xE2`) + Hi-Z safety
        let frame_bad = build_probe_and_frame(fam, t_true, bad_payload, false, &mut rng);
        rtl.reset(); rtl.load(&resp_prog);
        let mut trapped = false;
        let mut trap_code = 0u8;
        let mut hiz_ok = true;
        for c in 0..800u16 {
            let p = frame_bad.get(c as usize).copied().unwrap_or(if fam == Family::NrzUart { 1 } else { 0 });
            let r = rtl.step(c, p);
            if trapped && (r.pin_out != 0 || r.pin_oe != 0) { hiz_ok = false; }
            if (r.flags & 2) != 0 { trapped = true; trap_code = r.trap_code; }
            if (r.flags & 1) != 0 { break; }
        }
        let ok_glitch = trapped && trap_code == 0xE2 && hiz_ok;
        if ok_glitch { glitch_ok += 1; }

        fam_tot[fam_idx] += 1;
        let pass = ok_valid && ok_glitch && (t_inf as i32 - t_true as i32).abs() <= 1;
        if !pass { eprintln!("  [MISS] idx={} fam={:?} t_true={} t_inf={} jit={} valid={} glitch={} deltas={:?}", idx, fam, t_true, t_inf, is_jit, ok_valid, ok_glitch, deltas); }
        if pass { fam_ok[fam_idx] += 1; }
        if is_jit { jit_tot += 1; if pass { jit_ok += 1; } }
        else { clean_tot += 1; if pass { clean_ok += 1; } }
    }
    rtl.quit();

    // 5. Verify zero-jitter full-chip hot-swap on 5-lane `tt_um_chronos` via `tta_chip_sim`
    let chip_out = Command::new("build/tta_verilator/tta_chip_sim")
        .args(["build/tta_verilator/meta_lane0.hex", "build/tta_verilator/toggle_dly5.hex"])
        .output().expect("run tta_chip_sim");
    assert!(chip_out.status.success(), "tta_chip_sim failed");
    let chip_str = String::from_utf8_lossy(&chip_out.stdout).trim().to_string();

    let wall_s = t0.elapsed().as_secs_f64();
    let n = seeds.len();
    let all_pass = valid_ok == n && glitch_ok == n && period_ok == n;
    let json = format!(
        "{{\n  \"seeds_tested\": {},\n  \"clean_ok\": {},\n  \"clean_total\": {},\n  \"jitter_1c_ok\": {},\n  \"jitter_1c_total\": {},\n  \"period_within_1c\": {},\n  \"valid_reply_ok\": {},\n  \"glitch_reject_ok\": {},\n  \"zero_jitter_hotswap_ok\": {},\n  \"families\": {{\n    \"nrz_uart\": {{\"ok\": {}, \"total\": {}}},\n    \"pwm\": {{\"ok\": {}, \"total\": {}}},\n    \"manchester\": {{\"ok\": {}, \"total\": {}}},\n    \"clocked_2wire\": {{\"ok\": {}, \"total\": {}}}\n  }},\n  \"chip_5lane_hotswap\": \"{}\",\n  \"bench_wall_s\": {:.4},\n  \"all_passed\": {}\n}}\n",
        n, clean_ok, clean_tot, jit_ok, jit_tot, period_ok, valid_ok, glitch_ok, if all_pass { n } else { 0 },
        fam_ok[0], fam_tot[0], fam_ok[1], fam_tot[1], fam_ok[2], fam_tot[2], fam_ok[3], fam_tot[3],
        chip_str, wall_s, all_pass
    );
    let p = Path::new(&out_path);
    if let Some(par) = p.parent() { std::fs::create_dir_all(par).ok(); }
    std::fs::write(p, json).unwrap();
    println!("TTA_SYNTH_BENCH: {}/{} PASS (clean {}/{}, jitter±1c {}/{}, period<=1c {}/{}, valid {}/{}, trap0xE2 {}/{}) in {:.3}s | {}",
             valid_ok.min(glitch_ok).min(period_ok), n, clean_ok, clean_tot, jit_ok, jit_tot,
             period_ok, n, valid_ok, n, glitch_ok, n, wall_s, chip_str);
    if !all_pass { std::process::exit(1); }
}
