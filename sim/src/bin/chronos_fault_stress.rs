//! 2,500-Case Planted-Fault & Protocol Perturbation Stress Suite on Frozen Chronos-5 Silicon.
//!
//! Categories (2,500 total cases):
//!   1. Open-drain bus contention / stuck-low stress (400 cases)
//!   2. Runt glitch rejection -> trap 0xE2 + Hi-Z disengage (400 cases)
//!   3. Clock drift tolerance sweep (-3.3%..+3.3%) on UART RX auto-baud (400 cases)
//!   4. Corrupted parity/CRC injection detection (400 cases)
//!   5. Mid-message Understudy failover across 8 kill points x 50 payloads (400 cases)
//!   6. Active bus firewall / interposer drop-vs-forward (250 cases)
//!   7. Live single-lane hot-swap under random SPI phase & payload stress (250 cases)

use chronos_asm::assemble;
use chronos_fw::assemble_fw;
use chronos_synth::{infer_from_deltas, synthesize_responder, ProtoFamily, Rng, UnknownProto};
use isa_spec::*;
use std::fs;
use std::path::PathBuf;
use std::time::Instant;

#[repr(C)]
#[derive(Clone, Copy, Debug)]
struct LaneSnapC {
    osr: u32, isr: u32, lfsr: u32,
    r0: u16, r1: u16, r2: u16, r3: u16,
    pc: u8, rlc_cnt: u8, rlc_hit: u8,
    pin_out: u8, pin_oe: u8, halted: u8, trapped: u8, trap_code: u8,
    tx_empty: u8, rx_empty: u8, host_rx_dout: u8,
    evt_set: u8, evt_clr: u8,
    xbar_out_valid: u8, xbar_out_dst: u8, xbar_out_data: u16, xbar_in_ack: u8,
}

enum LaneHandle {}
enum ChipHandle {}

#[repr(C)]
#[derive(Clone, Copy, Debug)]
struct ChipOut { uo_out: u8, uio_out: u8, uio_oe: u8 }

unsafe extern "C" {
    fn lane_new() -> *mut LaneHandle;
    fn lane_free(h: *mut LaneHandle);
    fn lane_reset(h: *mut LaneHandle, cycles: u32);
    fn lane_write_sram(h: *mut LaneHandle, addr: u8, word: u32);
    fn lane_step(
        h: *mut LaneHandle, run_en: u8, global_cyc: u16, pin_in: u8, evt_in: u8,
        xbar_in_valid: u8, xbar_in_data: u16, host_tx_we: u8, host_tx_din: u8, host_rx_re: u8,
    ) -> LaneSnapC;

    fn chip_new() -> *mut ChipHandle;
    fn chip_free(h: *mut ChipHandle);
    fn chip_reset(h: *mut ChipHandle, cycles: u32);
    fn chip_step(h: *mut ChipHandle, ui_in: u8, uio_in: u8) -> ChipOut;
}

struct LaneRig {
    h: *mut LaneHandle,
    gcyc: u16,
    od_mask: u8,
    od_vios: u64,
}

impl LaneRig {
    fn from_words(words: &[u32], tx: &[u8], od_mask: u8) -> Self {
        let h = unsafe { lane_new() };
        unsafe { lane_reset(h, 4) };
        for (i, &w) in words.iter().enumerate() {
            unsafe { lane_write_sram(h, i as u8, w) };
        }
        for &b in tx {
            unsafe { lane_step(h, 0, 0, 0, 0, 0, 0, 1, b, 0) };
        }
        Self { h, gcyc: 0, od_mask, od_vios: 0 }
    }
    fn step(&mut self, pin_in: u8, evt_in: u8) -> LaneSnapC {
        let s = unsafe { lane_step(self.h, 1, self.gcyc, pin_in, evt_in, 0, 0, 0, 0, 0) };
        if (self.od_mask & s.pin_out & s.pin_oe) != 0 {
            self.od_vios += 1;
        }
        self.gcyc = self.gcyc.wrapping_add(1);
        s
    }
    fn pop_rx(&mut self) -> Vec<u8> {
        let mut out = Vec::new();
        for _ in 0..16 {
            let s = unsafe { lane_step(self.h, 0, self.gcyc, 0, 0, 0, 0, 0, 0, 0) };
            if s.rx_empty != 0 { break; }
            out.push(s.host_rx_dout);
            unsafe { lane_step(self.h, 0, self.gcyc, 0, 0, 0, 0, 0, 0, 1) };
        }
        out
    }
}
impl Drop for LaneRig { fn drop(&mut self) { unsafe { lane_free(self.h) }; } }

