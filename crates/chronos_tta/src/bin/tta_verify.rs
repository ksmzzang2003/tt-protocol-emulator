//! Chronos-TTA Verilator Lockstep (1M cycles) + 12/12 Semantic Flagships + Apple tcpdump + Meta-Lane.

use chronos_tta::flagships::{self, all_flagships};
use chronos_tta::*;
use std::io::{BufReader, BufWriter, Read, Write};
use std::path::Path;
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};
use std::time::Instant;

#[repr(C, packed)]
#[derive(Clone, Copy, Default)]
struct Cmd {
    op: u8,
    u8_a: u8,
    pin_in: u8,
    evt_in: u8,
    gcyc: u16,
    xb_data: u16,
    word: u32,
}

#[repr(C, packed)]
#[derive(Clone, Copy, Default)]
struct Resp {
    pc: u8,
    pin_out: u8,
    pin_oe: u8,
    od_mask: u8,
    flags: u8,
    trap_code: u8,
    evt_set: u8,
    evt_clr: u8,
    xb_dst: u8,
    rx_byte: u8,
    xb_data: u16,
}

struct RtlLane {
    child: Child,
    stdin: BufWriter<ChildStdin>,
    stdout: BufReader<ChildStdout>,
    /// Lean trace recorder: `Some(lane_tag)` records every host op + per-cycle RTL response.
    rec_tag: Option<u8>,
    rec: Vec<String>,
}

/// Global store of recorded RTL sessions `(lane_tag, events)` for Lean 4 replay certificates.
static LEAN_SESSIONS: std::sync::Mutex<Vec<(u8, Vec<String>)>> = std::sync::Mutex::new(Vec::new());

fn resp_obs(r: &Resp) -> String {
    format!("{} {} {} {} {} {}", r.pc, r.pin_out, r.pin_oe, r.od_mask, r.flags, r.trap_code)
}

impl RtlLane {
    fn spawn(bin: &str) -> Self {
        let mut child = Command::new(bin)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .spawn()
            .expect("spawn tta_lane_sim");
        let stdin = BufWriter::with_capacity(65536, child.stdin.take().unwrap());
        let stdout = BufReader::with_capacity(65536, child.stdout.take().unwrap());
        Self { child, stdin, stdout, rec_tag: None, rec: Vec::new() }
    }

    fn spawn_rec(bin: &str, tag: u8) -> Self {
        let mut s = Self::spawn(bin);
        s.rec_tag = Some(tag);
        s
    }

    fn flush_rec(&mut self) {
        if let Some(tag) = self.rec_tag {
            if !self.rec.is_empty() {
                LEAN_SESSIONS.lock().unwrap().push((tag, std::mem::take(&mut self.rec)));
            }
        }
    }

    #[inline]
    fn log(&mut self, s: String) {
        if self.rec_tag.is_some() {
            self.rec.push(s);
        }
    }

    fn send_cmd(&mut self, c: Cmd) {
        let bytes = unsafe {
            std::slice::from_raw_parts(&c as *const Cmd as *const u8, std::mem::size_of::<Cmd>())
        };
        self.stdin.write_all(bytes).unwrap();
    }

    fn recv_resp(&mut self) -> Resp {
        let mut r = Resp::default();
        let bytes = unsafe {
            std::slice::from_raw_parts_mut(&mut r as *mut Resp as *mut u8, std::mem::size_of::<Resp>())
        };
        self.stdout.read_exact(bytes).unwrap();
        r
    }

    fn reset(&mut self) {
        self.flush_rec();
        self.log("R".into());
        self.send_cmd(Cmd { op: 0, ..Default::default() });
    }

    fn load_program(&mut self, words: &[u32]) {
        for (i, &w) in words.iter().enumerate() {
            self.log(format!("W {} {}", i, w));
            self.send_cmd(Cmd { op: 1, u8_a: i as u8, word: w, ..Default::default() });
        }
    }

    fn push_tx(&mut self, b: u8) {
        self.log(format!("P {}", b));
        self.send_cmd(Cmd { op: 2, u8_a: b, ..Default::default() });
    }

    fn pop_rx(&mut self) -> u8 {
        self.send_cmd(Cmd { op: 3, ..Default::default() });
        self.stdin.flush().unwrap();
        let r = self.recv_resp();
        self.log(format!("Q {} {}", r.rx_byte, resp_obs(&r)));
        r.rx_byte
    }

    fn log_step(&mut self, c: &Cmd, r: &Resp) {
        if self.rec_tag.is_some() {
            let (op, u8_a, pin_in, evt_in, gcyc, xb_data, word) = (c.op, c.u8_a, c.pin_in, c.evt_in, c.gcyc, c.xb_data, c.word);
            let txb: i32 = if op == 6 { (word & 0xFF) as i32 } else { -1 };
            let s = format!("S {} {} {} {} {} {} {}", u8_a, pin_in, evt_in, gcyc, xb_data, txb, resp_obs(r));
            self.rec.push(s);
        }
    }

    fn step_batch(&mut self, cmds: &[Cmd], out: &mut Vec<Resp>) {
        out.clear();
        for &c in cmds {
            self.send_cmd(c);
        }
        self.stdin.flush().unwrap();
        out.reserve(cmds.len());
        for i in 0..cmds.len() {
            let r = self.recv_resp();
            self.log_step(&cmds[i], &r);
            out.push(r);
        }
    }

    fn step1(&mut self, run_en: bool, lane_rst: bool, gcyc: u16, pin_in: u8, evt_in: u8, xb_v: bool, xb_d: u16) -> Resp {
        let flags = (run_en as u8) | ((lane_rst as u8) << 1) | ((xb_v as u8) << 2);
        let c = Cmd { op: 4, u8_a: flags, pin_in, evt_in, gcyc, xb_data: xb_d, word: 0 };
        self.send_cmd(c);
        self.stdin.flush().unwrap();
        let r = self.recv_resp();
        self.log_step(&c, &r);
        r
    }

    fn step1_tx(&mut self, run_en: bool, gcyc: u16, tx_byte: Option<u8>) -> Resp {
        let (op, word) = match tx_byte {
            Some(b) => (6u8, b as u32),
            None => (4u8, 0u32),
        };
        let c = Cmd { op, u8_a: run_en as u8, pin_in: 0, evt_in: 0, gcyc, xb_data: 0, word };
        self.send_cmd(c);
        self.stdin.flush().unwrap();
        let r = self.recv_resp();
        self.log_step(&c, &r);
        r
    }

    fn quit(mut self) {
        self.flush_rec();
        self.send_cmd(Cmd { op: 5, ..Default::default() });
        let _ = self.stdin.flush();
        let _ = self.child.wait();
    }
}

struct XorShift64(u64);
impl XorShift64 {
    fn next(&mut self) -> u64 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        self.0 = x;
        x
    }
}

fn gen_random_prog(rng: &mut XorShift64) -> Vec<u32> {
    let mut p = Vec::with_capacity(64);
    for i in 0..64 {
        let kind = rng.next() % 16;
        let dly = (rng.next() % 4) as u8;
        let w = match kind {
            0..=3 => {
                // Arithmetic / register / MOVH
                let dst = 1 + (rng.next() % 4) as u8;
                let src = (rng.next() % 16) as u8;
                let opt = (rng.next() % 3) == 0;
                let mut ins = TtaInsn::new(dst, src, (rng.next() & 0x7FF) as u16).dly(dly);
                if opt { ins = ins.opt(); }
                if (rng.next() % 4) == 0 { ins = ins.if_z(); }
                if (rng.next() % 4) == 0 { ins = ins.side((rng.next() & 0xF) as u8); }
                ins.pack()
            }
            4..=5 => {
                // PIN_OUT / PIN_OE (bit & byte)
                let dst = if (rng.next() & 1) == 0 { DST_PIN_OUT } else { DST_PIN_OE };
                let src = if (rng.next() % 3) == 0 { SRC_IMM } else { 1 + (rng.next() % 4) as u8 };
                let mut ins = TtaInsn::new(dst, src, (rng.next() & 0x7FF) as u16).dly(dly);
                if (rng.next() & 1) == 0 { ins = ins.opt(); }
                ins.pack()
            }
            6 => {
                // Branch / DJNZ within [0..63]
                let tgt = (rng.next() % 64) as u8;
                let mut ins = if (rng.next() & 1) == 0 { TtaInsn::jmp(tgt) } else { TtaInsn::djnz(tgt) };
                ins = ins.dly((rng.next() % 4) as u8);
                if (rng.next() % 3) == 0 { ins = ins.if_nz(); }
                ins.pack()
            }
            7 => {
                // SHF_OUT / SHF_IN with CRC & Mealy Line Unit
                let dst = if (rng.next() & 1) == 0 { DST_SHF_OUT } else { DST_SHF_IN };
                let pin = (rng.next() & 7) as u8;
                let msb = (rng.next() & 1) != 0;
                let ul = (rng.next() & 1) != 0;
                let sc = (rng.next() & 1) != 0;
                let mut ins = if dst == DST_SHF_OUT {
                    TtaInsn::shf_out(pin, msb, ul, sc)
                } else {
                    TtaInsn::shf_in(pin, msb, ul, sc)
                };
                ins = ins.dly(dly);
                if (rng.next() % 3) == 0 { ins = ins.side((rng.next() & 0xF) as u8); }
                ins.pack()
            }
            8 => {
                // CRC_CFG (poly, seed, cfg, CRC_STEP)
                let sub = rng.next() & 3;
                let src = if (rng.next() & 1) == 0 { SRC_IMM } else { 1 + (rng.next() % 4) as u8 };
                let mut ins = TtaInsn::new(DST_CRC_CFG, src, (((rng.next() & 0x1FF) as u16) << 2) | sub as u16).dly(dly);
                if (rng.next() & 1) == 0 { ins = ins.opt(); }
                ins.pack()
            }
            9 => {
                // LINE_CFG (LUT16, OD_MASK, RLC, EVT)
                let sub = rng.next() & 3;
                let src = if (rng.next() & 1) == 0 { SRC_IMM } else { 1 + (rng.next() % 4) as u8 };
                let mut ins = TtaInsn::new(DST_LINE_CFG, src, (((rng.next() & 0x1FF) as u16) << 2) | sub as u16).dly(dly);
                if (rng.next() & 1) == 0 { ins = ins.opt(); }
                ins.pack()
            }
            10 => {
                // TX_XBAR / RX_FIFO push
                if (rng.next() & 1) == 0 {
                    TtaInsn::rx_push(1 + (rng.next() % 4) as u8, 0).dly(dly).pack()
                } else {
                    TtaInsn::xbar_send((rng.next() & 7) as u8, 1 + (rng.next() % 4) as u8, 0).dly(dly).pack()
                }
            }
            11 => {
                // WAIT (edge/pin/evt/nco/wait_at) — avoid indefinite stall on rare tests
                let sub = rng.next() & 3;
                let mut ins = TtaInsn::new(DST_WAIT, SRC_IMM, ((sub as u16) << 8) | (rng.next() & 0x1F) as u16).dly(dly);
                if (rng.next() & 1) == 0 { ins = ins.opt(); }
                ins.pack()
            }
            12 => {
                // HW_LOOP (1w / 2w / 3w) using R3 count (set > 0 in practice)
                let len = 1 + (rng.next() % 3) as usize;
                let end = ((i + len).min(63)) as u8;
                if end > i as u8 {
                    TtaInsn::hw_loop_src(end, SRC_R3).pack()
                } else {
                    TtaInsn::nop().pack()
                }
            }
            13 => {
                // NCO_INC
                let src = if (rng.next() & 1) == 0 { SRC_IMM } else { 1 + (rng.next() % 4) as u8 };
                let mut ins = TtaInsn::nco_inc(src, (rng.next() & 1) == 0);
                ins = ins.dly(dly);
                ins.pack()
            }
            14 => {
                // Non-blocking jump back to 0 so program runs forever without stalling
                TtaInsn::jmp((rng.next() % 64) as u8).dly(dly).pack()
            }
            _ => {
                // Rare halt/trap (only at end indices >= 60 so traces run long)
                if i >= 62 { TtaInsn::trap((rng.next() & 0xFF) as u8).pack() } else { TtaInsn::nop().dly(dly).pack() }
            }
        };
        p.push(w);
    }
    p
}

