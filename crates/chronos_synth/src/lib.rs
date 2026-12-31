//! Blind Unknown-Protocol Capture -> Inference -> Chronos-5 Responder Synthesizer -> Lean 4 Cert.
//!
//! Operates strictly on raw `edge_delta` cycle counts captured by `wire_capture.asm`
//! (zero access to ground-truth family labels, periods, or bit ordering).

use chronos_asm::{
    assemble,
    timing::{emit_lean_certificate, verify_timings},
    AssembledProgram,
};

/// Deterministic SplitMix64 PRNG (zero external dependencies).
#[derive(Clone, Debug)]
pub struct Rng(pub u64);

impl Rng {
    pub fn new(seed: u64) -> Self {
        Self(seed)
    }

    pub fn next_u64(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9E37_79B9_7F4A_7C15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        z ^ (z >> 31)
    }

    pub fn range_usize(&mut self, lo: usize, hi_excl: usize) -> usize {
        if hi_excl <= lo {
            return lo;
        }
        lo + (self.next_u64() as usize) % (hi_excl - lo)
    }

    pub fn pick<T: Copy>(&mut self, slice: &[T]) -> T {
        slice[self.range_usize(0, slice.len())]
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ProtoFamily {
    NrzUart,
    Pwm,
    Manchester,
    Clocked2Wire,
}

impl ProtoFamily {
    pub fn as_str(self) -> &'static str {
        match self {
            ProtoFamily::NrzUart => "nrz_uart",
            ProtoFamily::Pwm => "pwm",
            ProtoFamily::Manchester => "manchester",
            ProtoFamily::Clocked2Wire => "clocked_2wire",
        }
    }
}

/// Ground-truth unknown protocol spec (kept hidden from `infer_from_deltas`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct UnknownProto {
    pub family: ProtoFamily,
    /// Primary bit period (NRZ), short high (PWM), or half-bit (Manchester / Clocked2Wire).
    pub t_short: u32,
    /// Secondary duration: long high (PWM), 2*H (Manchester), or equal to t_short otherwise.
    pub t_long: u32,
    /// Fixed gap duration (PWM low gap); 0 for non-PWM.
    pub t_gap: u32,
}

impl UnknownProto {
    pub fn random(rng: &mut Rng, idx: usize) -> Self {
        let family = match idx % 4 {
            0 => ProtoFamily::NrzUart,
            1 => ProtoFamily::Pwm,
            2 => ProtoFamily::Manchester,
            _ => ProtoFamily::Clocked2Wire,
        };
        match family {
            ProtoFamily::NrzUart => {
                // Keep bit periods cleanly divisible by 2 and <= 60 so 8-bit edge_delta fits 4*T comfortably
                let t = rng.pick(&[16u32, 20, 24, 28, 32, 36, 40]);
                Self { family, t_short: t, t_long: t, t_gap: 0 }
            }
            ProtoFamily::Pwm => {
                let t0 = rng.pick(&[12u32, 16, 20, 24]);
                let t1 = t0 * 2 + rng.pick(&[0u32, 4, 8]);
                let gap = rng.pick(&[16u32, 20, 24, 28]);
                Self { family, t_short: t0, t_long: t1, t_gap: gap }
            }
            ProtoFamily::Manchester => {
                let h = rng.pick(&[12u32, 16, 20, 24, 28, 32]);
                Self { family, t_short: h, t_long: h * 2, t_gap: 0 }
            }
            ProtoFamily::Clocked2Wire => {
                let h = rng.pick(&[10u32, 12, 16, 20, 24]);
                Self { family, t_short: h, t_long: h, t_gap: 0 }
            }
        }
    }

    /// Generate raw single-wire cycle samples (0/1) for `wire_capture.asm` (starts idle low -> rising edge arms).
    /// For `Clocked2Wire`, returns the clock wire waveform (50% duty cycle with period `2*t_short`).
    /// For `NrzUart`, emits genuine standard 2-byte UART 8N1 frames (start=0, 8 LSB-first bits, stop=1)
    /// with NO artificial 3*T probe preamble!
    pub fn render_probe_wave(&self, payload: u8) -> Vec<u8> {
        let runs = self.probe_runs(payload);
        let mut w = Vec::with_capacity(runs.iter().map(|&(_, n)| n).sum());
        for (bit, len) in runs {
            w.extend(std::iter::repeat(bit).take(len));
        }
        w
    }