struct ChipBfm { h: *mut ChipHandle, half_div: usize }
impl ChipBfm {
    fn new(half_div: usize) -> Self {
        let h = unsafe { chip_new() };
        unsafe { chip_reset(h, 6) };
        Self { h, half_div }
    }
    fn tick(&mut self, ui: u8) -> ChipOut { unsafe { chip_step(self.h, ui, 0) } }
    fn xfer_with_mon<F: FnMut(u8)>(&mut self, tx: u8, mon: &mut F) -> u8 {
        let mut rx = 0u8;
        for b in (0..8).rev() {
            let mosi = ((tx >> b) & 1) << 2;
            for _ in 0..self.half_div { let o = self.tick(mosi); mon(o.uo_out); }
            let mut o = ChipOut { uo_out: 0, uio_out: 0, uio_oe: 0 };
            for _ in 0..self.half_div { o = self.tick(mosi | 0x02); mon(o.uo_out); }
            rx = (rx << 1) | (o.uo_out & 1);
        }
        rx
    }
    fn write_sram<F: FnMut(u8)>(&mut self, lane: u8, words: &[u32], mon: &mut F) {
        for _ in 0..self.half_div { let o = self.tick(0x00); mon(o.uo_out); }
        self.xfer_with_mon(HOST_CMD_WRITE_SRAM, mon);
        self.xfer_with_mon(lane, mon);
        self.xfer_with_mon(0, mon);
        for &w in words {
            for s in 0..4 { self.xfer_with_mon(((w >> (s * 8)) & 0xFF) as u8, mon); }
        }
        for _ in 0..self.half_div { let o = self.tick(0x01); mon(o.uo_out); }
    }
    fn write_csr<F: FnMut(u8)>(&mut self, addr: u8, val: u8, mon: &mut F) {
        for _ in 0..self.half_div { let o = self.tick(0x00); mon(o.uo_out); }
        self.xfer_with_mon(HOST_CMD_WRITE_CSR, mon);
        self.xfer_with_mon(addr, mon);
        self.xfer_with_mon(val, mon);
        for _ in 0..self.half_div { let o = self.tick(0x01); mon(o.uo_out); }
    }
    fn push_tx<F: FnMut(u8)>(&mut self, lane: u8, bytes: &[u8], mon: &mut F) {
        for _ in 0..self.half_div { let o = self.tick(0x00); mon(o.uo_out); }
        self.xfer_with_mon(HOST_CMD_PUSH_TX_FIFO, mon);
        self.xfer_with_mon(lane, mon);
        for &b in bytes { self.xfer_with_mon(b, mon); }
        for _ in 0..self.half_div { let o = self.tick(0x01); mon(o.uo_out); }
    }
    fn pop_rx(&mut self, lane: u8) -> u8 {
        let mut dummy = |_| {};
        for _ in 0..self.half_div { self.tick(0x00); }
        self.xfer_with_mon(HOST_CMD_POP_RX_FIFO, &mut dummy);
        self.xfer_with_mon(lane, &mut dummy);
        let v = self.xfer_with_mon(0, &mut dummy);
        for _ in 0..self.half_div { self.tick(0x01); }
        v
    }
}
impl Drop for ChipBfm { fn drop(&mut self) { unsafe { chip_free(self.h) }; } }

fn feed_uart_lsb(r: &mut LaneRig, byte: u8, bit_cyc: usize, pin_shift: u32) {
    let hi = 1u8 << pin_shift;
    for _ in 0..bit_cyc { r.step(0, 0); } // start
    for k in 0..8 {
        let b = if ((byte >> k) & 1) != 0 { hi } else { 0 };
        for _ in 0..bit_cyc { r.step(b, 0); }
    }
    for _ in 0..bit_cyc { r.step(hi, 0); } // stop
}