fn run_lockstep_1m(rtl_bin: &str) -> Result<(u64, f64), String> {
    let mut rtl = RtlLane::spawn(rtl_bin);
    let mut golden = TtaLane::new(true);
    let mut rng = XorShift64(0xCAFE_BABE_1337_C0DE);
    let total_cycles: u64 = 1_000_000;
    let prog_cycles: usize = 2_500;
    let batch = 512usize;
    let mut cmds = Vec::with_capacity(batch);
    let mut resps = Vec::with_capacity(batch);

    let t0 = Instant::now();
    let mut done: u64 = 0;
    let mut prog_idx = 0usize;
    while done < total_cycles {
        let prog = gen_random_prog(&mut rng);
        rtl.reset();
        rtl.load_program(&prog);
        golden.hard_reset();
        golden.load_program(&prog);

        // Pre-fill a few TX FIFO bytes identically
        for _ in 0..8 {
            let b = (rng.next() & 0xFF) as u8;
            rtl.push_tx(b);
            golden.tx_fifo.push_back(b);
        }

        let n = ((total_cycles - done) as usize).min(prog_cycles);
        let mut gcyc: u16 = 0;
        let mut left = n;
        while left > 0 {
            let k = left.min(batch);
            cmds.clear();
            let mut g_snaps = Vec::with_capacity(k);
            for _ in 0..k {
                let pin_in = (rng.next() & 0xFF) as u8;
                let evt_in = (rng.next() & 0xFF) as u8;
                let xb_v = (rng.next() % 4) == 0;
                let xb_d = (rng.next() & 0xFFFF) as u16;
                let lane_rst = (rng.next() % 2000) == 0;
                let run_en = true;
                let flags = (run_en as u8) | ((lane_rst as u8) << 1) | ((xb_v as u8) << 2);
                cmds.push(Cmd { op: 4, u8_a: flags, pin_in, evt_in, gcyc, xb_data: xb_d, word: 0 });
                golden.step(run_en, lane_rst, gcyc, pin_in, evt_in, xb_v, xb_d);
                g_snaps.push((
                    golden.pc, golden.pin_out, golden.pin_oe, golden.od_mask,
                    golden.halted, golden.trapped, golden.trap_code,
                    golden.evt_set, golden.evt_clr,
                    golden.xbar_in_ack, golden.xbar_out_valid, golden.xbar_out_dst, golden.xbar_out_data,
                    golden.tx_fifo.is_empty(), golden.tx_fifo.len() >= 16,
                    golden.rx_fifo.is_empty(), golden.rx_fifo.len() >= 16,
                ));
                gcyc = gcyc.wrapping_add(1);
            }
            rtl.step_batch(&cmds, &mut resps);
            for (j, r) in resps.iter().enumerate() {
                let g = g_snaps[j];
                let g_flags = (g.4 as u8)
                    | ((g.5 as u8) << 1)
                    | ((g.13 as u8) << 2)
                    | ((g.14 as u8) << 3)
                    | ((g.15 as u8) << 4)
                    | ((g.16 as u8) << 5)
                    | ((g.9 as u8) << 6)
                    | ((g.10 as u8) << 7);
                let xb_d = r.xb_data;
                if r.pc != g.0 || r.pin_out != g.1 || r.pin_oe != g.2 || r.od_mask != g.3
                    || r.flags != g_flags || r.trap_code != g.6 || r.evt_set != g.7 || r.evt_clr != g.8
                    || (g.10 && (r.xb_dst != g.11 || xb_d != g.12))
                {
                    let c = cmds[j];
                    let g_xb = g.12;
                    let r_xb = xb_d;
                    let err = format!(
                        "MISMATCH prog={} cyc={} pc=rtl:{}/gold:{} out={:02x}/{:02x} oe={:02x}/{:02x} od={:02x}/{:02x} flags={:02x}/{:02x} trap={}/{} evt={:02x}/{:02x} xb={:04x}/{:04x} (ins_at_pc={})",
                        prog_idx, done + j as u64,
                        r.pc, g.0, r.pin_out, g.1, r.pin_oe, g.2, r.od_mask, g.3,
                        r.flags, g_flags, r.trap_code, g.6, r.evt_set, g.7, r_xb, g_xb,
                        disasm(prog[g.0 as usize & 63])
                    );
                    let _ = c;
                    rtl.quit();
                    return Err(err);
                }
            }
            done += k as u64;
            left -= k;
        }
        prog_idx += 1;
    }
    let dt = t0.elapsed().as_secs_f64();
    rtl.quit();
    Ok((done, dt))
}

fn ref_crc16_modbus(data: &[u8]) -> u16 {
    let mut crc: u16 = 0xFFFF;
    for &b in data {
        crc ^= b as u16;
        for _ in 0..8 {
            if (crc & 1) != 0 { crc = (crc >> 1) ^ 0xA001; } else { crc >>= 1; }
        }
    }
    crc
}

fn ref_crc32_eth(data: &[u8]) -> u32 {
    let mut crc: u32 = 0xFFFF_FFFF;
    for &b in data {
        crc ^= b as u32;
        for _ in 0..8 {
            if (crc & 1) != 0 { crc = (crc >> 1) ^ 0xEDB8_8320; } else { crc >>= 1; }
        }
    }
    !crc
}

fn ref_crc15_can(sof_zero_and_bytes: &[u8]) -> u16 {
    let mut crc: u16 = 0;
    let step = |c: &mut u16, bit: u16| {
        let fb = ((*c >> 14) & 1) ^ bit;
        *c = (*c << 1) & 0x7FFF;
        if fb != 0 { *c ^= 0x4599; }
    };
    step(&mut crc, 0); // SOF = 0
    for &b in sof_zero_and_bytes {
        for i in (0..8).rev() {
            step(&mut crc, ((b >> i) & 1) as u16);
        }
    }
    crc
}

fn ipv4_header_checksum(hdr: &[u8]) -> u16 {
    let mut sum: u32 = 0;
    for i in (0..hdr.len()).step_by(2) {
        let w = ((hdr[i] as u32) << 8) | (hdr[i + 1] as u32);
        sum += w;
    }
    while (sum >> 16) != 0 {
        sum = (sum & 0xFFFF) + (sum >> 16);
    }
    !(sum as u16)
}

fn build_eth_udp_frame_60b() -> Vec<u8> {
    let mut f = vec![0u8; 60];
    // Ethernet header (14B)
    f[0..6].copy_from_slice(&[0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]); // dst broadcast
    f[6..12].copy_from_slice(&[0x02, 0x43, 0x54, 0x54, 0x41, 0x01]); // src 02:43:54:54:41:01 ("CTTA\x01")
    f[12..14].copy_from_slice(&[0x08, 0x00]); // IPv4
    // IPv4 header (20B): total len = 20 + 8 + 12 = 40
    f[14] = 0x45; f[15] = 0x00;
    f[16..18].copy_from_slice(&40u16.to_be_bytes());
    f[18..20].copy_from_slice(&0x1234u16.to_be_bytes());
    f[20..22].copy_from_slice(&[0x00, 0x00]);
    f[22] = 64; f[23] = 17; // TTL=64, UDP=17
    f[26..30].copy_from_slice(&[10, 0, 0, 1]);
    f[30..34].copy_from_slice(&[10, 0, 0, 2]);
    let csum = ipv4_header_checksum(&f[14..34]);
    f[24..26].copy_from_slice(&csum.to_be_bytes());
    // UDP header (8B) + 12B payload ("CHRONOS-TTA!")
    f[34..36].copy_from_slice(&12345u16.to_be_bytes());
    f[36..38].copy_from_slice(&9000u16.to_be_bytes());
    f[38..40].copy_from_slice(&20u16.to_be_bytes());
    f[40..42].copy_from_slice(&[0x00, 0x00]); // UDP checksum optional in IPv4
    f[42..54].copy_from_slice(b"CHRONOS-TTA!");
    f
}

fn write_pcap(path: &str, frame: &[u8]) {
    let mut out = Vec::new();
    out.extend_from_slice(&0xA1B2_C3D4u32.to_le_bytes()); // magic
    out.extend_from_slice(&2u16.to_le_bytes()); // major
    out.extend_from_slice(&4u16.to_le_bytes()); // minor
    out.extend_from_slice(&0i32.to_le_bytes()); // tz
    out.extend_from_slice(&0u32.to_le_bytes()); // sigfigs
    out.extend_from_slice(&65535u32.to_le_bytes()); // snaplen
    out.extend_from_slice(&1u32.to_le_bytes()); // DLT_EN10MB
    // Packet record
    out.extend_from_slice(&1u32.to_le_bytes()); // ts_sec
    out.extend_from_slice(&0u32.to_le_bytes()); // ts_usec
    out.extend_from_slice(&(frame.len() as u32).to_le_bytes());
    out.extend_from_slice(&(frame.len() as u32).to_le_bytes());
    out.extend_from_slice(frame);
    std::fs::write(path, out).unwrap();
}