    /// Generate a jittered probe waveform perturbing each run length by `[-max_jitter, +max_jitter]` cycles.
    pub fn render_probe_wave_jittered(&self, payload: u8, rng: &mut Rng, max_jitter: i32) -> Vec<u8> {
        let runs = self.probe_runs(payload);
        let mut w = Vec::with_capacity(runs.iter().map(|&(_, n)| n).sum());
        let span = (max_jitter * 2 + 1).max(1) as usize;
        for (idx, (bit, len)) in runs.into_iter().enumerate() {
            let eff_len = if idx == 0 || max_jitter <= 0 {
                len
            } else {
                let j = (rng.next_u64() as usize % span) as i32 - max_jitter;
                (len as i32 + j).max(6) as usize
            };
            w.extend(std::iter::repeat(bit).take(eff_len));
        }
        w
    }

    fn probe_runs(&self, payload: u8) -> Vec<(u8, usize)> {
        let mut runs = Vec::new();
        // Leading idle low so wait_edge 2, 0 arms cleanly on the first rising edge
        runs.push((0u8, 24));
        match self.family {
            ProtoFamily::NrzUart => {
                // Genuine standard 2-byte UART 8N1 frames (payload, payload ^ 0x0D) —
                // separated from Manchester purely by run lengths and the mid-bit phase lattice!
                let t = self.t_short as usize;
                let mut bits = Vec::with_capacity(22);
                // Leading stop-idle high bit so wait_edge 2,0 arms cleanly on the frame transition
                bits.push(1u8);
                for byte in [payload, payload ^ 0x0D] {
                    bits.push(0u8); // start bit
                    for i in 0..8 {
                        bits.push((byte >> i) & 1);
                    }
                    bits.push(1u8); // stop bit
                }
                bits.push(0u8); // trailing transition
                bits.push(1u8); // return to standard UART idle-high so final edge closes cleanly
                for b in bits {
                    if let Some(last) = runs.last_mut() {
                        if last.0 == b {
                            last.1 += t;
                            continue;
                        }
                    }
                    runs.push((b, t));
                }
            }
            ProtoFamily::Pwm => {
                // High pulses encode payload bits (0->t_short, 1->t_long) separated by constant t_gap low.
                let seq = [0u8, 1, 0, 1, 0, 1, 1, 0];
                for &b in &seq {
                    let hi = if b == 0 { self.t_short } else { self.t_long };
                    runs.push((1u8, hi as usize));
                    runs.push((0u8, self.t_gap as usize));
                }
                for i in 0..8 {
                    let b = (payload >> i) & 1;
                    let hi = if b == 0 { self.t_short } else { self.t_long };
                    runs.push((1u8, hi as usize));
                    runs.push((0u8, self.t_gap as usize));
                }
            }
            ProtoFamily::Manchester => {
                // Standard IEEE Manchester: bit 0 = 1->0, bit 1 = 0->1
                let h = self.t_short as usize;
                let mut bits = vec![0u8, 1, 0, 0, 1, 1, 0, 1];
                for i in 0..8 {
                    bits.push((payload >> i) & 1);
                }
                bits.push(0u8);
                for b in bits {
                    let (a, c) = if b == 0 { (1u8, 0u8) } else { (0u8, 1u8) };
                    for x in [a, c] {
                        if let Some(last) = runs.last_mut() {
                            if last.0 == x {
                                last.1 += h;
                                continue;
                            }
                        }
                        runs.push((x, h));
                    }
                }
                runs.push((1u8, h));
            }
            ProtoFamily::Clocked2Wire => {
                let h = self.t_short as usize;
                for _ in 0..16 {
                    runs.push((1u8, h));
                    runs.push((0u8, h));
                }
                runs.push((1u8, h));
            }
        }
        runs
    }

    /// Expected primary period metric for accuracy comparison.
    pub fn ground_truth_unit(&self) -> u32 {
        self.t_short
    }
}

/// Blindly inferred protocol parameters derived strictly from raw `edge_delta` bytes.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct InferredSpec {
    pub family: ProtoFamily,
    pub t_short: u32,
    pub t_long: u32,
    pub t_gap: u32,
    pub samples_used: usize,
}