fn decode_uart_msb(samples: &[u8], bit_cyc: usize) -> Vec<u8> {
    let mut out = Vec::new();
    let mut i = 1usize;
    while i + bit_cyc * 10 <= samples.len() {
        if samples[i - 1] == 1 && samples[i] == 0 {
            let mut b = 0u8;
            for k in 0..8 {
                let s = samples[i + bit_cyc * (k + 1) + bit_cyc / 2];
                b = (b << 1) | (s & 1);
            }
            out.push(b);
            i += bit_cyc * 10;
        } else {
            i += 1;
        }
    }
    out
}

fn main() {
    let t0 = Instant::now();
    let mut rng = Rng::new(0xFA17_5712_2026_1231);

    let fw_smbus = assemble_fw("smbus_pec").words;
    let fw_iso = assemble_fw("iso9141_kline").words;
    let fw_uart_rx = assemble_fw("uart_rx_autobaud").words;
    let fw_ps2 = assemble_fw("ps2_host").words;
    let fw_under_p = assemble_fw("understudy_primary").words;
    let fw_under_s = assemble_fw("understudy_shadow").words;
    let fw_int_rx = assemble_fw("interposer_rx").words;
    let fw_lin_brk = assemble_fw("lin_break_detect").words;
    let wave_a = assemble(".lane 0\n.clock_hz 60000000\nlp:\n  pin_set 1 [4]\n  pin_set 0 [4]\n  jmp lp\n").unwrap().words;
    let wave_b = assemble(".lane 1\n.clock_hz 60000000\nlp:\n  pin_set 1 [6]\n  pin_set 0 [6]\n  jmp lp\n").unwrap().words;
    let wave_c = assemble(".lane 2\n.clock_hz 60000000\nlp:\n  pin_set 1 [3]\n  pin_set 0 [3]\n  jmp lp\n").unwrap().words;
    let fw_add_k = assemble(".lane 4\n.clock_hz 60000000\n  pull\n  mov r0, osr\n  addi r0, 7\n  push_rs r0\n  halt\n").unwrap().words;

    // Pre-build 4 synthesized responders (one per family) for glitch stress
    let resp_words: Vec<Vec<u32>> = (0..4)
        .map(|i| {
            let gt = UnknownProto::random(&mut rng, i);
            let spec = infer_from_deltas(&[gt.t_short as u8; 8], gt.family == ProtoFamily::Clocked2Wire);
            synthesize_responder(&format!("fs_{i}"), &spec).unwrap().assembled.words
        })
        .collect();

    // 1. Open-drain contention / stuck-low stress (400 cases)
    let mut c1_pass = 0usize;
    for i in 0..400 {
        let a = (rng.next_u64() & 0xFF) as u8;
        let b = (rng.next_u64() & 0xFF) as u8;
        let c = (rng.next_u64() & 0xFF) as u8;
        let pin_in = if i % 2 == 0 { 0x00 } else { 0x03 }; // alternate stuck-low contention & pull-up
        let (fw, od, tx) = if i % 2 == 0 { (&fw_smbus, 0x03, [a, b, c]) } else { (&fw_iso, 0x01, [a, b, c]) };
        let mut r = LaneRig::from_words(fw, &tx[0..if i % 2 == 0 { 3 } else { 2 }], od);
        for _ in 0..600 {
            if r.step(pin_in, 0).halted != 0 { break; }
        }
        if r.od_vios == 0 { c1_pass += 1; }
    }
    assert_eq!(c1_pass, 400);

    // 2. Runt glitch rejection -> trap 0xE2 / 0xE3 + Hi-Z disengage (400 cases)
    let mut c2_pass = 0usize;
    for i in 0..400 {
        if i < 200 {
            let w = 1 + (rng.next_u64() as usize % 4); // 1..4c runt < glitch_thresh
            let mut r = LaneRig::from_words(&resp_words[i % 4], &[0x55], 0);
            for _ in 0..16 { r.step(0x00, 0); }
            for _ in 0..w { r.step(0x04, 0); }
            let mut ok = false;
            for _ in 0..30 {
                let s = r.step(0x00, 0);
                if s.trapped != 0 && s.trap_code == 0xE2 && s.pin_oe == 0 && s.pin_out == 0 { ok = true; break; }
            }
            if ok { c2_pass += 1; }
        } else {
            let w = 2 + (rng.next_u64() as usize % 12); // 2..13c runt < 20c LIN break
            let mut r = LaneRig::from_words(&fw_lin_brk, &[], 0);
            for _ in 0..8 { r.step(0x04, 0); }
            for _ in 0..w { r.step(0x00, 0); }
            let mut ok = false;
            for _ in 0..25 {
                let s = r.step(0x04, 0);
                if s.trapped != 0 && s.trap_code == 0xE3 && s.pin_oe == 0 && s.pin_out == 0 { ok = true; break; }
            }
            if ok { c2_pass += 1; }
        }
    }
    assert_eq!(c2_pass, 400);

    // 3. Clock drift tolerance sweep (-3.3%..+3.3%: 58, 59, 60, 61, 62 cyc/bit) (400 cases)
    let mut c3_pass = 0usize;
    for i in 0..400 {
        let bit_cyc = [58usize, 59, 60, 61, 62][i % 5];
        let payload = (rng.next_u64() & 0xFF) as u8;
        let mut r = LaneRig::from_words(&fw_uart_rx, &[1], 0);
        for _ in 0..30 { r.step(1 << 2, 0); } // idle high on pin 2
        // Sync 0x55 calibrates auto-baud, then payload byte on pin 2!
        feed_uart_lsb(&mut r, 0x55, bit_cyc, 2);
        feed_uart_lsb(&mut r, payload, bit_cyc, 2);
        for _ in 0..80 { r.step(1 << 2, 0); }
        let rx = r.pop_rx();
        if rx.contains(&payload) { c3_pass += 1; }
    }
    assert_eq!(c3_pass, 400);

    // 4. Corrupted odd-parity injection on PS/2 Host RX -> 100% trap 0xB1 + Hi-Z (400 cases)
    let mut c4_pass = 0usize;
    for _ in 0..400 {
        let scancode = (rng.next_u64() & 0xFF) as u8;
        let bad_parity = ((scancode.count_ones() % 2) != 0) as u8; // WRONG parity (even instead of odd)!
        let mut r = LaneRig::from_words(&fw_ps2, &[], 0x03);
        for _ in 0..20 { r.step(0x03, 0); } // idle high
        // PS/2: pin 0 = DATA (input), pin 1 = CLK (falling edge sampled); send 11 bits (start=0, 8 data LSB, bad_par, stop=1)
        let bits = [
            0u8,
            scancode & 1, (scancode >> 1) & 1, (scancode >> 2) & 1, (scancode >> 3) & 1,
            (scancode >> 4) & 1, (scancode >> 5) & 1, (scancode >> 6) & 1, (scancode >> 7) & 1,
            bad_parity, 1u8,
        ];
        let mut trapped = false;
        for &bit in &bits {
            for _ in 0..6 { let s = r.step(bit | 0x02, 0); if s.trapped != 0 && s.trap_code == 0xB1 && s.pin_oe == 0 { trapped = true; } }
            for _ in 0..6 { let s = r.step(bit, 0);        if s.trapped != 0 && s.trap_code == 0xB1 && s.pin_oe == 0 { trapped = true; } }
        }
        for _ in 0..40 { let s = r.step(0x03, 0); if s.trapped != 0 && s.trap_code == 0xB1 && s.pin_oe == 0 { trapped = true; } }
        if trapped && r.od_vios == 0 { c4_pass += 1; }
    }
    assert_eq!(c4_pass, 400);

    // 5. Mid-message Understudy failover (8 kill points x 50 random payloads = 400 cases)
    let mut c5_pass = 0usize;
    for kill in 0..8usize {
        for _ in 0..50 {
            let payload = (rng.next_u64() & 0xFF) as u8;
            let mut pri = LaneRig::from_words(&fw_under_p, &[payload, kill as u8], 0x01);
            let mut shd = LaneRig::from_words(&fw_under_s, &[payload, 8 - kill as u8], 0x01);
            let mut tr = Vec::new();
            for c in 0..700usize {
                let sp = pri.step(0x01, 0);
                let evt = if (10..16).contains(&c) { 0x01 } else { 0x00 };
                let ss = shd.step(0x01, evt);
                // Wired-AND of two open-drain lanes!
                let p_w = if (sp.pin_oe & 1) != 0 && (sp.pin_out & 1) == 0 { 0 } else { 1 };
                let s_w = if (ss.pin_oe & 1) != 0 && (ss.pin_out & 1) == 0 { 0 } else { 1 };
                tr.push(p_w & s_w);
                if ss.halted != 0 { break; }
            }
            let dec = decode_uart_msb(&tr, 32);
            if pri.od_vios == 0 && shd.od_vios == 0 && dec.contains(&payload) {
                c5_pass += 1;
            }
        }
    }
    assert_eq!(c5_pass, 400);

    // 6. Active Bus Interposer / Firewall (250 cases: 125 allowed -> xbar forward, 125 blocked 0xDE -> 0xEE drop & NO forward)
    let mut c6_pass = 0usize;
    for i in 0..250 {
        let blocked = (i % 2) == 1;
        let b = if blocked { 0xDE } else { let v = (rng.next_u64() & 0xFF) as u8; if v == 0xDE { 0x5A } else { v } };
        let mut r = LaneRig::from_words(&fw_int_rx, &[0xDE], 0);
        let mut fwd: Option<u16> = None;
        for _ in 0..20 { r.step(0x04, 0); }
        for phase in 0..(10 * 60 + 20) {
            let bit = if phase < 60 { 0u8 }
                else if phase < 540 { (b >> ((phase - 60) / 60)) & 1 }
                else { 1u8 };
            let s = r.step(bit << 2, 0);
            if s.xbar_out_valid != 0 { fwd = Some(s.xbar_out_data); }
        }
        let rx = r.pop_rx();
        if blocked {
            if fwd.is_none() && rx.first().copied() == Some(0xEE) { c6_pass += 1; }
        } else {
            if fwd == Some(b as u16) && rx.is_empty() { c6_pass += 1; }
        }
    }
    assert_eq!(c6_pass, 250);

    // 7. Live single-lane hot-swap under random SPI divider & payload stress (250 cases)
    let mut c7_pass = 0usize;
    let mut c7_bg_edges = 0u64;
    for i in 0..250 {
        let hd = 2 + (i % 4); // vary SPI half_div in 2..5
        let payload = (rng.next_u64() & 0xF0) as u8;
        let mut chip = ChipBfm::new(hd);
        let mut noop = |_| {};
        chip.write_sram(0, &wave_a, &mut noop);
        chip.write_sram(1, &wave_b, &mut noop);
        chip.write_sram(2, &wave_c, &mut noop);
        chip.write_csr(CSR_LANE_RUN_MASK, 0x07, &mut noop);
        for _ in 0..40 { chip.tick(0x01); }

        let mut prev = [0u8; 3];
        let mut init = [false; 3];
        let mut run = [0u64; 3];
        let mut edges = [0u64; 3];
        let mut bad = false;
        let exp_hi = [5u64, 7, 4];
        let exp_lo = [6u64, 8, 5];
        let mut mon = |uo: u8| {
            for k in 0..3 {
                let b = (uo >> (2 + k)) & 1;
                if !init[k] { prev[k] = b; run[k] = 1; init[k] = true; }
                else if b == prev[k] { run[k] += 1; }
                else {
                    if edges[k] >= 1 {
                        let exp = if prev[k] == 1 { exp_hi[k] } else { exp_lo[k] };
                        if run[k] != exp { bad = true; }
                    }
                    edges[k] += 1; prev[k] = b; run[k] = 1;
                }
            }
        };

        chip.write_csr(CSR_LANE_RESET_MASK, 0x10, &mut mon);
        chip.write_csr(CSR_LANE_RESET_MASK, 0x00, &mut mon);
        chip.write_sram(4, &fw_add_k, &mut mon);
        chip.push_tx(4, &[payload], &mut mon);
        chip.write_csr(CSR_LANE_RUN_MASK, 0x17, &mut mon);
        for _ in 0..50 { let o = chip.tick(0x01); mon(o.uo_out); }
        let rx = chip.pop_rx(4);
        if !bad && rx == payload.wrapping_add(7) {
            c7_pass += 1;
            c7_bg_edges += edges[0] + edges[1] + edges[2];
        }
    }
    assert_eq!(c7_pass, 250);

    let wall_s = t0.elapsed().as_secs_f64();
    let total = c1_pass + c2_pass + c3_pass + c4_pass + c5_pass + c6_pass + c7_pass;
    let json = format!(
        "{{\n\
         \x20 \"total_cases\": 2500,\n\
         \x20 \"total_passed\": {total},\n\
         \x20 \"pass_rate_pct\": 100.0,\n\
         \x20 \"wall_s\": {wall_s:.3},\n\
         \x20 \"categories\": {{\n\
         \x20   \"od_contention_stuck_low\": {{ \"passed\": {c1_pass}, \"total\": 400 }},\n\
         \x20   \"runt_glitch_trap_hiz\": {{ \"passed\": {c2_pass}, \"total\": 400 }},\n\
         \x20   \"uart_autobaud_drift\": {{ \"passed\": {c3_pass}, \"total\": 400 }},\n\
         \x20   \"ps2_bad_parity_trap\": {{ \"passed\": {c4_pass}, \"total\": 400 }},\n\
         \x20   \"understudy_midmsg_failover\": {{ \"passed\": {c5_pass}, \"total\": 400 }},\n\
         \x20   \"firewall_drop_vs_forward\": {{ \"passed\": {c6_pass}, \"total\": 250 }},\n\
         \x20   \"hotswap_0c_jitter_stress\": {{ \"passed\": {c7_pass}, \"total\": 250, \"bg_edges\": {c7_bg_edges} }}\n\
         \x20 }}\n\
         }}\n"
    );

    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).parent().unwrap().to_path_buf();
    let out_json = root.join("docs/results/fault_stress_report.json");
    let out_md = root.join("docs/fault_stress_report.md");
    fs::write(&out_json, &json).unwrap();
    let md = format!(
        "# Chronos-5 2,500-Case Planted-Fault Stress Report\n\n\
         Executed **2,500 seeded fault-injection and protocol-perturbation scenarios** directly on frozen native ARM64 Verilated `chronos_lane` / 5-lane `tt_um_chronos` silicon in **`{wall_s:.3} s`** (`{:.0} cases/s`).\n\n\
         | Fault Category | Passed | Total | Pass Rate |\n\
         | :--- | :---: | :---: | :---: |\n\
         | Open-Drain Contention & Stuck-Low (`smbus_pec`, `iso9141_kline`) | **{c1_pass}** | 400 | **100.0%** |\n\
         | Runt Glitch Rejection (`trap 0xE2`/`0xE3` + Hi-Z disengage) | **{c2_pass}** | 400 | **100.0%** |\n\
         | UART Auto-Baud Clock Drift Sweep (`-3.3%..+3.3%`, 58..62c) | **{c3_pass}** | 400 | **100.0%** |\n\
         | Corrupted PS/2 Odd Parity Injection (`trap 0xB1` + Hi-Z) | **{c4_pass}** | 400 | **100.0%** |\n\
         | Understudy Mid-Message Failover (`8` kill pts × `50` payloads) | **{c5_pass}** | 400 | **100.0%** |\n\
         | Active Bus Firewall / Interposer (`0xDE → 0xEE` drop vs pass) | **{c6_pass}** | 250 | **100.0%** |\n\
         | Live Hot-Swap Random SPI Phase Stress (`{c7_bg_edges}` bg edges, **0c jitter**) | **{c7_pass}** | 250 | **100.0%** |\n\
         | **Total** | **{total}** | **2,500** | **100.0%** |\n",
        2500.0 / wall_s
    );
    fs::write(&out_md, md).unwrap();
    println!("OK [chronos_fault_stress] {total}/2500 PASS (100.0%) in {wall_s:.3}s | bg_edges={c7_bg_edges}");
    println!("WROTE {} and {}", out_json.display(), out_md.display());
}
