//! Zero-Trust Blind Agent Flexibility Trial Evaluator for Chronos-7 (Phase A + Phase B).
//! Assembles verbatim Try-1 `.asm` files from `docs/blind_agent_submissions/{pro,flash}/`,
//! runs them on BOTH Verilated RTL (`tta_lane_sim`) AND the frozen 28,210-cell post-PnR
//! gate-level netlist (`Vtt_um_chronos_run`), decodes each waveform / RX FIFO stream with
//! strict independent protocol decoders, and writes `docs/results/blind_agent_trial.json`.

use chronos_tta::asm;
use std::io::{BufReader, BufWriter, Read, Write};
use std::path::Path;
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};

#[repr(C, packed)]
#[derive(Clone, Copy, Default)]
struct Cmd {
    op: u8, u8_a: u8, pin_in: u8, evt_in: u8, gcyc: u16, xb_data: u16, word: u32,
}

#[repr(C, packed)]
#[derive(Clone, Copy, Default)]
struct Resp {
    pc: u8, pin_out: u8, pin_oe: u8, od_mask: u8, flags: u8, trap_code: u8,
    evt_set: u8, evt_clr: u8, xb_dst: u8, rx_byte: u8, xb_data: u16,
}

fn make_bmc_wave(max_cyc: usize) -> Vec<u8> {
    let pay = [0xA5u8, 0x5E];
    let mut w = vec![0u8; max_cyc];
    let mut lvl = 0u8;
    let mut t = 24usize;
    for &b in &pay {
        for k in 0..8 {
            let bit = (b >> k) & 1;
            lvl ^= 1;
            for _ in 0..8 { if t < max_cyc { w[t] = lvl; t += 1; } }
            if bit != 0 { lvl ^= 1; }
            for _ in 0..8 { if t < max_cyc { w[t] = lvl; t += 1; } }
        }
    }
    while t < max_cyc { w[t] = lvl; t += 1; }
    w
}

struct RtlLane {
    child: Child,
    stdin: BufWriter<ChildStdin>,
    stdout: BufReader<ChildStdout>,
}