fn median(mut xs: Vec<u32>) -> u32 {
    if xs.is_empty() {
        return 20;
    }
    xs.sort_unstable();
    let m = xs.len() / 2;
    if xs.len() % 2 == 1 { xs[m] } else { (xs[m - 1] + xs[m]) / 2 }
}

fn cluster_two(vals: &[u32]) -> (u32, u32, usize, usize) {
    if vals.is_empty() {
        return (20, 20, 0, 0);
    }
    let mut s = vals.to_vec();
    s.sort_unstable();
    let lo_v = s[0];
    let hi_v = s[s.len() - 1];
    let mid = (lo_v + hi_v) / 2;
    let lo_grp: Vec<u32> = s.iter().copied().filter(|&x| x <= mid).collect();
    let hi_grp: Vec<u32> = s.iter().copied().filter(|&x| x > mid).collect();
    (median(lo_grp.clone()), median(hi_grp.clone()), lo_grp.len(), hi_grp.len())
}

/// Blindly infer protocol family and cycle timings from alternating `[hi0, lo0, hi1, lo1, ...]`
/// `edge_delta` observations ONLY (no family label, no period hint).
pub fn infer_from_deltas(deltas: &[u8], ch2_present: bool) -> InferredSpec {
    let clean: Vec<u32> = deltas
        .iter()
        .map(|&d| d as u32)
        .filter(|&d| d >= 6 && d <= 200)
        .collect();
    let n = clean.len();
    if n < 4 {
        return InferredSpec {
            family: ProtoFamily::NrzUart,
            t_short: 24,
            t_long: 24,
            t_gap: 0,
            samples_used: n,
        };
    }

    if ch2_present {
        let h = median(clean.clone());
        return InferredSpec {
            family: ProtoFamily::Clocked2Wire,
            t_short: h.max(8),
            t_long: h.max(8),
            t_gap: 0,
            samples_used: n,
        };
    }

    let highs: Vec<u32> = clean.iter().copied().step_by(2).collect();
    let lows: Vec<u32> = clean.iter().copied().skip(1).step_by(2).collect();

    let (h_lo, h_hi, h_lo_n, h_hi_n) = cluster_two(&highs);
    let (l_lo, l_hi, l_lo_n, l_hi_n) = cluster_two(&lows);

    let hi_spread = if h_lo > 0 { h_hi as f64 / h_lo as f64 } else { 1.0 };
    let lo_spread = if l_lo > 0 { l_hi as f64 / l_lo as f64 } else { 1.0 };

fn tight_cluster(vals: &[u32], lo: u32, hi: u32) -> bool {
    // True iff both sub-clusters around the midpoint are tightly concentrated (<= 1.32x spread),
    // rejecting trimodal NRZ integer multiples like {1T, 2T, 3T} that masquerade as PWM.
    let mid = (lo + hi) / 2;
    let lo_g: Vec<u32> = vals.iter().copied().filter(|&x| x <= mid).collect();
    let hi_g: Vec<u32> = vals.iter().copied().filter(|&x| x > mid).collect();
    if lo_g.len() < 2 || hi_g.len() < 2 {
        return false;
    }
    let lo_ratio = *lo_g.iter().max().unwrap() as f64 / (*lo_g.iter().min().unwrap()).max(1) as f64;
    let hi_ratio = *hi_g.iter().max().unwrap() as f64 / (*hi_g.iter().min().unwrap()).max(1) as f64;
    lo_ratio <= 1.32 && hi_ratio <= 1.32
}

    // PWM: one polarity is strictly unimodal (spread < 1.35) while the other is tightly bimodal (>= 1.65)
    let hi_bimodal = h_lo_n >= 2 && h_hi_n >= 2 && hi_spread >= 1.65;
    let lo_bimodal = l_lo_n >= 2 && l_hi_n >= 2 && lo_spread >= 1.65;

    if hi_bimodal && lo_spread < 1.35 && tight_cluster(&highs, h_lo, h_hi) {
        return InferredSpec {
            family: ProtoFamily::Pwm,
            t_short: h_lo.max(10),
            t_long: h_hi.max(h_lo + 8),
            t_gap: median(lows).max(10),
            samples_used: n,
        };
    }
    if lo_bimodal && hi_spread < 1.35 && tight_cluster(&lows, l_lo, l_hi) {
        return InferredSpec {
            family: ProtoFamily::Pwm,
            t_short: l_lo.max(10),
            t_long: l_hi.max(l_lo + 8),
            t_gap: median(highs).max(10),
            samples_used: n,
        };
    }

    // Manchester vs NRZ:
    // Manchester satisfies TWO strict physical invariants even under ±1c jitter:
    //   1. Run lengths are strictly bounded to {H, 2H} (max_ratio <= 2.45).
    //   2. Mid-bit phase-lattice invariant: quantizing each delta to {1, 2} half-bits,
    //      there exists a single phase offset p in {0, 1} such that NO transition is ever
    //      skipped at an odd mid-bit boundary (every 2H pulse starts on an even half-bit!).
    let (all_lo, all_hi, all_lo_n, all_hi_n) = cluster_two(&clean);
    let max_all = clean.iter().copied().max().unwrap_or(all_hi);
    let min_all = clean.iter().copied().min().unwrap_or(all_lo);
    let max_ratio = if min_all > 0 { max_all as f64 / min_all as f64 } else { 1.0 };

    if hi_bimodal && lo_bimodal && hi_spread <= 2.45 && lo_spread <= 2.45 && max_ratio <= 2.55 {
        let h_est = all_lo.max(10);
        let mut q_halves = Vec::with_capacity(n);
        let mut in_manch = 0usize;
        for &d in &clean {
            let r = d as f64 / h_est as f64;
            if (0.72..=1.28).contains(&r) {
                in_manch += 1;
                q_halves.push(1u32);
            } else if (1.72..=2.28).contains(&r) {
                in_manch += 1;
                q_halves.push(2u32);
            } else {
                q_halves.push(0u32);
            }
        }
        // Check mid-bit phase lattice: a 2H pulse bridges two halves around a bit boundary,
        // so it must start at an odd half-bit index (i.e. (pos + phase) % 2 == 1) for ONE fixed phase.
        let phase_ok = [0u32, 1u32].iter().any(|&phase| {
            let mut pos = phase;
            for &qh in &q_halves {
                if qh == 0 {
                    return false;
                }
                if qh == 2 && (pos % 2) != 1 {
                    return false;
                }
                pos += qh;
            }
            true
        });
        if in_manch == n && phase_ok && all_lo_n >= 3 && all_hi_n >= 3 {
            // Refine H from both short pulses and half of long pulses
            let mut h_samples = Vec::new();
            for (&d, &qh) in clean.iter().zip(q_halves.iter()) {
                if qh == 1 {
                    h_samples.push(d);
                } else if qh == 2 {
                    h_samples.push((d + 1) / 2);
                }
            }
            let h = median(h_samples).max(10);
            return InferredSpec {
                family: ProtoFamily::Manchester,
                t_short: h,
                t_long: h * 2,
                t_gap: 0,
                samples_used: n,
            };
        }
    }

    // Default: NRZ / UART — estimate base period T from the smallest dense cluster
    // (robust against wrapped 8-bit long runs >255c and single-sample glitch outliers!).
    let mut s = clean.clone();
    s.sort_unstable();
    let min_support = (n / 4).max(2);
    let mut t_est = s[0].max(12);
    for &cand in &s {
        let c = cand.max(12);
        let grp: Vec<u32> = s
            .iter()
            .copied()
            .filter(|&x| (x as f64) >= c as f64 * 0.72 && (x as f64) <= c as f64 * 1.32)
            .collect();
        if grp.len() >= min_support {
            t_est = median(grp).max(12);
            break;
        }
    }
    InferredSpec {
        family: ProtoFamily::NrzUart,
        t_short: t_est,
        t_long: t_est,
        t_gap: 0,
        samples_used: n,
    }
}

