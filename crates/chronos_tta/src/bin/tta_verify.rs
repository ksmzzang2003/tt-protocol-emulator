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
        Self { child, stdin, stdout }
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
        self.send_cmd(Cmd { op: 0, ..Default::default() });
    }

    fn load_program(&mut self, words: &[u32]) {
        for (i, &w) in words.iter().enumerate() {
            self.send_cmd(Cmd { op: 1, u8_a: i as u8, word: w, ..Default::default() });
        }
    }

    fn push_tx(&mut self, b: u8) {
        self.send_cmd(Cmd { op: 2, u8_a: b, ..Default::default() });
    }

    fn pop_rx(&mut self) -> u8 {
        self.send_cmd(Cmd { op: 3, ..Default::default() });
        self.stdin.flush().unwrap();
        self.recv_resp().rx_byte
    }

    fn step_batch(&mut self, cmds: &[Cmd], out: &mut Vec<Resp>) {
        out.clear();
        for &c in cmds {
            self.send_cmd(c);
        }
        self.stdin.flush().unwrap();
        out.reserve(cmds.len());
        for _ in 0..cmds.len() {
            out.push(self.recv_resp());
        }
    }

    fn step1(&mut self, run_en: bool, lane_rst: bool, gcyc: u16, pin_in: u8, evt_in: u8, xb_v: bool, xb_d: u16) -> Resp {
        let flags = (run_en as u8) | ((lane_rst as u8) << 1) | ((xb_v as u8) << 2);
        self.send_cmd(Cmd { op: 4, u8_a: flags, pin_in, evt_in, gcyc, xb_data: xb_d, word: 0 });
        self.stdin.flush().unwrap();
        self.recv_resp()
    }

    fn step1_tx(&mut self, run_en: bool, gcyc: u16, tx_byte: Option<u8>) -> Resp {
        let (op, word) = match tx_byte {
            Some(b) => (6u8, b as u32),
            None => (4u8, 0u32),
        };
        self.send_cmd(Cmd { op, u8_a: run_en as u8, pin_in: 0, evt_in: 0, gcyc, xb_data: 0, word });
        self.stdin.flush().unwrap();
        self.recv_resp()
    }

    fn quit(mut self) {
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
    println!("=== Chronos-TTA 12 Flagship Assembled Word Counts ===");
    for f in &fws {
        println!("  {:20} {:3} words  | {}", f.name, f.words.len(), f.note);
    }

    // 2. 1,000,000-cycle Verilator <-> TtaLane lockstep diff
    print!("\n=== 1,000,000-Cycle Verilator <-> TtaLane Lockstep Diff ===\n  running... ");
    std::io::stdout().flush().unwrap();
    let (cyc, dt) = run_lockstep_1m(&rtl_bin).expect("lockstep failed");
    println!("PASS! {} cycles in {:.3}s ({:.2} Mcyc/s, 0 mismatches!)", cyc, dt, cyc as f64 / dt / 1e6);

    // 3. All 12/12 semantic flagship tests on ACTUAL Verilated RTL!
    println!("\n=== 12/12 Semantic Flagship Tests (Verilated RTL) ===");
    let mut rtl = RtlLane::spawn(&rtl_bin);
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

    rtl.quit();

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

    println!("\nSUMMARY: {}/12 Flagships PASS + 1,000,000/1,000,000 Lockstep PASS!", pass_cnt);

    // Save JSON report
    let fw_json: Vec<String> = fws.iter()
        .map(|f| format!("    {{\"name\":\"{}\",\"words\":{},\"note\":\"{}\"}}", f.name, f.words.len(), f.note))
        .collect();
    let json = format!(
        "{{\n  \"lockstep_cycles\": {},\n  \"lockstep_wall_s\": {:.4},\n  \"lockstep_mcycles_per_s\": {:.2},\n  \"flagships_passed\": {},\n  \"flagships_total\": 12,\n  \"flagship_results\": [\n    {}\n  ],\n  \"word_counts\": [\n{}\n  ]\n}}\n",
        cyc, dt, cyc as f64 / dt / 1e6, pass_cnt,
        results_json.join(",\n    "),
        fw_json.join(",\n")
    );
    let out_path = Path::new("docs/results/tta_flagships.json");
    std::fs::create_dir_all(out_path.parent().unwrap()).ok();
    std::fs::write(out_path, json).unwrap();
    println!("WROTE {}", out_path.display());
}