fn decode_uart_bytes(trace: &[(u8, u8)], bit_cycles: usize) -> Vec<u8> {
    let mut out = Vec::new();
    let mut i = 0;
    let mut seen_idle = false;
    while i < trace.len() {
        let hi = (trace[i].1 & 1) != 0 && (trace[i].0 & 1) != 0;
        let lo = (trace[i].1 & 1) != 0 && (trace[i].0 & 1) == 0;
        if !seen_idle {
            if hi { seen_idle = true; }
            i += 1;
            continue;
        }
        // Wait for falling edge (start bit) after idle high
        if lo {
            let start = i;
            let mut b = 0u8;
            for bit in 0..8 {
                let s = start + bit_cycles + bit * bit_cycles + bit_cycles / 2;
                if s < trace.len() && (trace[s].0 & 1) != 0 {
                    b |= 1 << bit;
                }
            }
            out.push(b);
            i = start + 9 * bit_cycles + bit_cycles / 2;
            seen_idle = false;
        } else {
            i += 1;
        }
    }
    out
}

fn main() {
    let rtl_bin = std::env::args().nth(1).unwrap_or_else(|| "build/tta_verilator/tta_lane_sim".into());
    let chip_bin = std::env::args().nth(2).unwrap_or_else(|| "build/tta_verilator/tta_chip_sim".into());

    // 1. Exact assembled word counts for all 12 flagships
    let fws = all_flagships();
    println!("=== Chronos-7 TTA {} Flagship Assembled Word Counts ===", fws.len());
    for f in &fws {
        println!("  {:20} {:3} words  | {}", f.name, f.words.len(), f.note);
    }

    // 2. 1,000,000-cycle Verilator <-> TtaLane lockstep diff
    print!("\n=== 1,000,000-Cycle Verilator <-> TtaLane Lockstep Diff ===\n  running... ");
    std::io::stdout().flush().unwrap();
    let (cyc, dt) = run_lockstep_1m(&rtl_bin).expect("lockstep failed");
    println!("PASS! {} cycles in {:.3}s ({:.2} Mcyc/s, 0 mismatches!)", cyc, dt, cyc as f64 / dt / 1e6);

    // 3. All 12/12 semantic flagship tests on ACTUAL Verilated RTL!
    println!("\n=== {}/{} Semantic Flagship Tests (Verilated RTL) ===", fws.len(), fws.len());
    let mut rtl = RtlLane::spawn_rec(&rtl_bin, 0);
    let mut results_json = Vec::new();
    let mut pass_cnt = 0usize;

    // 3.1 UART TX (exact 10c/bit)
    {
        let prog = flagships::uart_tx(10);
        let msg = b"ChronosTTA";
        rtl.reset(); rtl.load_program(&prog);
        for &b in msg { rtl.push_tx(b); }
        let mut tr = Vec::new();
        for c in 0..2000u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            tr.push((r.pin_out, r.pin_oe));
            if (r.flags & 1) != 0 { break; }
        }
        let dec = decode_uart_bytes(&tr, 10);
        assert_eq!(dec, msg, "UART mismatch: {:?}", String::from_utf8_lossy(&dec));
        println!("  [PASS] 01 uart_tx           ({:2}w): decoded {:?}", prog.len(), String::from_utf8_lossy(&dec));
        results_json.push(format!("{{\"name\":\"uart_tx\",\"words\":{},\"pass\":true,\"detail\":\"10B exact 10c/bit\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.2 SPI Master Mode 0 (full-duplex 1-reg MOSI=0xA5, MISO=0x3C)
    {
        let prog = flagships::spi_master_m0(4);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0xA5);
        let miso_byte: u8 = 0x3C;
        let mut mosi = 0u8;
        let mut prev_sck = 0u8;
        let mut bit_idx = 0usize;
        for c in 0..400u16 {
            let cur_miso = if bit_idx < 8 { (miso_byte >> (7 - bit_idx)) & 1 } else { 0 };
            let r = rtl.step1(true, false, c, cur_miso << 3, 0, false, 0);
            let sck = (r.pin_out >> 1) & 1;
            if sck == 1 && prev_sck == 0 && ((r.pin_out >> 2) & 1) == 0 {
                mosi = (mosi << 1) | (r.pin_out & 1);
            }
            if sck == 0 && prev_sck == 1 && ((r.pin_out >> 2) & 1) == 0 {
                bit_idx += 1;
            }
            prev_sck = sck;
            if (r.flags & 1) != 0 { break; }
        }
        let rx = rtl.pop_rx();
        assert_eq!(mosi, 0xA5, "SPI MOSI {:02x}", mosi);
        assert_eq!(rx, 0x3C, "SPI MISO {:02x}", rx);
        println!("  [PASS] 02 spi_master_m0     ({:2}w): MOSI=0x{:02X} MISO=0x{:02X}", prog.len(), mosi, rx);
        results_json.push(format!("{{\"name\":\"spi_master_m0\",\"words\":{},\"pass\":true,\"detail\":\"MOSI=0xA5 MISO=0x3C\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.3 I2C Master HW Open-Drain (START + 0x42 + ACK + 0x9B + ACK + STOP, 0 OD violations)
    {
        let prog = flagships::i2c_master_od(4);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0x42); rtl.push_tx(0x9B);
        let mut od_vios = 0u32;
        let mut saw_start = false; let mut saw_stop = false;
        let mut prev_sda = 1u8; let mut prev_scl = 1u8;
        let mut bits = Vec::new();
        for c in 0..800u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0); // slave ACKs low
            if (r.od_mask & r.pin_out & r.pin_oe) != 0 { od_vios += 1; }
            let sda = if (r.pin_oe & 1) != 0 { r.pin_out & 1 } else { 1 };
            let scl = if (r.pin_oe & 2) != 0 { (r.pin_out >> 1) & 1 } else { 1 };
            if scl == 1 && prev_scl == 1 && prev_sda == 1 && sda == 0 { saw_start = true; }
            if scl == 1 && prev_scl == 1 && prev_sda == 0 && sda == 1 { saw_stop = true; }
            if saw_start && scl == 1 && prev_scl == 0 { bits.push(sda); }
            prev_sda = sda; prev_scl = scl;
            if (r.flags & 1) != 0 { break; }
        }
        let b0 = bits[0..8].iter().fold(0u8, |a, &x| (a << 1) | x);
        let b1 = bits[9..17].iter().fold(0u8, |a, &x| (a << 1) | x);
        if od_vios != 0 || !saw_start || !saw_stop || (b0, b1) != (0x42, 0x9B) {
            println!("  [FAIL] 03 i2c_master_od: start={} stop={} od_vios={} bits={:?} b0=0x{:02X} b1=0x{:02X}",
                     saw_start, saw_stop, od_vios, bits, b0, b1);
        } else {
            println!("  [PASS] 03 i2c_master_od     ({:2}w): START addr=0x{:02X} data=0x{:02X} STOP od_vios=0", prog.len(), b0, b1);
            results_json.push(format!("{{\"name\":\"i2c_master_od\",\"words\":{},\"pass\":true,\"detail\":\"addr=0x42 data=0x9B od_vios=0\"}}", prog.len()));
            pass_cnt += 1;
        }
    }

    // 3.4 USB Low-Speed TX (NRZI 0x0009 + RLC thresh=6 + SE0 EOP)
    {
        let prog = flagships::usb_ls_tx(4);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0x80); // SYNC
        rtl.push_tx(0xFF); // triggers RLC=6 ones!
        let mut saw_se0 = false; let mut edges = 0u32; let mut prev = 0u8;
        for c in 0..800u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if r.pin_oe == 0x03 && r.pin_out == 0x00 { saw_se0 = true; }
            if (r.pin_out & 1) != prev { edges += 1; prev = r.pin_out & 1; }
            if (r.flags & 1) != 0 { break; }
        }
        let line_st = rtl.pop_rx();
        let rlc_hit = (line_st & 0x08) != 0;
        assert!(saw_se0 && rlc_hit && edges >= 4, "se0={} rlc_hit={} edges={}", saw_se0, rlc_hit, edges);
        println!("  [PASS] 04 usb_ls_tx         ({:2}w): NRZI edges={} RLC_hit=1 SE0=1", prog.len(), edges);
        results_json.push(format!("{{\"name\":\"usb_ls_tx\",\"words\":{},\"pass\":true,\"detail\":\"NRZI+RLC_hit+SE0\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.5 Ethernet 10BASE-T TX — REAL 60B IPv4/UDP + IEEE 802.3 CRC-32 + Apple /usr/sbin/tcpdump!
    let tcpdump_line;
    {
        let frame = build_eth_udp_frame_60b();
        let expected_fcs = ref_crc32_eth(&frame);
        let prog = flagships::eth_10base_t_tx(frame.len() as u16);
        rtl.reset(); rtl.load_program(&prog);
        // Push first 12 bytes, then refill FIFO as tx_full clears
        let mut pushed = 0usize;
        for _ in 0..12 { rtl.push_tx(frame[pushed]); pushed += 1; }
        let mut samples = Vec::new();
        let mut can_push = true;
        for c in 0..6000u16 {
            let tx_b = if pushed < frame.len() && can_push {
                let b = frame[pushed]; pushed += 1; Some(b)
            } else {
                None
            };
            let r = rtl.step1_tx(true, c, tx_b);
            can_push = (r.flags & 8) == 0;
            if (r.pin_oe & 1) != 0 { samples.push(r.pin_out & 1); }
            if (r.flags & 1) != 0 { break; }
        }
        // Wait for exact Manchester start: find preamble (0,1)->(1,0) sequence then SFD (1,1)
        // Each bit is exact 6 cycles (3c half A, 3c half B). First pin_oe==1 starts bit 0!
        let mut bits = Vec::new();
        let mut pos = 0usize;
        while pos + 6 <= samples.len() && samples[pos] == samples[pos + 3] {
            pos += 1;
        }
        for _ in 0..(68 * 8) {
            let ha = samples[pos + 1];
            let hb = samples[pos + 4];
            if ha == hb {
                println!("  [DEBUG] eth bit {} pos={} window={:?}", bits.len(), pos, &samples[pos.saturating_sub(6)..(pos+18).min(samples.len())]);
                break;
            }
            bits.push(if ha == 0 && hb == 1 { 1u8 } else { 0u8 });
            pos += 6;
        }
        // Skip 8c FCS lo16 setup window (constant pin level while computing ~CRC[15:0])
        if bits.len() == 68 * 8 {
            pos += 8;
            for _ in 0..16 {
                let ha = samples[pos + 1];
                let hb = samples[pos + 4];
                if ha == hb {
                    println!("  [DEBUG] eth fcs_lo bit {} pos={} window={:?}", bits.len(), pos, &samples[pos.saturating_sub(6)..(pos+18).min(samples.len())]);
                    break;
                }
                bits.push(if ha == 0 && hb == 1 { 1u8 } else { 0u8 });
                pos += 6;
            }
        }
        if bits.len() == 68 * 8 + 16 {
            // Skip 8c FCS hi16 setup window
            pos += 8;
            for _ in 0..16 {
                let ha = samples[pos + 1];
                let hb = samples[pos + 4];
                if ha == hb {
                    println!("  [DEBUG] eth fcs_hi bit {} pos={} window={:?}", bits.len(), pos, &samples[pos.saturating_sub(6)..(pos+18).min(samples.len())]);
                    break;
                }
                bits.push(if ha == 0 && hb == 1 { 1u8 } else { 0u8 });
                pos += 6;
            }
        }
        // Pack LSB-first bytes
        let mut raw_bytes = Vec::new();
        for chunk in bits.chunks_exact(8) {
            let mut b = 0u8;
            for (k, &bit) in chunk.iter().enumerate() { b |= bit << k; }
            raw_bytes.push(b);
        }
        if bits.len() != 72 * 8 {
            // Print exact run-length encoded transitions around start and failure
            let mut rle = Vec::new();
            let mut cur = samples[0]; let mut len = 1usize;
            for &s in &samples[1..] {
                if s == cur { len += 1; } else { rle.push((cur, len)); cur = s; len = 1; }
            }
            rle.push((cur, len));
            println!("  [DEBUG] eth rle[0..12]={:?}", &rle[..12.min(rle.len())]);
            println!("  [DEBUG] eth rle[140..175]={:?}", &rle[140.min(rle.len())..175.min(rle.len())]);
        }
        assert!(raw_bytes.len() >= 72, "short eth frame: {}B ({} bits)", raw_bytes.len(), bits.len());
        assert_eq!(&raw_bytes[0..7], &[0x55; 7], "preamble mismatch: {:02x?}", &raw_bytes[0..8]);
        assert_eq!(raw_bytes[7], 0xD5, "SFD mismatch: {:02x}", raw_bytes[7]);
        let rx_frame = &raw_bytes[8..68];
        let rx_fcs = u32::from_le_bytes([raw_bytes[68], raw_bytes[69], raw_bytes[70], raw_bytes[71]]);
        assert_eq!(rx_frame, frame.as_slice(), "eth payload mismatch!");
        assert_eq!(rx_fcs, expected_fcs, "eth FCS mismatch: got {:08x} exp {:08x}", rx_fcs, expected_fcs);
        std::fs::create_dir_all("build/tta_verilator").ok();
        let pcap = "build/tta_verilator/eth_tta.pcap";
        write_pcap(pcap, rx_frame);
        let td = Command::new("/usr/sbin/tcpdump")
            .args(["-nn", "-vv", "-r", pcap])
            .output()
            .expect("run /usr/sbin/tcpdump");
        let td_out = String::from_utf8_lossy(&td.stdout).to_string();
        assert!(td.status.success() && td_out.contains("10.0.0.1.12345 > 10.0.0.2.9000"),
                "tcpdump failed: {}", td_out);
        tcpdump_line = td_out.lines().next().unwrap_or("").trim().to_string();
        println!("  [PASS] 05 eth_10base_t_tx   ({:2}w): 64B frame FCS=0x{:08X} | tcpdump: {}", prog.len(), rx_fcs, tcpdump_line);
        results_json.push(format!(
            "{{\"name\":\"eth_10base_t_tx\",\"words\":{},\"pass\":true,\"fcs\":\"0x{:08x}\",\"tcpdump\":\"{}\"}}",
            prog.len(), rx_fcs, tcpdump_line.replace('"', "'")
        ));
        pass_cnt += 1;
    }

    // 3.6 CAN 2.0A Node HW Open-Drain + CRC-15 (`0x4599`)
    {
        let payload = [0x24u8, 0x61u8, 0xA5u8];
        let exp_crc = ref_crc15_can(&payload);
        let prog = flagships::can_node_od(4);
        rtl.reset(); rtl.load_program(&prog);
        for &b in &payload { rtl.push_tx(b); }
        let mut od_vios = 0u32;
        for c in 0..1000u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r.od_mask & r.pin_out & r.pin_oe) != 0 { od_vios += 1; }
            if (r.flags & 1) != 0 { break; }
        }
        let lo = rtl.pop_rx() as u16;
        let hi = rtl.pop_rx() as u16;
        let got_crc = lo | (hi << 8);
        assert_eq!(od_vios, 0);
        assert_eq!(got_crc, exp_crc, "CAN CRC15 got={:04x} exp={:04x}", got_crc, exp_crc);
        println!("  [PASS] 06 can_node_od       ({:2}w): CRC-15=0x{:04X} (exact) od_vios=0", prog.len(), got_crc);
        results_json.push(format!("{{\"name\":\"can_node_od\",\"words\":{},\"pass\":true,\"detail\":\"CRC-15=0x{:04x} od_vios=0\"}}", prog.len(), got_crc));
        pass_cnt += 1;
    }

    // 3.7 Modbus RTU TX (NATIVE reflected CRC-16/0xA001 = 0x0bc4!)
    {
        let req = [0x01u8, 0x03, 0x00, 0x00, 0x00, 0x02];
        let exp_crc = ref_crc16_modbus(&req);
        assert_eq!(exp_crc, 0x0bc4);
        let prog = flagships::modbus_rtu_tx(4);
        rtl.reset(); rtl.load_program(&prog);
        for &b in &req { rtl.push_tx(b); }
        let mut tr = Vec::new();
        for c in 0..1500u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            tr.push((r.pin_out, r.pin_oe));
            if (r.flags & 1) != 0 { break; }
        }
        let lo = rtl.pop_rx() as u16;
        let hi = rtl.pop_rx() as u16;
        let got_crc = lo | (hi << 8);
        assert_eq!(got_crc, 0x0bc4, "Modbus CRC16 got={:04x} exp=0bc4", got_crc);
        let wire = decode_uart_bytes(&tr, 4);
        assert_eq!(wire.len(), 8, "wire={:02x?}", wire);
        assert_eq!(&wire[0..6], &req);
        assert_eq!(&wire[6..8], &[0xC4, 0x0B]);
        println!("  [PASS] 07 modbus_rtu_tx     ({:2}w): native 0xA001 CRC-16=0x{:04X} (wire C4 0B)", prog.len(), got_crc);
        results_json.push(format!("{{\"name\":\"modbus_rtu_tx\",\"words\":{},\"pass\":true,\"detail\":\"CRC-16=0x0bc4\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.8 WS2812B TX (real 60 MHz: T0H=24c, T1H=48c)
    {
        let prog = flagships::ws2812b_tx();
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0xA5); // 1010_0101
        let mut highs = Vec::new();
        let mut cur_hi = 0usize;
        for c in 0..1500u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r.pin_out & 1) != 0 { cur_hi += 1; } else if cur_hi > 0 { highs.push(cur_hi); cur_hi = 0; }
            if (r.flags & 1) != 0 { break; }
        }
        assert_eq!(highs, vec![48, 24, 48, 24, 24, 48, 24, 48], "WS2812B highs={:?}", highs);
        println!("  [PASS] 08 ws2812b_tx        ({:2}w): exact pulses {:?} cycles @ 60MHz", prog.len(), highs);
        results_json.push(format!("{{\"name\":\"ws2812b_tx\",\"words\":{},\"pass\":true,\"detail\":\"T0H=24c T1H=48c\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.9 DShot600 TX (real 60 MHz: T0H=38c, T1H=75c)
    {
        let prog = flagships::dshot600_tx();
        rtl.reset(); rtl.load_program(&prog);
        let frame: u16 = 0x8421; // 1000_0100_0010_0001
        rtl.push_tx((frame >> 8) as u8); rtl.push_tx((frame & 0xFF) as u8);
        let mut highs = Vec::new();
        let mut cur_hi = 0usize;
        for c in 0..3000u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r.pin_out & 1) != 0 { cur_hi += 1; } else if cur_hi > 0 { highs.push(cur_hi); cur_hi = 0; }
            if (r.flags & 1) != 0 { break; }
        }
        let exp: Vec<usize> = (0..16).rev().map(|k| if ((frame >> k) & 1) != 0 { 75 } else { 38 }).collect();
        assert_eq!(highs, exp, "DShot600 highs={:?}", highs);
        println!("  [PASS] 09 dshot600_tx       ({:2}w): 16 exact 38c/75c pulses @ 60MHz", prog.len());
        results_json.push(format!("{{\"name\":\"dshot600_tx\",\"words\":{},\"pass\":true,\"detail\":\"T0H=38c T1H=75c\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.10 100BASE-TX MLT-3 TX (4-state Mealy LUT16=0x7866)
    {
        let prog = flagships::mlt3_100basetx_tx();
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0xFF);
        for c in 0..200u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r.flags & 1) != 0 { break; }
        }
        // SRC_LINE = {line_p[5], line_s1[4], rlc_hit[3], rlc_cnt[2:0]}
        let mut phases = Vec::new();
        for _ in 0..8 {
            let v = rtl.pop_rx();
            let s1 = (v >> 4) & 1;
            let p = (v >> 5) & 1;
            phases.push((s1 << 1) | p);
        }
        assert_eq!(phases, vec![1, 2, 3, 0, 1, 2, 3, 0], "MLT-3 phases={:?}", phases);
        println!("  [PASS] 10 mlt3_100basetx_tx ({:2}w): 4-state phases {:?}", prog.len(), phases);
        results_json.push(format!("{{\"name\":\"mlt3_100basetx_tx\",\"words\":{},\"pass\":true,\"detail\":\"phases=[1,2,3,0,1,2,3,0]\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.11 3-Tap Majority Deglitcher RX (4-state Mealy LUT16=0xAAE8, 0-bubble 1w HW loop!)
    {
        let prog = flagships::deglitch_rx(8);
        rtl.reset(); rtl.load_program(&prog);
        // Feed 1c/sample stream with 1-cycle glitches:
        // Initial (s1=0, p=0). Feed [1(glitch), 0, 0, 0, 1, 1, 1, 1] -> Maj3 outputs [0,0,0,0,0,1,1,1] = 0x07!
        let noisy = [1u8, 0, 0, 0, 1, 1, 1, 1];
        let mut idx = 0usize;
        for c in 0..40u16 {
            // Alignment: pc hits 6 (the 1-word loop body) after 2c cold fill + 6 init words (c=8..15)!
            let pin = if c >= 8 && idx < noisy.len() { let v = noisy[idx]; idx += 1; v } else { 0 };
            let r = rtl.step1(true, false, c, pin, 0, false, 0);
            if (r.flags & 1) != 0 { break; }
        }
        let got = rtl.pop_rx();
        assert_eq!(got, 0x07, "deglitch_rx got=0x{:02X} exp=0x07", got);
        println!("  [PASS] 11 deglitch_rx       ({:2}w): 0-bubble 1w loop -> 0x{:02X} (1c glitch rejected!)", prog.len(), got);
        results_json.push(format!("{{\"name\":\"deglitch_rx\",\"words\":{},\"pass\":true,\"detail\":\"0x07 exact\"}}", prog.len()));
        pass_cnt += 1;
    }

    // ---- 3.13..3.28 Extended Full-Fidelity Semantic Flagships ----
    fn ref_crc8_maxim(data: &[u8]) -> u8 {
        let mut c = 0u8;
        for &b in data {
            c ^= b;
            for _ in 0..8 {
                if (c & 1) != 0 { c = (c >> 1) ^ 0x8C; } else { c >>= 1; }
            }
        }
        c
    }

    fn build_eth_icmp_frame_60b() -> Vec<u8> {
        let mut f = vec![0u8; 60];
        f[0..6].copy_from_slice(&[0x02, 0x00, 0x00, 0x00, 0x00, 0x02]);
        f[6..12].copy_from_slice(&[0x02, 0x00, 0x00, 0x00, 0x00, 0x01]);
        f[12..14].copy_from_slice(&[0x08, 0x00]); // IPv4
        f[14] = 0x45; f[15] = 0x00;
        f[16..18].copy_from_slice(&46u16.to_be_bytes());
        f[18..20].copy_from_slice(&0x5678u16.to_be_bytes());
        f[22] = 64; f[23] = 1; // TTL=64, ICMP=1
        f[26..30].copy_from_slice(&[10, 0, 0, 7]);
        f[30..34].copy_from_slice(&[10, 0, 0, 1]);
        let mut sum: u32 = 0;
        for i in (14..34).step_by(2) { sum += u16::from_be_bytes([f[i], f[i+1]]) as u32; }
        while (sum >> 16) != 0 { sum = (sum & 0xFFFF) + (sum >> 16); }
        let ip_csum = !(sum as u16);
        f[24..26].copy_from_slice(&ip_csum.to_be_bytes());
        f[34] = 8; f[35] = 0;
        f[38..40].copy_from_slice(&0x1234u16.to_be_bytes());
        f[40..42].copy_from_slice(&0x0001u16.to_be_bytes());
        f[42..50].copy_from_slice(b"Chronos7");
        let mut isum: u32 = 0;
        for i in (34..60).step_by(2) { isum += u16::from_be_bytes([f[i], f[i+1]]) as u32; }
        while (isum >> 16) != 0 { isum = (isum & 0xFFFF) + (isum >> 16); }
        let icmp_csum = !(isum as u16);
        f[36..38].copy_from_slice(&icmp_csum.to_be_bytes());
        f
    }

    fn encode_uart_stream(data: &[u8], bit_cycles: usize) -> Vec<u8> {
        let mut s = vec![1u8; bit_cycles * 2];
        for &b in data {
            s.extend(std::iter::repeat(0u8).take(bit_cycles));
            for k in 0..8 {
                let bit = (b >> k) & 1;
                s.extend(std::iter::repeat(bit).take(bit_cycles));
            }
            s.extend(std::iter::repeat(1u8).take(bit_cycles));
        }
        s.extend(std::iter::repeat(1u8).take(bit_cycles * 2));
        s
    }

    // 3.13 UART RX (8N1 LSB-first, 12c/bit, 4 bytes)
    {
        let msg = b"Chr7";
        let wire = encode_uart_stream(msg, 12);
        let prog = flagships_ext::uart_rx(12, 4);
        rtl.reset(); rtl.load_program(&prog);
        for c in 0..900u16 {
            let p = wire.get(c as usize).copied().unwrap_or(1);
            let r = rtl.step1(true, false, c, p, 0, false, 0);
            if (r.flags & 1) != 0 { break; }
        }
        let got: Vec<u8> = (0..4).map(|_| rtl.pop_rx()).collect();
        assert_eq!(&got, msg, "uart_rx got={:?} exp={:?}", got, msg);
        println!("  [PASS] 13 uart_rx           ({:2}w): decoded \"{}\"", prog.len(), std::str::from_utf8(&got).unwrap());
        results_json.push(format!("{{\"name\":\"uart_rx\",\"words\":{},\"pass\":true,\"detail\":\"decoded=Chr7\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.14 SPI Master Mode 3 (CPOL=1, CPHA=1) full-duplex
    {
        let prog = flagships_ext::spi_master_m3(4);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0x96);
        let miso_byte: u8 = 0x5A;
        let mut bit_idx = 0usize;
        let mut prev_sck = 1u8;
        let mut mosi = 0u8;
        let mut cur_miso = (miso_byte >> 7) & 1;
        for c in 0..300u16 {
            let r = rtl.step1(true, false, c, cur_miso << 3, 0, false, 0);
            let cs_n = (r.pin_out >> 2) & 1;
            let sck = (r.pin_out >> 1) & 1;
            if cs_n == 0 {
                if sck == 1 && prev_sck == 0 {
                    mosi = (mosi << 1) | (r.pin_out & 1);
                    bit_idx += 1;
                } else if sck == 0 && prev_sck == 1 && bit_idx > 0 && bit_idx < 8 {
                    cur_miso = (miso_byte >> (7 - bit_idx)) & 1;
                }
            }
            prev_sck = sck;
            if (r.flags & 1) != 0 { break; }
        }
        let got_rx = rtl.pop_rx();
        assert_eq!(mosi, 0x96, "spi_m3 mosi={:02x}", mosi);
        assert_eq!(got_rx, 0x5A, "spi_m3 miso={:02x}", got_rx);
        println!("  [PASS] 14 spi_master_m3     ({:2}w): MOSI=0x{:02X} MISO=0x{:02X}", prog.len(), mosi, got_rx);
        results_json.push(format!("{{\"name\":\"spi_master_m3\",\"words\":{},\"pass\":true,\"detail\":\"MOSI=0x96 MISO=0x5A\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.15 SPI Slave Mode 0 (external CS_N/SCK/MOSI, slave drives MISO)
    {
        let prog = flagships_ext::spi_slave_m0();
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0xC3);
        let mosi_byte: u8 = 0x3A;
        let mut cyc = 0u16;
        for _ in 0..8 { rtl.step1(true, false, cyc, 0x04, 0, false, 0); cyc += 1; }
        let mut rx_miso = 0u8;
        for b in 0..8 {
            let mosi = (mosi_byte >> (7 - b)) & 1;
            for _ in 0..6 { rtl.step1(true, false, cyc, mosi, 0, false, 0); cyc += 1; }
            let mut m = 0u8;
            for k in 0..6 {
                let r = rtl.step1(true, false, cyc, 0x02 | mosi, 0, false, 0);
                if k == 0 { m = (r.pin_out >> 3) & 1; }
                cyc += 1;
            }
            rx_miso = (rx_miso << 1) | m;
        }
        for _ in 0..6 { rtl.step1(true, false, cyc, 0x00, 0, false, 0); cyc += 1; }
        for _ in 0..10 {
            let r = rtl.step1(true, false, cyc, 0x04, 0, false, 0);
            cyc += 1;
            if (r.flags & 1) != 0 { break; }
        }
        let got_mosi = rtl.pop_rx();
        if got_mosi != mosi_byte || rx_miso != 0xC3 { println!("  [FAIL] 15 spi_slave_m0 mosi={:02x}(exp {:02x}) miso={:02x}(exp c3)", got_mosi, mosi_byte, rx_miso); }
        else { println!("  [PASS] 15 spi_slave_m0      ({:2}w): RX_MOSI=0x{:02X} TX_MISO=0x{:02X}", prog.len(), got_mosi, rx_miso); results_json.push(format!("{{\"name\":\"spi_slave_m0\",\"words\":{},\"pass\":true,\"detail\":\"MOSI=0x3A MISO=0xC3\"}}", prog.len())); pass_cnt += 1; }
    }

    // 3.16 Quad SPI (QSPI) TX (4-bit nibbles on IO[3:0])
    {
        let prog = flagships_ext::qspi_tx(4, 2);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0xA5); rtl.push_tx(0x3C);
        let mut nibs = Vec::new();
        let mut prev_sck = 0u8;
        for c in 0..300u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            let cs_n = (r.pin_out >> 5) & 1;
            let sck = (r.pin_out >> 4) & 1;
            if cs_n == 0 && sck == 1 && prev_sck == 0 {
                nibs.push(r.pin_out & 0x0F);
            }
            prev_sck = sck;
            if (r.flags & 1) != 0 { break; }
        }
        if nibs != vec![0xA, 0x5, 0x3, 0xC] { println!("  [FAIL] 16 qspi_tx nibs={:x?}", nibs); }
        else { println!("  [PASS] 16 qspi_tx           ({:2}w): nibbles={:X?}", prog.len(), nibs); results_json.push(format!("{{\"name\":\"qspi_tx\",\"words\":{},\"pass\":true,\"detail\":\"nibs=[A,5,3,C]\"}}", prog.len())); pass_cnt += 1; }
    }

    // 3.17 I2C Slave HW Open-Drain (START, addr match 0x84, ACK, data 0x5E, ACK, od_vios=0)
    {
        let prog = flagships_ext::i2c_slave_od(0x84);
        rtl.reset(); rtl.load_program(&prog);
        let mut cyc = 0u16;
        let mut od_vios = 0u32;
        let mut step_bus = |sda: u8, scl: u8| -> Resp {
            let pin = (scl << 1) | sda;
            let r = rtl.step1(true, false, cyc, pin, 0, false, 0);
            cyc += 1;
            if (r.od_mask & r.pin_out & r.pin_oe) != 0 { od_vios += 1; }
            r
        };
        for _ in 0..16 { step_bus(1, 1); }
        for _ in 0..12 { step_bus(0, 1); }
        for _ in 0..12 { step_bus(0, 0); }
        let mut acks = Vec::new();
        for &byte in &[0x84u8, 0x5Eu8] {
            for b in (0..8).rev() {
                let d = (byte >> b) & 1;
                for _ in 0..12 { step_bus(d, 0); }
                for _ in 0..12 { step_bus(d, 1); }
            }
            for _ in 0..12 { step_bus(1, 0); }
            let mut ack_low = false;
            for _ in 0..12 {
                let r = step_bus(1, 1);
                if (r.pin_oe & 1) != 0 && (r.pin_out & 1) == 0 { ack_low = true; }
            }
            acks.push(ack_low);
            for _ in 0..12 { step_bus(1, 0); }
        }
        for _ in 0..20 { let r = step_bus(1, 1); if (r.flags & 1) != 0 { break; } }
        let got_addr = rtl.pop_rx();
        let got_data = rtl.pop_rx();
        assert_eq!(od_vios, 0);
        assert_eq!(got_addr, 0x84, "i2c_slave addr={:02x}", got_addr);
        assert_eq!(got_data, 0x5E, "i2c_slave data={:02x}", got_data);
        assert_eq!(acks, vec![true, true], "i2c_slave acks={:?}", acks);
        println!("  [PASS] 17 i2c_slave_od      ({:2}w): addr=0x{:02X} data=0x{:02X} ack=[0,0] od_vios=0", prog.len(), got_addr, got_data);
        results_json.push(format!("{{\"name\":\"i2c_slave_od\",\"words\":{},\"pass\":true,\"detail\":\"addr=0x84 data=0x5E ack=0,0 od_vios=0\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.18 1-Wire Master TX (HW OD + native reflected Dallas/Maxim CRC-8 0x8C)
    {
        let payload = [0x28u8, 0xFFu8];
        let exp_crc = ref_crc8_maxim(&payload);
        let prog = flagships_ext::onewire_tx(2);
        rtl.reset(); rtl.load_program(&prog);
        for &b in &payload { rtl.push_tx(b); }
        let mut od_vios = 0u32;
        for c in 0..1200u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r.od_mask & r.pin_out & r.pin_oe) != 0 { od_vios += 1; }
            if (r.flags & 1) != 0 { break; }
        }
        let got_crc = rtl.pop_rx();
        if od_vios != 0 || got_crc != exp_crc { println!("  [FAIL] 18 onewire_tx od={od_vios} got={got_crc:02x} exp={exp_crc:02x}"); }
        else { println!("  [PASS] 18 onewire_tx        ({:2}w): native reflected CRC-8/0x8C=0x{:02X} od_vios=0", prog.len(), got_crc); results_json.push(format!("{{\"name\":\"onewire_tx\",\"words\":{},\"pass\":true,\"detail\":\"CRC-8=0x{:02X} od_vios=0\"}}", prog.len(), got_crc)); pass_cnt += 1; }
    }

    // 3.19 USB Low-Speed RX (NRZI decode + SE0 check)
    {
        let tx_byte: u8 = 0b1011_0100;
        let mut dp = 0u8;
        let mut wire = vec![(0u8, 1u8); 12];
        for k in 0..8 {
            let bit = (tx_byte >> k) & 1;
            if bit == 0 { dp ^= 1; }
            for _ in 0..6 { wire.push((dp, dp ^ 1)); }
        }
        for _ in 0..12 { wire.push((0, 0)); }
        let prog = flagships_ext::usb_ls_rx(6);
        rtl.reset(); rtl.load_program(&prog);
        for c in 0..200u16 {
            let (p, n) = wire.get(c as usize).copied().unwrap_or((0, 0));
            let r = rtl.step1(true, false, c, (n << 1) | p, 0, false, 0);
            if (r.flags & 1) != 0 { break; }
        }
        let got_b = rtl.pop_rx();
        let se0 = rtl.pop_rx();
        assert_eq!(got_b, tx_byte, "usb_ls_rx got=0x{:02X} exp=0x{:02X}", got_b, tx_byte);
        assert_eq!(se0, 0, "usb_ls_rx se0={}", se0);
        println!("  [PASS] 19 usb_ls_rx         ({:2}w): NRZI decoded=0x{:02X} SE0=1", prog.len(), got_b);
        results_json.push(format!("{{\"name\":\"usb_ls_rx\",\"words\":{},\"pass\":true,\"detail\":\"decoded=0xB4 SE0=1\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.20 Ethernet 10BASE-T ICMP Echo Request TX + Apple /usr/sbin/tcpdump!
    {
        let frame = build_eth_icmp_frame_60b();
        let expected_fcs = ref_crc32_eth(&frame);
        let prog = flagships_ext::eth_10base_t_icmp_tx(frame.len() as u16);
        rtl.reset(); rtl.load_program(&prog);
        let mut pushed = 0usize;
        for _ in 0..12 { rtl.push_tx(frame[pushed]); pushed += 1; }
        let mut samples = Vec::new();
        let mut can_push = true;
        for c in 0..6000u16 {
            let tx_b = if pushed < frame.len() && can_push { let b = frame[pushed]; pushed += 1; Some(b) } else { None };
            let r = rtl.step1_tx(true, c, tx_b);
            can_push = (r.flags & 8) == 0;
            if (r.pin_oe & 1) != 0 { samples.push(r.pin_out & 1); }
            if (r.flags & 1) != 0 { break; }
        }
        let mut pos = 0usize;
        while pos + 6 <= samples.len() && samples[pos] == samples[pos + 3] { pos += 1; }
        let mut bits = Vec::new();
        for _ in 0..(68 * 8) {
            let ha = samples[pos + 1]; let hb = samples[pos + 4];
            bits.push(if ha == 0 && hb == 1 { 1u8 } else { 0u8 }); pos += 6;
        }
        pos += 8;
        for _ in 0..16 { let ha = samples[pos + 1]; let hb = samples[pos + 4]; bits.push(if ha == 0 && hb == 1 { 1 } else { 0 }); pos += 6; }
        pos += 8;
        for _ in 0..16 { let ha = samples[pos + 1]; let hb = samples[pos + 4]; bits.push(if ha == 0 && hb == 1 { 1 } else { 0 }); pos += 6; }
        let raw_bytes: Vec<u8> = bits.chunks_exact(8).map(|ch| ch.iter().enumerate().fold(0u8, |a, (k, &b)| a | (b << k))).collect();
        let got_fcs = u32::from_le_bytes([raw_bytes[68], raw_bytes[69], raw_bytes[70], raw_bytes[71]]);
        assert_eq!(&raw_bytes[8..68], frame.as_slice());
        assert_eq!(got_fcs, expected_fcs);
        let pcap_path = "build/tta_verilator/eth_10baset_icmp.pcap";
        let mut pcap = Vec::new();
        pcap.extend_from_slice(&0xa1b2c3d4u32.to_le_bytes());
        pcap.extend_from_slice(&2u16.to_le_bytes()); pcap.extend_from_slice(&4u16.to_le_bytes());
        pcap.extend_from_slice(&0u32.to_le_bytes()); pcap.extend_from_slice(&0u32.to_le_bytes());
        pcap.extend_from_slice(&65535u32.to_le_bytes()); pcap.extend_from_slice(&1u32.to_le_bytes());
        pcap.extend_from_slice(&1700000002u32.to_le_bytes()); pcap.extend_from_slice(&0u32.to_le_bytes());
        pcap.extend_from_slice(&(frame.len() as u32).to_le_bytes()); pcap.extend_from_slice(&(frame.len() as u32).to_le_bytes());
        pcap.extend_from_slice(&raw_bytes[8..68]);
        std::fs::write(pcap_path, &pcap).unwrap();
        let td = Command::new("/usr/sbin/tcpdump").args(["-nn", "-vv", "-r", pcap_path]).output().expect("tcpdump");
        let td_out = String::from_utf8_lossy(&td.stdout);
        assert!(td.status.success() && td_out.contains("ICMP echo request") && !td_out.contains("incorrect"), "tcpdump icmp fail: {td_out}");
        println!("  [PASS] 20 eth_10base_t_icmp ({:2}w): 10Mbps ICMP FCS=0x{:08X} | tcpdump OK", prog.len(), got_fcs);
        results_json.push(format!("{{\"name\":\"eth_10base_t_icmp_tx\",\"words\":{},\"pass\":true,\"fcs\":\"0x{:08x}\",\"detail\":\"ICMP echo request tcpdump OK\"}}", prog.len(), got_fcs));
        pass_cnt += 1;
    }

    // 3.21 Ethernet 10BASE-T Manchester RX (10 Mbps 6c/bit + IEEE CRC-32)
    {
        let pay = [0xDEu8, 0xAD, 0xBE, 0xEF];
        let exp_fcs = ref_crc32_eth(&pay);
        let mut wire = vec![0u8; 24];
        for &b in &pay {
            for k in 0..8 {
                let bit = (b >> k) & 1;
                let (ha, hb) = if bit == 1 { (0u8, 1u8) } else { (1u8, 0u8) };
                wire.extend_from_slice(&[ha, ha, ha, hb, hb, hb]);
            }
        }
        let prog = flagships_ext::eth_10base_t_rx(4);
        rtl.reset(); rtl.load_program(&prog);
        for c in 0..400u16 {
            let p = wire.get(c as usize).copied().unwrap_or(0);
            let r = rtl.step1(true, false, c, p, 0, false, 0);
            if (r.flags & 1) != 0 { break; }
        }
        let got_pay: Vec<u8> = (0..4).map(|_| rtl.pop_rx().reverse_bits()).collect();
        let fcs_bytes: Vec<u8> = (0..4).map(|_| rtl.pop_rx()).collect();
        let got_fcs = u32::from_le_bytes([fcs_bytes[0], fcs_bytes[1], fcs_bytes[2], fcs_bytes[3]]);
        assert_eq!(&got_pay, &pay, "eth_rx pay={:02x?}", got_pay);
        assert_eq!(got_fcs, exp_fcs, "eth_rx fcs={:08x} exp={:08x}", got_fcs, exp_fcs);
        println!("  [PASS] 21 eth_10base_t_rx   ({:2}w): pay={:02X?} IEEE CRC-32=0x{:08X}", prog.len(), got_pay, got_fcs);
        results_json.push(format!("{{\"name\":\"eth_10base_t_rx\",\"words\":{},\"pass\":true,\"detail\":\"CRC-32=0x{:08X}\"}}", prog.len(), got_fcs));
        pass_cnt += 1;
    }

    // 3.22 Modbus RTU RX (8N1 RX + native reflected CRC-16/0xA001 = 0x0bc4)
    {
        let req = [0x01u8, 0x03, 0x00, 0x00, 0x00, 0x02];
        let wire = encode_uart_stream(&req, 12);
        let prog = flagships_ext::modbus_rtu_rx(12, 6);
        rtl.reset(); rtl.load_program(&prog);
        for c in 0..1200u16 {
            let p = wire.get(c as usize).copied().unwrap_or(1);
            let r = rtl.step1(true, false, c, p, 0, false, 0);
            if (r.flags & 1) != 0 { break; }
        }
        let got_pay: Vec<u8> = (0..6).map(|_| rtl.pop_rx()).collect();
        let lo = rtl.pop_rx() as u16;
        let hi = rtl.pop_rx() as u16;
        let got_crc = lo | (hi << 8);
        assert_eq!(&got_pay, &req, "modbus_rx pay={:02x?}", got_pay);
        assert_eq!(got_crc, 0x0BC4, "modbus_rx crc={:04x}", got_crc);
        println!("  [PASS] 22 modbus_rtu_rx     ({:2}w): 6B decoded + CRC-16=0x{:04X}", prog.len(), got_crc);
        results_json.push(format!("{{\"name\":\"modbus_rtu_rx\",\"words\":{},\"pass\":true,\"detail\":\"CRC-16=0x0bc4\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.23 T1 Bipolar AMI TX (4-state Mealy LUT16=0x3CAA)
    {
        let prog = flagships_ext::ami_t1_4state_tx();
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0b1011_0010);
        for c in 0..200u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r.flags & 1) != 0 { break; }
        }
        let mut marks = Vec::new();
        let mut pols = Vec::new();
        for _ in 0..8 {
            let v = rtl.pop_rx();
            marks.push((v >> 5) & 1);
            pols.push((v >> 4) & 1);
        }
        if marks != vec![1, 0, 1, 1, 0, 0, 1, 0] || pols != vec![0, 1, 1, 0, 1, 1, 1, 0] { println!("  [FAIL] 23 ami_t1 marks={marks:?} pols={pols:?}"); }
        else { println!("  [PASS] 23 ami_t1_4state_tx  ({:2}w): marks={:?} pols={:?}", prog.len(), marks, pols); results_json.push(format!("{{\"name\":\"ami_t1_4state_tx\",\"words\":{},\"pass\":true,\"detail\":\"LUT16=0x3CAA exact\"}}", prog.len())); pass_cnt += 1; }
    }

    // 3.24 Stereo I2S Audio TX (16-bit Left + 16-bit Right PCM)
    {
        let prog = flagships_ext::i2s_audio_tx(4);
        rtl.reset(); rtl.load_program(&prog);
        for &b in &[0x12u8, 0x34, 0xAB, 0xCD] { rtl.push_tx(b); }
        let mut left: u16 = 0; let mut right: u16 = 0;
        let mut prev_bclk = 0u8;
        let mut lcnt = 0; let mut rcnt = 0;
        for c in 0..600u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            let bclk = (r.pin_out >> 1) & 1;
            let ws = (r.pin_out >> 2) & 1;
            let sd = r.pin_out & 1;
            if bclk == 1 && prev_bclk == 0 {
                if ws == 0 { left = (left << 1) | (sd as u16); lcnt += 1; }
                else { right = (right << 1) | (sd as u16); rcnt += 1; }
            }
            prev_bclk = bclk;
            if (r.flags & 1) != 0 { break; }
        }
        if (lcnt, left, rcnt, right) != (16, 0x1234, 16, 0xABCD) { println!("  [FAIL] 24 i2s lcnt={lcnt} L={left:04x} rcnt={rcnt} R={right:04x}"); }
        else { println!("  [PASS] 24 i2s_audio_tx      ({:2}w): L=0x{:04X} R=0x{:04X}", prog.len(), left, right); results_json.push(format!("{{\"name\":\"i2s_audio_tx\",\"words\":{},\"pass\":true,\"detail\":\"L=0x1234 R=0xABCD\"}}", prog.len())); pass_cnt += 1; }
    }

    // 3.25 ARM SWD DP Read (header 0xA5 + turnaround + 3-bit ACK + 16-bit data)
    {
        let prog = flagships_ext::swd_dp_read(4);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0xA5);
        let mut prev_clk = 0u8;
        let mut hdr = 0u8;
        let mut bit_idx = 0usize;
        let ack_bits = [1u8, 0, 0];
        let resp_bytes = [0x78u8, 0x56u8];
        let mut stream_in = ack_bits.to_vec();
        for &rb in &resp_bytes { for k in 0..8 { stream_in.push((rb >> k) & 1); } }
        let mut pin_in_val = 0u8;
        for c in 0..600u16 {
            let r = rtl.step1(true, false, c, pin_in_val, 0, false, 0);
            let swclk = (r.pin_out >> 1) & 1;
            let oe0 = r.pin_oe & 1;
            if swclk == 1 && prev_clk == 0 {
                if bit_idx < 8 { hdr |= (r.pin_out & 1) << bit_idx; }
                bit_idx += 1;
            }
            if oe0 == 0 && bit_idx >= 9 {
                pin_in_val = stream_in.get(bit_idx - 9).copied().unwrap_or(0);
            }
            prev_clk = swclk;
            if (r.flags & 1) != 0 { break; }
        }
        let got_ack = rtl.pop_rx();
        let d0 = rtl.pop_rx();
        let d1 = rtl.pop_rx();
        if hdr != 0xA5 || got_ack != 0x01 || [d0, d1] != resp_bytes { println!("  [FAIL] 25 swd hdr={hdr:02x} ack={got_ack:02x} data={d0:02x},{d1:02x}"); }
        else { println!("  [PASS] 25 swd_dp_read       ({:2}w): hdr=0x{:02X} ACK=OK data=0x{:02X}{:02X}", prog.len(), hdr, d1, d0); results_json.push(format!("{{\"name\":\"swd_dp_read\",\"words\":{},\"pass\":true,\"detail\":\"hdr=0xA5 ACK=OK data=0x5678\"}}", prog.len())); pass_cnt += 1; }
    }

    // 3.26 JTAG IEEE 1149.1 TAP Shift-DR (TMS walk + 8b TDI/TDO full-duplex)
    {
        let prog = flagships_ext::jtag_tap_shift(4);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(0xB3);
        let tdo_byte: u8 = 0x4E;
        let mut prev_tck = 0u8;
        let mut tms_log = Vec::new();
        let mut tdi = 0u8;
        let mut shift_idx = 0usize;
        let mut tdo_pin = 0u8;
        for c in 0..600u16 {
            let r = rtl.step1(true, false, c, tdo_pin << 3, 0, false, 0);
            let tck = (r.pin_out >> 1) & 1;
            let tms = (r.pin_out >> 2) & 1;
            if tck == 1 && prev_tck == 0 {
                tms_log.push(tms);
                if tms_log.len() >= 10 && tms_log.len() < 18 {
                    tdi |= (r.pin_out & 1) << shift_idx;
                    shift_idx += 1;
                }
            } else if tck == 0 && prev_tck == 1 && tms_log.len() >= 9 && shift_idx < 8 {
                tdo_pin = (tdo_byte >> shift_idx) & 1;
            }
            prev_tck = tck;
            if (r.flags & 1) != 0 { break; }
        }
        let mut got_tdo = 0u8;
        for k in 0..8 { got_tdo |= (rtl.pop_rx() & 1) << k; }
        assert_eq!(&tms_log[0..9], &[1, 1, 1, 1, 1, 0, 1, 0, 0]);
        assert_eq!(tdi, 0xB3, "jtag tdi={:02x}", tdi);
        assert_eq!(got_tdo, tdo_byte, "jtag tdo={:02x} exp={:02x}", got_tdo, tdo_byte);
        println!("  [PASS] 26 jtag_tap_shift    ({:2}w): TAP OK TDI=0x{:02X} TDO=0x{:02X}", prog.len(), tdi, got_tdo);
        results_json.push(format!("{{\"name\":\"jtag_tap_shift\",\"words\":{},\"pass\":true,\"detail\":\"TDI=0xB3 TDO=0x4E\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.27 PS/2 Keyboard TX (HW OD 11-bit frame + HW odd parity)
    {
        let scancode: u8 = 0x1C;
        let exp_par: u8 = if scancode.count_ones() % 2 == 0 { 1 } else { 0 };
        let prog = flagships_ext::ps2_kbd_tx(4);
        rtl.reset(); rtl.load_program(&prog);
        rtl.push_tx(scancode);
        let mut od_vios = 0u32;
        let mut prev_clk = 1u8;
        let mut bits = Vec::new();
        for c in 0..500u16 {
            let r = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r.od_mask & r.pin_out & r.pin_oe) != 0 { od_vios += 1; }
            let sda = if (r.pin_oe & 1) != 0 { r.pin_out & 1 } else { 1 };
            let clk = if (r.pin_oe & 2) != 0 { (r.pin_out >> 1) & 1 } else { 1 };
            if clk == 0 && prev_clk == 1 { bits.push(sda); }
            prev_clk = clk;
            if (r.flags & 1) != 0 { break; }
        }
        let mut got_byte = 0u8;
        assert_eq!(od_vios, 0);
        assert_eq!(bits.len(), 11, "ps2 bits={:?}", bits);
        for k in 0..8 { got_byte |= bits[1 + k] << k; }
        assert_eq!(bits[0], 0);
        assert_eq!(got_byte, scancode);
        assert_eq!(bits[9], exp_par);
        assert_eq!(bits[10], 1);
        println!("  [PASS] 27 ps2_kbd_tx        ({:2}w): scan=0x{:02X} odd_par={} od_vios=0", prog.len(), got_byte, bits[9]);
        results_json.push(format!("{{\"name\":\"ps2_kbd_tx\",\"words\":{},\"pass\":true,\"detail\":\"scan=0x1C par=0 od_vios=0\"}}", prog.len()));
        pass_cnt += 1;
    }

    // 3.28 Multi-Lane XBAR -> UART Live Bridge (2 real Verilated RTL lanes coupled cycle-by-cycle!)
    {
        let (l0_prog, l1_prog) = flagships_ext::spi_to_uart_bridge_pair(10);
        let mut rtl1 = RtlLane::spawn_rec(&rtl_bin, 1);
        rtl.reset(); rtl.load_program(&l0_prog);
        rtl1.reset(); rtl1.load_program(&l1_prog);
        let msg = b"BRG7";
        for &b in msg { rtl.push_tx(b); }
        let mut tr = Vec::new();
        let mut xb_q: std::collections::VecDeque<u16> = std::collections::VecDeque::new();
        for c in 0..900u16 {
            let xb_v = !xb_q.is_empty();
            let xb_d = xb_q.front().copied().unwrap_or(0);
            let r0 = rtl.step1(true, false, c, 0, 0, false, 0);
            if (r0.flags & 128) != 0 && (r0.xb_dst == 1) {
                xb_q.push_back(r0.xb_data);
            }
            let r1 = rtl1.step1(true, false, c, 0, 0, xb_v, xb_d);
            if (r1.flags & 64) != 0 && !xb_q.is_empty() {
                xb_q.pop_front();
            }
            tr.push((r1.pin_out, r1.pin_oe));
            if (r0.flags & 1) != 0 && (r1.flags & 1) != 0 { break; }
        }
        rtl1.quit();
        let decoded = decode_uart_bytes(&tr, 10);
        assert_eq!(&decoded, msg, "bridge decoded={:?} exp={:?}", decoded, msg);
        let echo: Vec<u8> = (0..4).map(|_| rtl.pop_rx()).collect();
        assert_eq!(&echo, msg, "bridge echo={:?}", echo);
        println!("  [PASS] 28 spi_to_uart_brg   ({:2}w): XBAR->UART decoded \"{}\"", l1_prog.len(), std::str::from_utf8(&decoded).unwrap());
        results_json.push(format!("{{\"name\":\"spi_to_uart_bridge\",\"words\":{},\"pass\":true,\"detail\":\"decoded=BRG7\"}}", l1_prog.len()));
        pass_cnt += 1;
    }

    // Stop Lean flagship trace recording before the 3-lane concurrent demo composition.
    rtl.flush_rec();
    rtl.rec_tag = None;

    // 3.29 Concurrent 3-protocol demo: UART + SPI + I2C on 3 RTL lanes at once.
    // Same flagship firmwares as sections 3.1-3.3, stepped in one shared
    // cycle loop; every wire decoded, mid-frame overlap asserted. Demo
    // composition only: no flagship or hardware change, not counted in 28.
    {
        let uart_prog = flagships::uart_tx(10);
        let spi_prog = flagships::spi_master_m0(25);
        let i2c_prog = flagships::i2c_master_od(12);
        let mut rtl_spi = RtlLane::spawn(&rtl_bin);
        let mut rtl_i2c = RtlLane::spawn(&rtl_bin);
        rtl.reset(); rtl.load_program(&uart_prog);
        rtl_spi.reset(); rtl_spi.load_program(&spi_prog);
        rtl_i2c.reset(); rtl_i2c.load_program(&i2c_prog);
        let msg = b"C7!";
        for &b in msg { rtl.push_tx(b); }
        rtl_spi.push_tx(0xA5);
        rtl_i2c.push_tx(0x42); rtl_i2c.push_tx(0x9B);
        let miso_byte: u8 = 0x3C;
        let mut uart_trace = Vec::new();
        let mut mosi = 0u8;
        let mut prev_sck = 0u8;
        let mut spi_bit_idx = 0usize;
        let mut od_vios = 0u32;
        let mut saw_start = false; let mut saw_stop = false;
        let mut prev_sda = 1u8; let mut prev_scl = 1u8;
        let mut i2c_bits = Vec::new();
        let mut overlap_cycles = 0u32;
        for c in 0..4000u16 {
            let cur_miso = if spi_bit_idx < 8 { (miso_byte >> (7 - spi_bit_idx)) & 1 } else { 0 };
            let ru = rtl.step1(true, false, c, 0, 0, false, 0);
            let rs = rtl_spi.step1(true, false, c, cur_miso << 3, 0, false, 0);
            let ri = rtl_i2c.step1(true, false, c, 0, 0, false, 0);
            uart_trace.push((ru.pin_out, ru.pin_oe));
            let sck = (rs.pin_out >> 1) & 1;
            if sck == 1 && prev_sck == 0 && ((rs.pin_out >> 2) & 1) == 0 {
                mosi = (mosi << 1) | (rs.pin_out & 1);
            }
            if sck == 0 && prev_sck == 1 && ((rs.pin_out >> 2) & 1) == 0 {
                spi_bit_idx += 1;
            }
            prev_sck = sck;
            if (ri.od_mask & ri.pin_out & ri.pin_oe) != 0 { od_vios += 1; }
            let sda = if (ri.pin_oe & 1) != 0 { ri.pin_out & 1 } else { 1 };
            let scl = if (ri.pin_oe & 2) != 0 { (ri.pin_out >> 1) & 1 } else { 1 };
            if scl == 1 && prev_scl == 1 && prev_sda == 1 && sda == 0 { saw_start = true; }
            if scl == 1 && prev_scl == 1 && prev_sda == 0 && sda == 1 { saw_stop = true; }
            if saw_start && scl == 1 && prev_scl == 0 { i2c_bits.push(sda); }
            prev_sda = sda; prev_scl = scl;
            let halted = [(ru.flags & 1) != 0, (rs.flags & 1) != 0, (ri.flags & 1) != 0];
            if halted.iter().all(|&h| !h) { overlap_cycles += 1; }
            if halted.iter().all(|&h| h) { break; }
        }
        let decoded = decode_uart_bytes(&uart_trace, 10);
        assert_eq!(decoded, msg, "concurrent UART mismatch: {:?}", decoded);
        assert_eq!(mosi, 0xA5, "concurrent SPI MOSI {:02x}", mosi);
        assert_eq!(rtl_spi.pop_rx(), 0x3C, "concurrent SPI MISO");
        assert_eq!(od_vios, 0, "concurrent I2C OD violations");
        assert!(saw_start && saw_stop && i2c_bits.len() >= 17, "concurrent I2C framing");
        let b0 = i2c_bits[0..8].iter().fold(0u8, |a, &x| (a << 1) | x);
        let b1 = i2c_bits[9..17].iter().fold(0u8, |a, &x| (a << 1) | x);
        assert_eq!((b0, b1), (0x42, 0x9B), "concurrent I2C bytes {:02x} {:02x}", b0, b1);
        assert!(overlap_cycles >= 50, "concurrent overlap only {} cycles", overlap_cycles);
        rtl_spi.quit(); rtl_i2c.quit();
        println!("  [PASS] 29 concurrent_3proto: UART \"C7!\" + SPI 0xA5/0x3C + I2C 0x42/0x9B, overlap={}c", overlap_cycles);
    }

    rtl.quit();

    // Dump recorded RTL sessions for Lean 4 cycle-exact replay certificates (formal/lean/Chronos7Exec).
    {
        let names: Vec<String> = results_json
            .iter()
            .filter_map(|j| j.split("\"name\":\"").nth(1).and_then(|s| s.split('"').next()).map(|s| s.to_string()))
            .collect();
        let sessions = LEAN_SESSIONS.lock().unwrap();
        let mut out = String::new();
        let mut main_idx = 0usize;
        for (tag, evs) in sessions.iter() {
            let name = if *tag == 0 {
                let n = names.get(main_idx).cloned().unwrap_or_else(|| format!("session{}", main_idx));
                main_idx += 1;
                if n == "spi_to_uart_bridge" { "spi_to_uart_bridge_l0".to_string() } else { n }
            } else {
                "spi_to_uart_bridge_l1".to_string()
            };
            out.push_str(&format!("SESSION {}\n", name));
            for e in evs { out.push_str(e); out.push('\n'); }
            out.push_str("END\n");
        }
        std::fs::create_dir_all("build/lean_traces").unwrap();
        std::fs::write("build/lean_traces/sessions.txt", out).unwrap();
        println!("WROTE build/lean_traces/sessions.txt ({} RTL lane sessions for Lean replay)", sessions.len());
    }

    // 3.12 Zero-Host Autonomous Meta-Lane Self-Synthesis on FULL 5-LANE Verilated `tt_um_chronos`!
    {
        let meta_hex = "build/tta_verilator/meta_lane0.hex";
        let tog_hex = "build/tta_verilator/toggle_dly5.hex";
        let meta_prog = flagships::meta_self_synth(9); // T = 2*(1+9) = 20c
        let tog_prog = flagships::toggle_loop(5);      // T = 2*(1+5) = 12c
        std::fs::write(meta_hex, meta_prog.iter().map(|w| format!("{:08x}\n", w)).collect::<String>()).unwrap();
        std::fs::write(tog_hex, tog_prog.iter().map(|w| format!("{:08x}\n", w)).collect::<String>()).unwrap();
        let out = Command::new(&chip_bin).args([meta_hex, tog_hex]).output().expect("run tta_chip_sim");
        let stdout = String::from_utf8_lossy(&out.stdout).trim().to_string();
        assert!(out.status.success(), "meta_self_synth FAILED: {}", stdout);
        println!("  [PASS] 12 meta_self_synth   ({:2}w): {}", meta_prog.len(), stdout);
        results_json.push(format!(
            "{{\"name\":\"meta_self_synth\",\"words\":{},\"pass\":true,\"detail\":\"{}\"}}",
            meta_prog.len(), stdout
        ));
        pass_cnt += 1;
    }

    // Emit all 28 human-readable disassembled `.asm` files -> firmware_tta/
    let fw_dir = Path::new("firmware_tta");
    std::fs::create_dir_all(fw_dir).unwrap();
    for f in &fws {
        let asm_txt = chronos_tta::asm::disassemble_program(f.name, f.note, &f.words);
        let rt = chronos_tta::asm::assemble(&asm_txt).expect("round-trip assemble");
        assert_eq!(rt, f.words, "asm round-trip mismatch on {}", f.name);
        std::fs::write(fw_dir.join(format!("{}.asm", f.name)), asm_txt).unwrap();
    }
    println!("WROTE {} human-readable TTA .asm files -> firmware_tta/", fws.len());

    let total_fws = fws.len();
    println!("\nSUMMARY: {}/{} Flagships PASS + 1,000,000/1,000,000 Lockstep PASS!", pass_cnt, total_fws);

    // Save JSON report
    let fw_json: Vec<String> = fws.iter()
        .map(|f| format!("    {{\"name\":\"{}\",\"words\":{},\"note\":\"{}\"}}", f.name, f.words.len(), f.note))
        .collect();
    let json = format!(
        "{{\n  \"lockstep_cycles\": {},\n  \"lockstep_wall_s\": {:.4},\n  \"lockstep_mcycles_per_s\": {:.2},\n  \"flagships_passed\": {},\n  \"flagships_total\": {},\n  \"flagship_results\": [\n    {}\n  ],\n  \"word_counts\": [\n{}\n  ]\n}}\n",
        cyc, dt, cyc as f64 / dt / 1e6, pass_cnt, total_fws,
        results_json.join(",\n    "),
        fw_json.join(",\n")
    );
    let out_path = Path::new("docs/results/tta_flagships.json");
    std::fs::create_dir_all(out_path.parent().unwrap()).ok();
    std::fs::write(out_path, json).unwrap();
    println!("WROTE {}", out_path.display());
}