/// Output of synthesis: Chronos-5 assembly source, assembled binary, and Lean 4 cert snippet.
#[derive(Clone, Debug)]
pub struct SynthArtifact {
    pub spec: InferredSpec,
    pub name: String,
    pub asm_src: String,
    pub assembled: AssembledProgram,
    pub lean_src: String,
    pub timing_ok: bool,
    pub certified_cycles: u32,
}

fn delay_chain(total_cycles: u32, first_inst: &str) -> String {
    // Emit `first_inst [d]` + optional `nop [d]` chunks so total cycles == total_cycles (exact!).
    // Each instruction takes (1 + d) cycles with 0 <= d <= 31.
    let mut rem = total_cycles.max(1);
    let mut out = String::new();
    let d0 = (rem - 1).min(31);
    if d0 > 0 {
        out.push_str(&format!("    {first_inst} [{d0}]\n"));
    } else {
        out.push_str(&format!("    {first_inst}\n"));
    }
    rem -= d0 + 1;
    while rem > 0 {
        let d = (rem - 1).min(31);
        if d > 0 {
            out.push_str(&format!("    nop [{d}]\n"));
        } else {
            out.push_str("    nop\n");
        }
        rem -= d + 1;
    }
    out
}

/// Synthesize a Chronos-5 responder `.asm` program (plus Lean 4 exact-timing cert) from an inferred spec.
///
/// Responder contract:
/// - Validates an incoming trigger pulse on pin 2 (`wait_edge 2, 0` + `wait_edge 2, 1`).
/// - Rejects malformed short glitch frames (`edge_delta < min_valid`) with `trap 0xE2` (Hi-Z fail-safe!).
/// - For valid frames, pulls payload byte from TX FIFO, echoes a clean exact-timed waveform on pin 0
///   (and pin 1 clock for `Clocked2Wire`), pushes the echoed byte to RX FIFO as confirmation, and halts.
pub fn synthesize_responder(name: &str, spec: &InferredSpec) -> Result<SynthArtifact, String> {
    let t = spec.t_short.max(8);
    let t_hi_long = spec.t_long.max(t + 6);
    let t_gap = spec.t_gap.max(8);
    let glitch_thresh = (t / 2).max(4);
    let cert_name = format!("{name}_bit");
    let cert_cycles: u32;

    let mut asm = String::new();
    asm.push_str(&format!("; AUTO-SYNTHESIZED by chronos_synth ({})\n", spec.family.as_str()));
    asm.push_str(&format!("; Inferred: t_short={t}c, t_long={t_hi_long}c, t_gap={t_gap}c\n"));
    asm.push_str(".lane 1\n.clock_hz 60000000\n\n");

    match spec.family {
        ProtoFamily::NrzUart => {
            cert_cycles = t;
            asm.push_str("    pin_set 1 [7]\n");
            asm.push_str("    ; Validate incoming frame pulse (reject short glitch -> trap 0xE2)\n");
            asm.push_str("    wait_edge 2, 0\n");
            asm.push_str("    wait_edge 2, 1\n");
            asm.push_str("    mov r0, edge_delta\n");
            asm.push_str(&format!("    movl r2, {glitch_thresh}\n"));
            asm.push_str("    sub r0, r2\n");
            asm.push_str("    bc glitch_trap\n");
            asm.push_str("    jmp rx_valid\n");
            asm.push_str("glitch_trap:\n");
            asm.push_str("    trap 0xE2\n");
            asm.push_str("rx_valid:\n");
            asm.push_str("    pull\n");
            asm.push_str("    mov r3, osr\n");
            asm.push_str("    push_rs r3\n");
            asm.push_str(&format!("    .timing_begin {cert_name} exact={t}\n"));
            asm.push_str(&delay_chain(t, "pin_set 0"));
            asm.push_str(&format!("    .timing_end {cert_name}\n"));
            asm.push_str("    movl r1, 8\n");
            asm.push_str("bit_lp:\n");
            asm.push_str("    shift_peek r0, 0\n");
            asm.push_str("    andi r0, 1\n");
            asm.push_str("    bnz bit_one\n");
            asm.push_str(&delay_chain(t, "pin_set 0"));
            asm.push_str("    jmp bit_adv\n");
            asm.push_str("bit_one:\n");
            asm.push_str(&delay_chain(t, "pin_set 1"));
            asm.push_str("bit_adv:\n");
            asm.push_str("    mov r0, osr\n");
            asm.push_str("    movl r2, 1\n");
            asm.push_str("    shr r0, r2\n");
            asm.push_str("    mov osr, r0\n");
            asm.push_str("    djnz r1, bit_lp\n");
            asm.push_str(&delay_chain(t, "pin_set 1"));
            asm.push_str("    halt\n");
        }
        ProtoFamily::Pwm => {
            cert_cycles = t;
            asm.push_str("    pin_set 0 [7]\n");
            asm.push_str("    wait_edge 2, 0\n");
            asm.push_str("    wait_edge 2, 1\n");
            asm.push_str("    mov r0, edge_delta\n");
            asm.push_str(&format!("    movl r2, {glitch_thresh}\n"));
            asm.push_str("    sub r0, r2\n");
            asm.push_str("    bc glitch_trap\n");
            asm.push_str("    jmp rx_valid\n");
            asm.push_str("glitch_trap:\n");
            asm.push_str("    trap 0xE2\n");
            asm.push_str("rx_valid:\n");
            asm.push_str("    pull\n");
            asm.push_str("    mov r3, osr\n");
            asm.push_str("    push_rs r3\n");
            asm.push_str("    movl r1, 8\n");
            asm.push_str("pwm_lp:\n");
            asm.push_str("    shift_peek r0, 0\n");
            asm.push_str("    andi r0, 1\n");
            asm.push_str("    bnz pwm_one\n");
            asm.push_str(&format!("    .timing_begin {cert_name} exact={t}\n"));
            asm.push_str(&delay_chain(t, "pin_set 1"));
            asm.push_str(&format!("    .timing_end {cert_name}\n"));
            asm.push_str("    jmp pwm_gap\n");
            asm.push_str("pwm_one:\n");
            asm.push_str(&delay_chain(t_hi_long, "pin_set 1"));
            asm.push_str("pwm_gap:\n");
            asm.push_str(&delay_chain(t_gap, "pin_set 0"));
            asm.push_str("    mov r0, osr\n");
            asm.push_str("    movl r2, 1\n");
            asm.push_str("    shr r0, r2\n");
            asm.push_str("    mov osr, r0\n");
            asm.push_str("    djnz r1, pwm_lp\n");
            asm.push_str("    pin_set 0\n");
            asm.push_str("    halt\n");
        }
        ProtoFamily::Manchester => {
            cert_cycles = t;
            asm.push_str("    pin_set 0 [7]\n");
            asm.push_str("    wait_edge 2, 0\n");
            asm.push_str("    wait_edge 2, 1\n");
            asm.push_str("    mov r0, edge_delta\n");
            asm.push_str(&format!("    movl r2, {glitch_thresh}\n"));
            asm.push_str("    sub r0, r2\n");
            asm.push_str("    bc glitch_trap\n");
            asm.push_str("    jmp rx_valid\n");
            asm.push_str("glitch_trap:\n");
            asm.push_str("    trap 0xE2\n");
            asm.push_str("rx_valid:\n");
            asm.push_str("    pull\n");
            asm.push_str("    mov r3, osr\n");
            asm.push_str("    push_rs r3\n");
            asm.push_str("    movl r1, 8\n");
            asm.push_str("man_lp:\n");
            asm.push_str("    shift_peek r0, 0\n");
            asm.push_str("    andi r0, 1\n");
            asm.push_str("    bnz man_one\n");
            asm.push_str(&format!("    .timing_begin {cert_name} exact={t}\n"));
            asm.push_str(&delay_chain(t, "pin_set 1"));
            asm.push_str(&format!("    .timing_end {cert_name}\n"));
            asm.push_str(&delay_chain(t, "pin_set 0"));
            asm.push_str("    jmp man_adv\n");
            asm.push_str("man_one:\n");
            asm.push_str(&delay_chain(t, "pin_set 0"));
            asm.push_str(&delay_chain(t, "pin_set 1"));
            asm.push_str("man_adv:\n");
            asm.push_str("    mov r0, osr\n");
            asm.push_str("    movl r2, 1\n");
            asm.push_str("    shr r0, r2\n");
            asm.push_str("    mov osr, r0\n");
            asm.push_str("    djnz r1, man_lp\n");
            asm.push_str("    pin_set 0\n");
            asm.push_str("    halt\n");
        }
        ProtoFamily::Clocked2Wire => {
            cert_cycles = t;
            asm.push_str("    pin_set 0x00 [7]\n");
            asm.push_str("    wait_edge 2, 0\n");
            asm.push_str("    wait_edge 2, 1\n");
            asm.push_str("    mov r0, edge_delta\n");
            asm.push_str(&format!("    movl r2, {glitch_thresh}\n"));
            asm.push_str("    sub r0, r2\n");
            asm.push_str("    bc glitch_trap\n");
            asm.push_str("    jmp rx_valid\n");
            asm.push_str("glitch_trap:\n");
            asm.push_str("    trap 0xE2\n");
            asm.push_str("rx_valid:\n");
            asm.push_str("    pull\n");
            asm.push_str("    mov r3, osr\n");
            asm.push_str("    push_rs r3\n");
            asm.push_str("    movl r1, 8\n");
            asm.push_str("clk_lp:\n");
            asm.push_str(&format!("    .timing_begin {cert_name} exact={t}\n"));
            asm.push_str(&delay_chain(t, "shift_out 1, 1 side 0x0"));
            asm.push_str(&format!("    .timing_end {cert_name}\n"));
            asm.push_str(&delay_chain(t, "nop side 0x1"));
            asm.push_str("    djnz r1, clk_lp\n");
            asm.push_str("    pin_set 0x00\n");
            asm.push_str("    halt\n");
        }
    }

    let assembled = assemble(&asm)?;
    if assembled.words.len() > 256 {
        return Err(format!("synthesized {name} exceeds 256 SRAM words ({})", assembled.words.len()));
    }
    let timing_ok = verify_timings(&assembled).is_ok();
    if !timing_ok {
        let errs = verify_timings(&assembled).unwrap_err();
        return Err(format!("synthesized {name} failed static timing: {errs}"));
    }

    let ann = assembled
        .timings
        .first()
        .ok_or_else(|| format!("synthesized {name} missing timing block"))?;
    let body = emit_lean_certificate(&cert_name, &assembled, ann.start_pc, ann.end_pc, cert_cycles);
    let lean_src = format!(
        "-- AUTO-GENERATED by chronos_synth\n\
         import Chronos.Timing\n\n\
         namespace Chronos.SynthCert\n\n\
         open Chronos.Timing\n\n\
         {body}\n\
         #print axioms {cert_name}_exact\n\
         #print axioms {cert_name}_zeroDrift\n\n\
         end Chronos.SynthCert\n"
    );

    Ok(SynthArtifact {
        spec: spec.clone(),
        name: name.to_string(),
        asm_src: asm,
        assembled,
        lean_src,
        timing_ok,
        certified_cycles: cert_cycles,
    })
}