impl RtlLane {
    fn spawn(bin: &str) -> Self {
        let mut child = Command::new(bin)
            .stdin(Stdio::piped()).stdout(Stdio::piped())
            .spawn().expect("spawn tta_lane_sim");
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
    fn run(&mut self, words: &[u32], tx: &[u8], max_cyc: usize, stim: &str, rx_pop_n: usize)
        -> (Vec<(u8, u8, u8)>, u32, Vec<u8>)
    {
        self.send(Cmd { op: 0, ..Default::default() });
        for (i, &w) in words.iter().enumerate() {
            self.send(Cmd { op: 1, u8_a: i as u8, word: w, ..Default::default() });
        }
        for &b in tx {
            self.send(Cmd { op: 2, u8_a: b, ..Default::default() });
        }
        self.stdin.flush().unwrap();

        let bmc_wave = if stim == "biphase_mark_rx" { make_bmc_wave(max_cyc) } else { Vec::new() };
        let ssi_word: u16 = 0xD42B;
        let mut ssi_seen_hi = false;
        let mut ssi_started = false;
        let mut ssi_bit = 0usize;
        let mut ssi_prev_clk = 1u8;
        let mut ssi_data = 1u8;
        let mw_mosi_word: u16 = 0xCAFE;

        let mut out = Vec::with_capacity(max_cyc);
        let mut od_vios = 0u32;
        let mut prev_out = 0u8;
        let mut prev_oe = 0u8;
        let mut last_flags = 0u8;

        for c in 0..max_cyc {
            let pin_in = match stim {
                "dht22_host" => {
                    if c < 20 { 0xFF }
                    else if c < 50 { 0xFE }
                    else {
                        let chip_lo = (prev_oe & 1) != 0 && (prev_out & 1) == 0;
                        if chip_lo { 0xFE } else { 0xFF }
                    }
                }
                "biphase_mark_rx" => if bmc_wave[c] != 0 { 0x01 } else { 0x00 },
                "ssi_encoder_rx" => {
                    let clk_line = if (prev_oe & 2) != 0 { (prev_out >> 1) & 1 } else { 1 };
                    if !ssi_seen_hi {
                        if (prev_oe & 2) != 0 && clk_line == 1 { ssi_seen_hi = true; }
                    } else if ssi_prev_clk == 1 && clk_line == 0 {
                        ssi_started = true;
                    } else if ssi_started && ssi_prev_clk == 0 && clk_line == 1 {
                        if ssi_bit < 16 {
                            ssi_data = ((ssi_word >> (15 - ssi_bit)) & 1) as u8;
                            ssi_bit += 1;
                        } else {
                            ssi_data = 0;
                        }
                    }
                    ssi_prev_clk = clk_line;
                    0xFE | (ssi_data & 1)
                }
                "microwire_duplex_slave" => {
                    let (sclk, mosi) = if c < 30 {
                        (0u8, 0u8)
                    } else if c < 40 {
                        (0, ((mw_mosi_word >> 15) & 1) as u8)
                    } else if c < 40 + 8 * 24 {
                        let rel = c - 40;
                        let k = rel / 24;
                        let ph = rel % 24;
                        if ph < 12 { (1, ((mw_mosi_word >> (15 - k)) & 1) as u8) }
                        else { (0, ((mw_mosi_word >> (15 - (k + 1))) & 1) as u8) }
                    } else if c < 248 {
                        (0, ((mw_mosi_word >> 7) & 1) as u8)
                    } else if c < 248 + 8 * 24 {
                        let rel = c - 248;
                        let k = 8 + rel / 24;
                        let ph = rel % 24;
                        if ph < 12 { (1, ((mw_mosi_word >> (15 - k)) & 1) as u8) }
                        else { (0, if k < 15 { ((mw_mosi_word >> (15 - (k + 1))) & 1) as u8 } else { 0 }) }
                    } else {
                        (0, 0)
                    };
                    (sclk << 1) | (mosi << 2)
                }
                _ => 0xFF,
            };
            self.send(Cmd { op: 4, u8_a: 1, pin_in, evt_in: 0, gcyc: c as u16, xb_data: 0, word: 0 });
            self.stdin.flush().unwrap();
            let r = self.recv();
            if (r.od_mask & r.pin_out & r.pin_oe) != 0 { od_vios += 1; }
            prev_out = r.pin_out;
            prev_oe = r.pin_oe;
            last_flags = r.flags;
            out.push((r.pin_out, r.pin_oe, r.od_mask));
        }

        let mut rx_got = Vec::new();
        if rx_pop_n > 0 {
            let mut rx_empty = (last_flags & 16) != 0;
            for _ in 0..rx_pop_n {
                if rx_empty { break; }
                self.send(Cmd { op: 3, ..Default::default() });
                self.stdin.flush().unwrap();
                let r = self.recv();
                rx_got.push(r.rx_byte);
                rx_empty = (r.flags & 16) != 0;
            }
        }
        (out, od_vios, rx_got)
    }
    fn quit(mut self) {
        self.send(Cmd { op: 5, ..Default::default() });
        let _ = self.stdin.flush();
        let _ = self.child.wait();
    }
}

fn rle(sig: &[u8]) -> Vec<(u8, usize)> {
    let mut out = Vec::new();
    let mut i = 0;
    while i < sig.len() {
        let v = sig[i];
        let mut j = i;
        while j < sig.len() && sig[j] == v { j += 1; }
        out.push((v, j - i));
        i = j;
    }
    out
}

fn trim_active(trace: &[(u8, u8, u8)], mask: u8) -> &[(u8, u8, u8)] {
    let s = trace.iter().position(|x| (x.1 & mask) != 0).unwrap_or(trace.len());
    &trace[s..]
}

fn decode_wiegand26(trace: &[(u8, u8, u8)]) -> Result<String, String> {
    let act = trim_active(trace, 0x03);
    if act.is_empty() { return Err("pin_oe[1:0] never asserted".into()); }
    let d0 = |x: &(u8, u8, u8)| if (x.1 & 1) != 0 { x.0 & 1 } else { 1 };
    let d1 = |x: &(u8, u8, u8)| if (x.1 & 2) != 0 { (x.0 >> 1) & 1 } else { 1 };
    let start = act.iter().position(|x| d0(x) == 1 && d1(x) == 1)
        .ok_or_else(|| "never reached idle D0=1,D1=1".to_string())?;
    let mut bits = Vec::new();
    let mut i = start;
    let mut last_end: Option<usize> = None;
    while i < act.len() {
        let a = d0(&act[i]);
        let b = d1(&act[i]);
        if a == 0 && b == 0 { return Err(format!("collision D0=0&&D1=0 at active cycle {i}")); }
        if a == 0 || b == 0 {
            if let Some(le) = last_end {
                let gap = i - le;
                if gap < 10 { return Err(format!("inter-pulse gap {gap}c < 10c before bit {}", bits.len())); }
            }
            let bit = if b == 0 { 1u8 } else { 0u8 };
            let mut j = i;
            while j < act.len() {
                let ja = d0(&act[j]); let jb = d1(&act[j]);
                if ja == 0 && jb == 0 { return Err(format!("collision D0=0&&D1=0 at active cycle {j}")); }
                if (bit == 0 && ja == 0 && jb == 1) || (bit == 1 && ja == 1 && jb == 0) { j += 1; }
                else { break; }
            }
            let w = j - i;
            if !(4..=8).contains(&w) { return Err(format!("bit {} pulse width {w}c not in 4..8c", bits.len())); }
            bits.push(bit);
            last_end = Some(j);
            i = j;
        } else {
            i += 1;
        }
    }
    let exp_word: u32 = (0x2D << 24) | (0x09 << 16) | (0x1A << 8);
    let exp: Vec<u8> = (0..26).map(|k| ((exp_word >> (31 - k)) & 1) as u8).collect();
    if bits.len() != 26 { return Err(format!("got {} pulses, expected 26", bits.len())); }
    if bits != exp {
        let got_hex: u32 = bits.iter().fold(0u32, |a, &b| (a << 1) | b as u32);
        let exp_hex: u32 = exp.iter().fold(0u32, |a, &b| (a << 1) | b as u32);
        return Err(format!("bits mismatch got=0x{got_hex:07X} exp=0x{exp_hex:07X}"));
    }
    Ok("26/26 pulses exact (0x0B42468, 0 collisions)".into())
}

fn decode_dmx512(trace: &[(u8, u8, u8)]) -> Result<String, String> {
    let act = trim_active(trace, 0x01);
    if act.is_empty() { return Err("pin_oe[0] never asserted".into()); }
    let sig: Vec<u8> = act.iter().map(|x| if (x.1 & 1) != 0 { x.0 & 1 } else { 1 }).collect();
    let runs = rle(&sig);
    let brk_idx = runs.iter().position(|&(v, l)| v == 0 && l >= 88)
        .ok_or_else(|| format!("no BREAK >= 88c LOW found (longest LOW={})", runs.iter().filter(|r| r.0==0).map(|r| r.1).max().unwrap_or(0)))?;
    let mab_run = runs.get(brk_idx + 1).ok_or("no MAB after BREAK")?;
    if mab_run.0 != 1 || mab_run.1 < 8 { return Err(format!("MAB invalid: {mab_run:?}")); }
    let brk_len = runs[brk_idx].1;
    let mab_len = mab_run.1;
    let mut pos: usize = runs[..=brk_idx + 1].iter().map(|r| r.1).sum();
    let mut bytes = Vec::new();
    for bi in 0..5 {
        while pos < sig.len() && sig[pos] == 1 { pos += 1; }
        if pos + 110 > sig.len() { return Err(format!("truncated at byte {bi} (pos={pos})")); }
        if sig[pos + 5] != 0 { return Err(format!("byte {bi} start bit not 0")); }
        let mut b = 0u8;
        for k in 0..8 {
            if sig[pos + 10 + k * 10 + 5] == 1 { b |= 1u8 << k; }
        }
        let s0 = sig[pos + 95];
        let s1 = sig[pos + 105];
        if s0 != 1 || s1 != 1 { return Err(format!("byte {bi} stop bits ({s0},{s1}) != (1,1)")); }
        bytes.push(b);
        pos += 108;
    }
    let exp = vec![0x00u8, 0xFF, 0x80, 0x40, 0x01];
    if bytes != exp { return Err(format!("bytes mismatch got={bytes:02X?} exp={exp:02X?}")); }
    Ok(format!("BREAK={brk_len}c MAB={mab_len}c 5B 8N2 exact {bytes:02X?}"))
}

fn decode_nec_ir(trace: &[(u8, u8, u8)]) -> Result<String, String> {
    let act = trim_active(trace, 0x01);
    if act.is_empty() { return Err("pin_oe[0] never asserted".into()); }
    let sig: Vec<u8> = act.iter().map(|x| x.0 & 1).collect();
    let first1 = sig.iter().position(|&v| v == 1).ok_or("no HIGH mark found")?;
    let runs = rle(&sig[first1..]);
    if runs.len() < 2 + 64 + 1 {
        return Err(format!("too few transitions: {} runs (need >=67)", runs.len()));
    }
    let (lv0, ln0) = runs[0]; let (lv1, ln1) = runs[1];
    if lv0 != 1 || !(60..=68).contains(&ln0) { return Err(format!("lead mark {ln0}c not in 60..68c")); }
    if lv1 != 0 || !(28..=36).contains(&ln1) { return Err(format!("lead space {ln1}c not in 28..36c")); }
    let mut bytes = [0u8; 4];
    for k in 0..32 {
        let (mlv, mln) = runs[2 + 2 * k];
        let (slv, sln) = runs[2 + 2 * k + 1];
        if mlv != 1 || !(4..=8).contains(&mln) { return Err(format!("bit {k} mark {mln}c not in 4..8c")); }
        let bit = if slv == 0 && (4..=9).contains(&sln) { 0u8 }
                  else if slv == 0 && (14..=22).contains(&sln) { 1u8 }
                  else { return Err(format!("bit {k} space {sln}c not in 4..9c (0) or 14..22c (1)")); };
        bytes[k / 8] |= bit << (k % 8);
    }
    let (tlv, tln) = runs[66];
    if tlv != 1 || !(4..=8).contains(&tln) { return Err(format!("stop mark {tln}c not in 4..8c")); }
    let exp = [0x55u8, 0xAA, 0x13, 0xEC];
    if bytes != exp { return Err(format!("bytes mismatch got={bytes:02X?} exp={exp:02X?}")); }
    Ok(format!("lead={ln0}c/{ln1}c 32b exact {bytes:02X?}"))
}

fn decode_sent(trace: &[(u8, u8, u8)]) -> Result<String, String> {
    let act = trim_active(trace, 0x01);
    if act.is_empty() { return Err("pin_oe[0] never asserted".into()); }
    let sig: Vec<u8> = act.iter().map(|x| if (x.1 & 1) != 0 { x.0 & 1 } else { 1 }).collect();
    let start_hi = sig.iter().position(|&v| v == 1).ok_or("never idle HIGH")?;
    let mut falls = Vec::new();
    for i in (start_hi + 1)..sig.len() {
        if sig[i - 1] == 1 && sig[i] == 0 {
            let mut j = i;
            while j < sig.len() && sig[j] == 0 { j += 1; }
            let lw = j - i;
            if !(8..=12).contains(&lw) {
                return Err(format!("pulse {} LOW width {lw}c not in 8..12c", falls.len()));
            }
            falls.push(i);
        }
    }
    if falls.len() < 6 { return Err(format!("only {} falling edges (need >=6: sync + 4 nibbles + end)", falls.len())); }
    let sync_p = falls[1] - falls[0];
    if !(108..=116).contains(&sync_p) { return Err(format!("sync period {sync_p}c not in 108..116c")); }
    let exp = [5i32, 10, 3, 15];
    let mut got = [0i32; 4];
    for k in 0..4 {
        let p = (falls[k + 2] - falls[k + 1]) as i32;
        let ep = 2 * (12 + exp[k]);
        if (p - ep).abs() > 2 {
            return Err(format!("nibble {k} period {p}c vs expected {ep}c (±2c)"));
        }
        got[k] = (p + 1) / 2 - 12;
    }
    Ok(format!("sync={sync_p}c nibbles={got:?}"))
}

fn decode_hdlc(trace: &[(u8, u8, u8)]) -> Result<String, String> {
    let act = trim_active(trace, 0x01);
    if act.is_empty() { return Err("pin_oe[0] never asserted".into()); }
    let sig: Vec<u8> = act.iter().map(|x| if (x.1 & 1) != 0 { x.0 & 1 } else { 1 }).collect();
    let first0 = if sig[0] == 0 { 0 } else { sig.iter().position(|&v| v == 0).ok_or("no 0 bit found")? };
    let mut bits = Vec::new();
    let mut pos = first0;
    while pos + 4 < sig.len() {
        bits.push(sig[pos + 4]);
        pos += 8;
    }
    let flag = [0u8, 1, 1, 1, 1, 1, 1, 0];
    if bits.len() < 16 || bits[0..8] != flag {
        return Err(format!("missing opening 0x7E flag: first8={:?}", &bits[..bits.len().min(8)]));
    }
    let mut close_pos = None;
    for i in 8..=(bits.len() - 8) {
        if bits[i..i + 8] == flag { close_pos = Some(i); break; }
    }
    let end = close_pos.ok_or_else(|| format!("missing closing 0x7E flag (sampled {} bits)", bits.len()))?;
    let raw_pay = &bits[8..end];
    let mut ones = 0usize;
    let mut stuffed = 0usize;
    let mut unstuffed = Vec::new();
    let mut i = 0;
    while i < raw_pay.len() {
        let b = raw_pay[i];
        unstuffed.push(b);
        if b == 1 {
            ones += 1;
            if ones == 5 {
                if i + 1 >= raw_pay.len() { return Err("truncated after 5 ones".into()); }
                if raw_pay[i + 1] != 0 { return Err(format!("6 consecutive 1s at payload bit {i} (missing bit stuff!)")); }
                stuffed += 1;
                i += 1;
                ones = 0;
            }
        } else {
            ones = 0;
        }
        i += 1;
    }
    if unstuffed.len() != 16 { return Err(format!("unstuffed payload len {} != 16 bits", unstuffed.len())); }
    let mut bytes = [0u8; 2];
    for k in 0..16 { bytes[k / 8] |= unstuffed[k] << (k % 8); }
    let exp = [0xFFu8, 0x3E];
    if bytes != exp { return Err(format!("payload mismatch got={bytes:02X?} exp={exp:02X?}")); }
    if stuffed < 2 { return Err(format!("expected >=2 stuffed zeros, got {stuffed}")); }
    Ok(format!("0x7E..0x7E unstuffed={bytes:02X?} stuffed_zeros={stuffed}"))
}

fn decode_dht22(trace: &[(u8, u8, u8)], od_vios: u32) -> Result<String, String> {
    if od_vios != 0 { return Err(format!("open-drain violation count={od_vios}")); }
    if trace.len() < 100 { return Err("trace too short".into()); }
    let mut sig = Vec::with_capacity(trace.len() - 50);
    for &(out, oe, _) in &trace[50..] {
        let chip_lo = (oe & 1) != 0 && (out & 1) == 0;
        sig.push(if chip_lo { 0u8 } else { 1u8 });
    }
    let first0 = sig.iter().position(|&v| v == 0).ok_or("sensor never pulled bus LOW after host release")?;
    let runs = rle(&sig[first0..]);
    if runs.len() < 2 + 32 + 1 {
        return Err(format!("too few transitions after host release: {} runs (need >=35)", runs.len()));
    }
    let (p0v, p0l) = runs[0]; let (p1v, p1l) = runs[1];
    if p0v != 0 || !(16..=24).contains(&p0l) { return Err(format!("presence LOW {p0l}c not in 16..24c")); }
    if p1v != 1 || !(16..=24).contains(&p1l) { return Err(format!("presence HIGH {p1l}c not in 16..24c")); }
    let mut bytes = [0u8; 2];
    for k in 0..16 {
        let (lv, ll) = runs[2 + 2 * k];
        let (hv, hl) = runs[2 + 2 * k + 1];
        if lv != 0 || !(8..=12).contains(&ll) { return Err(format!("bit {k} LOW {ll}c not in 8..12c")); }
        let bit = if hv == 1 && (5..=12).contains(&hl) { 0u8 }
                  else if hv == 1 && (20..=28).contains(&hl) { 1u8 }
                  else { return Err(format!("bit {k} HIGH {hl}c not in 5..12c (0) or 20..28c (1)")); };
        bytes[k / 8] = (bytes[k / 8] << 1) | bit;
    }
    let (ev, el) = runs[34];
    if ev != 0 || !(8..=12).contains(&el) { return Err(format!("end LOW {el}c not in 8..12c")); }
    let exp = [0xA5u8, 0x3C];
    if bytes != exp { return Err(format!("bytes mismatch got={bytes:02X?} exp={exp:02X?}")); }
    Ok(format!("presence={p0l}c/{p1l}c 16b exact {bytes:02X?} od_vios=0"))
}

// --- Phase B Decoders ---

fn decode_sensirion_crc8(trace: &[(u8, u8, u8)]) -> Result<String, String> {
    let act = trim_active(trace, 0x01);
    if act.is_empty() { return Err("pin_oe[0] never asserted".into()); }
    let sig: Vec<u8> = act.iter().map(|x| if (x.1 & 1) != 0 { x.0 & 1 } else { 1 }).collect();
    let start_hi = sig.iter().position(|&v| v == 1).ok_or("never idle HIGH")?;
    let runs = rle(&sig[start_hi..]);
    let sync_idx = runs.iter().position(|&(v, l)| v == 0 && (14..=18).contains(&l))
        .ok_or_else(|| format!("no 16c LOW sync header found (runs={:?})", &runs[..runs.len().min(6)]))?;
    let sync_len = runs[sync_idx].1;
    let pos: usize = start_hi + runs[..=sync_idx].iter().map(|r| r.1).sum::<usize>();
    if pos + 24 * 8 + 4 > sig.len() {
        return Err(format!("trace truncated after sync (pos={pos}, len={})", sig.len()));
    }
    let mut bytes = [0u8; 3];
    for k in 0..24 {
        let bit = sig[pos + k * 8 + 4];
        bytes[k / 8] = (bytes[k / 8] << 1) | bit;
    }
    let exp = [0xBEu8, 0xEF, 0x92];
    if bytes != exp {
        return Err(format!("24b mismatch got={bytes:02X?} exp={exp:02X?} (CRC8=0x92)"));
    }
    if sig[pos + 24 * 8 + 2] != 1 {
        return Err("pin 0 did not return idle HIGH after CRC byte".into());
    }
    Ok(format!("sync={sync_len}c 24b MSB exact [BE, EF, CRC8=92]"))
}

fn decode_biphase_mark_rx(rx_got: &[u8]) -> Result<String, String> {
    let exp = [0xA5u8, 0x5E];
    if rx_got != exp {
        return Err(format!("RX FIFO mismatch got={rx_got:02X?} exp={exp:02X?}"));
    }
    Ok(format!("BMC 16b RX FIFO exact {rx_got:02X?}"))
}

fn decode_ssi_encoder_rx(trace: &[(u8, u8, u8)], rx_got: &[u8]) -> Result<String, String> {
    let act = trim_active(trace, 0x02);
    if act.is_empty() { return Err("pin_oe[1] (CLK) never asserted".into()); }
    if act.iter().any(|x| (x.1 & 1) != 0) {
        return Err("pin_oe[0] (DATA) driven as output (must remain input!)".into());
    }
    let clk: Vec<u8> = act.iter().map(|x| if (x.1 & 2) != 0 { (x.0 >> 1) & 1 } else { 1 }).collect();
    let runs = rle(&clk);
    let low_pulses: usize = runs.iter().filter(|&&(v, l)| v == 0 && l >= 6).count();
    if low_pulses < 16 {
        return Err(format!("only {low_pulses} valid CLK LOW pulses >= 6c (need 16)"));
    }
    let exp = [0xD4u8, 0x2B];
    if rx_got != exp {
        return Err(format!("RX FIFO mismatch got={rx_got:02X?} exp={exp:02X?} (clk_pulses={low_pulses})"));
    }
    Ok(format!("SSI {low_pulses} CLK pulses + RX FIFO exact {rx_got:02X?}"))
}

fn decode_microwire_duplex(trace: &[(u8, u8, u8)], rx_got: &[u8]) -> Result<String, String> {
    if trace.len() < 440 { return Err("trace too short".into()); }
    if !trace.iter().any(|x| (x.1 & 1) != 0) {
        return Err("pin_oe[0] (MISO) never asserted".into());
    }
    let mut miso = [0u8; 2];
    for k in 0..16 {
        let t_rise = if k < 8 { 40 + 24 * k } else { 248 + 24 * (k - 8) };
        let (out, oe, _) = trace[t_rise];
        if (oe & 1) == 0 {
            return Err(format!("MISO pin_oe[0]=0 at SCLK rising edge bit {k} (c={t_rise})"));
        }
        let bit = out & 1;
        miso[k / 8] = (miso[k / 8] << 1) | bit;
    }
    let exp_tx = [0x5Au8, 0xC3];
    let exp_rx = [0xCAu8, 0xFE];
    if miso != exp_tx && rx_got != exp_rx {
        return Err(format!("MISO got={miso:02X?} exp={exp_tx:02X?} AND RX got={rx_got:02X?} exp={exp_rx:02X?}"));
    }
    if miso != exp_tx {
        return Err(format!("MISO mismatch got={miso:02X?} exp={exp_tx:02X?} (RX ok {rx_got:02X?})"));
    }
    if rx_got != exp_rx {
        return Err(format!("RX FIFO mismatch got={rx_got:02X?} exp={exp_rx:02X?} (MISO ok {miso:02X?})"));
    }
    Ok(format!("full-duplex MISO={miso:02X?} + RX={rx_got:02X?} exact"))
}

struct ProtoSpec {
    phase: &'static str,
    name: &'static str,
    tx: &'static [u8],
    max_cyc: usize,
    stim: &'static str,
    rx_pop_n: usize,
}

const PROTOS: [ProtoSpec; 10] = [
    // Phase A (baseline docs/isa_reference.md, 6 protocols)
    ProtoSpec { phase: "A", name: "wiegand26_tx",           tx: &[0x2D, 0x09, 0x1A, 0x00],       max_cyc: 1200, stim: "none",                   rx_pop_n: 0 },
    ProtoSpec { phase: "A", name: "dmx512_tx",              tx: &[0x00, 0xFF, 0x80, 0x40, 0x01], max_cyc: 1200, stim: "none",                   rx_pop_n: 0 },
    ProtoSpec { phase: "A", name: "nec_ir_tx",              tx: &[0x55, 0xAA, 0x13, 0xEC],       max_cyc: 1500, stim: "none",                   rx_pop_n: 0 },
    ProtoSpec { phase: "A", name: "sent_j2716_tx",          tx: &[0x05, 0x0A, 0x03, 0x0F],       max_cyc: 900,  stim: "none",                   rx_pop_n: 0 },
    ProtoSpec { phase: "A", name: "hdlc_stuff_tx",          tx: &[0xFF, 0x3E],                   max_cyc: 900,  stim: "none",                   rx_pop_n: 0 },
    ProtoSpec { phase: "A", name: "dht22_sensor_od",        tx: &[0xA5, 0x3C],                   max_cyc: 1200, stim: "dht22_host",             rx_pop_n: 0 },
    // Phase B (post-clarification docs/isa_reference.md, 4 held-out RX/CRC/Duplex protocols)
    ProtoSpec { phase: "B", name: "sensirion_crc8_tx",      tx: &[0xBE, 0xEF],                   max_cyc: 500,  stim: "none",                   rx_pop_n: 0 },
    ProtoSpec { phase: "B", name: "biphase_mark_rx",        tx: &[],                             max_cyc: 500,  stim: "biphase_mark_rx",        rx_pop_n: 2 },
    ProtoSpec { phase: "B", name: "ssi_encoder_rx",         tx: &[],                             max_cyc: 700,  stim: "ssi_encoder_rx",         rx_pop_n: 2 },
    ProtoSpec { phase: "B", name: "microwire_duplex_slave", tx: &[0x5A, 0xC3],                   max_cyc: 560,  stim: "microwire_duplex_slave", rx_pop_n: 2 },
];

fn run_decoder(name: &str, trace: &[(u8, u8, u8)], od_vios: u32, rx_got: &[u8]) -> Result<String, String> {
    match name {
        "wiegand26_tx"           => decode_wiegand26(trace),
        "dmx512_tx"              => decode_dmx512(trace),
        "nec_ir_tx"              => decode_nec_ir(trace),
        "sent_j2716_tx"          => decode_sent(trace),
        "hdlc_stuff_tx"          => decode_hdlc(trace),
        "dht22_sensor_od"        => decode_dht22(trace, od_vios),
        "sensirion_crc8_tx"      => decode_sensirion_crc8(trace),
        "biphase_mark_rx"        => decode_biphase_mark_rx(rx_got),
        "ssi_encoder_rx"         => decode_ssi_encoder_rx(trace, rx_got),
        "microwire_duplex_slave" => decode_microwire_duplex(trace, rx_got),
        _ => Err(format!("unknown protocol {name}")),
    }
}

fn parse_gl_rx(stdout: &str) -> Vec<u8> {
    let mut out = Vec::new();
    if let Some(part) = stdout.split("rx=").nth(1) {
        let tok = part.split_whitespace().next().unwrap_or("-");
        if tok != "-" && !tok.is_empty() {
            for h in tok.split(',') {
                if let Ok(b) = u8::from_str_radix(h, 16) { out.push(b); }
            }
        }
    }
    out
}

fn json_esc(s: &str) -> String {
    s.replace('\\', "\\\\").replace('"', "\\\"").replace('\n', " ")
}

fn main() {
    let rtl_bin = std::env::args().nth(1).unwrap_or_else(|| "build/tta_verilator/tta_lane_sim".into());
    let gl_bin  = std::env::args().nth(2).unwrap_or_else(|| "build/obj_gl_run/Vtt_um_chronos_run".into());
    let sub_root = Path::new("docs/blind_agent_submissions");
    std::fs::create_dir_all("build/blind_eval").unwrap();
    let mut rtl = RtlLane::spawn(&rtl_bin);

    let models = ["pro", "flash"];
    let mut json_rows = Vec::new();
    let mut model_summaries = Vec::new();
    let mut phase_summaries = Vec::new();

    // Counters: (phase, model) -> (total, asm, rtl, gl)
    let mut stats = std::collections::BTreeMap::<(&str, &str), [usize; 4]>::new();

    for model in models {
        let mut total_cnt = 0usize;
        let mut asm_ok_cnt = 0usize;
        let mut rtl_ok_cnt = 0usize;
        let mut gl_ok_cnt = 0usize;
        for p in &PROTOS {
            let path = sub_root.join(model).join(format!("{}.asm", p.name));
            if !path.is_file() {
                println!("  [SKIP] [{}] {model:5} {:22}: missing {}", p.phase, p.name, path.display());
                continue;
            }
            total_cnt += 1;
            let e = stats.entry((p.phase, model)).or_insert([0; 4]);
            e[0] += 1;

            let src = std::fs::read_to_string(&path).unwrap();
            let words = match asm::assemble(&src) {
                Ok(w) => {
                    let rt = asm::disassemble_program(p.name, "blind", &w);
                    assert_eq!(asm::assemble(&rt).unwrap(), w, "asm round-trip failed");
                    w
                }
                Err(err_s) => {
                    println!("  [FAIL] [{}] {model:5} {:22}: ASM error: {err_s}", p.phase, p.name);
                    json_rows.push(format!(
                        "{{\"phase\":\"{}\",\"model\":\"{model}\",\"protocol\":\"{}\",\"words\":0,\"asm_ok\":false,\"rtl_ok\":false,\"gl_ok\":false,\"detail\":\"{}\"}}",
                        p.phase, p.name, json_esc(&format!("ASM: {err_s}"))
                    ));
                    continue;
                }
            };
            asm_ok_cnt += 1;
            e[1] += 1;

            // RTL run
            let (rtl_tr, rtl_od_vios, rtl_rx) = rtl.run(&words, p.tx, p.max_cyc, p.stim, p.rx_pop_n);
            let rtl_res = run_decoder(p.name, &rtl_tr, rtl_od_vios, &rtl_rx);
            let rtl_ok = rtl_res.is_ok();
            if rtl_ok { rtl_ok_cnt += 1; e[2] += 1; }

            // Post-PnR Gate-Level run (frozen tt_submission/tt_um_chronos.v)
            let hex_path = format!("build/blind_eval/{model}_{}.hex", p.name);
            let bin_path = format!("build/blind_eval/{model}_{}.bin", p.name);
            std::fs::write(&hex_path, words.iter().map(|w| format!("{w:08x}\n")).collect::<String>()).unwrap();
            let tx_csv = if p.tx.is_empty() {
                "-".to_string()
            } else {
                p.tx.iter().map(|b| format!("{b:02x}")).collect::<Vec<_>>().join(",")
            };
            let out = Command::new(&gl_bin)
                .args([&hex_path, &tx_csv, &p.max_cyc.to_string(), p.stim, &bin_path, &p.rx_pop_n.to_string()])
                .output()
                .expect("run Vtt_um_chronos_run");
            assert!(out.status.success(), "gl_run failed: {}", String::from_utf8_lossy(&out.stderr));
            let stdout = String::from_utf8_lossy(&out.stdout);
            let gl_od_vios: u32 = stdout.split("od_vios=").nth(1)
                .and_then(|s| s.split_whitespace().next())
                .and_then(|s| s.parse().ok()).unwrap_or(0);
            let gl_rx = parse_gl_rx(&stdout);
            let raw = std::fs::read(&bin_path).unwrap();
            let gl_tr: Vec<(u8, u8, u8)> = raw.chunks_exact(4).map(|c| (c[0], c[1], c[2])).collect();
            let gl_res = run_decoder(p.name, &gl_tr, gl_od_vios, &gl_rx);
            let gl_ok = gl_res.is_ok();
            if gl_ok { gl_ok_cnt += 1; e[3] += 1; }

            let tag = if rtl_ok && gl_ok { "PASS" } else { "FAIL" };
            let detail = match (&rtl_res, &gl_res) {
                (Ok(r), Ok(_)) => r.clone(),
                (Err(r), Ok(_)) => format!("RTL_ERR: {r}"),
                (Ok(_), Err(g)) => format!("GL_ERR: {g}"),
                (Err(r), Err(g)) => format!("RTL_ERR: {r} | GL_ERR: {g}"),
            };
            println!("  [{tag}] [{}] {model:5} {:22} ({:3}w) | asm=1 rtl={} gl={} | {detail}",
                     p.phase, p.name, words.len(), rtl_ok as u8, gl_ok as u8);
            json_rows.push(format!(
                "{{\"phase\":\"{}\",\"model\":\"{model}\",\"protocol\":\"{}\",\"words\":{},\"asm_ok\":true,\"rtl_ok\":{rtl_ok},\"gl_ok\":{gl_ok},\"detail\":\"{}\"}}",
                p.phase, p.name, words.len(), json_esc(&detail)
            ));
        }
        model_summaries.push(format!(
            "    \"{model}\": {{\"total\": {total_cnt}, \"asm_ok\": {asm_ok_cnt}, \"rtl_ok\": {rtl_ok_cnt}, \"gl_ok\": {gl_ok_cnt}}}"
        ));
    }
    rtl.quit();

    for ((ph, m), c) in &stats {
        phase_summaries.push(format!(
            "    \"{ph}_{m}\": {{\"total\": {}, \"asm_ok\": {}, \"rtl_ok\": {}, \"gl_ok\": {}}}",
            c[0], c[1], c[2], c[3]
        ));
    }

    let out_path = Path::new("docs/results/blind_agent_trial.json");
    std::fs::create_dir_all(out_path.parent().unwrap()).ok();
    let json = format!(
        "{{\n  \"isa_doc\": \"docs/isa_reference.md\",\n  \"silicon_netlist\": \"tt_submission/tt_um_chronos.v\",\n  \"isolation\": \"zero-tool, zero-repo-access subagents receiving docs/isa_reference.md + 1 protocol spec only; unedited Try-1 output\",\n  \"summary_by_model\": {{\n{}\n  }},\n  \"summary_by_phase\": {{\n{}\n  }},\n  \"results\": [\n    {}\n  ]\n}}\n",
        model_summaries.join(",\n"),
        phase_summaries.join(",\n"),
        json_rows.join(",\n    ")
    );
    std::fs::write(out_path, json).unwrap();
    println!("WROTE {}", out_path.display());
}