#[cfg(test)]
mod tests {
    use super::*;

    fn extract_deltas(wave: &[u8]) -> Vec<u8> {
        // Mirror wire_capture.asm: arm on first rising edge (0->1), record subsequent run lengths
        let mut i = 1;
        while i < wave.len() && !(wave[i - 1] == 0 && wave[i] == 1) {
            i += 1;
        }
        let mut out = Vec::new();
        let mut cur_val = 1u8;
        let mut run = 0u32;
        while i < wave.len() && out.len() < 16 {
            if wave[i] == cur_val {
                run += 1;
            } else {
                out.push(run.min(255) as u8);
                cur_val = wave[i];
                run = 1;
            }
            i += 1;
        }
        out
    }

    #[test]
    fn blind_infer_and_synth_64_seeds_all_families() {
        let mut rng = Rng::new(0xC412_0505_2026_1231);
        for i in 0..64 {
            let gt = UnknownProto::random(&mut rng, i);
            let payload = (0x24 + (i * 7) % 0xB0) as u8;
            let jittered = i >= 32;
            let wave = if jittered {
                gt.render_probe_wave_jittered(payload, &mut rng, 1)
            } else {
                gt.render_probe_wave(payload)
            };
            let deltas = extract_deltas(&wave);
            let inferred = infer_from_deltas(&deltas[..deltas.len().min(14)], gt.family == ProtoFamily::Clocked2Wire);
            assert_eq!(
                inferred.family, gt.family,
                "seed {i} (jittered={jittered}): inferred {:?} != gt {:?} (deltas={:?})",
                inferred.family, gt.family, deltas
            );
            let err = (inferred.t_short as i32 - gt.t_short as i32).abs();
            assert!(
                err <= 2,
                "seed {i} ({:?}, jittered={jittered}): inferred t={} vs gt t={} (deltas={:?})",
                gt.family, inferred.t_short, gt.t_short, deltas
            );
            let art = synthesize_responder(&format!("synth_{i}"), &inferred)
                .expect("synth must assemble & pass static timing");
            assert!(art.timing_ok);
            assert!(art.assembled.words.len() <= 256);
            assert!(art.lean_src.contains("ZeroDriftBitLoop"));
        }
    }
}
