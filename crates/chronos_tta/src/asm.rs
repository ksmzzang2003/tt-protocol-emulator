//! Human-readable assembler and lossless disassembler for Chronos-7 (1-format 32-bit TTA).
//!
//! Guarantees lossless round-trip across ALL `2^32` TTA instruction words:
//! `assemble(&disassemble(words)) == Ok(words.to_vec())`.
//!
//! Syntax highlights:
//! - Labels: `loop_top:`
//! - Comments: `; ...` or `// ...`
//! - Orthogonal modifiers (any order, at start or end of line):
//!   - Prefix guard: `ifz` / `ifnz` (or `if!z`)
//!   - Trailing modifiers: `dly=<0..31>`, `side=<0..15|0x..>`, `opt`
//! - Mnemonics:
//!   - `nop`
//!   - `mov <dst_reg>, <src>` / `movi <dst_reg>, <imm11>` / `movh <dst_reg>, <imm8>`
//!   - `add <dst_reg>` / `sub <dst_reg>` / `xor <dst_reg>` / `and <dst_reg>`
//!   - `shl <dst_reg>` / `shr <dst_reg>`
//!   - `pin_out <pin>, <src|val>` / `pin_out_byte <src|imm>`
//!   - `pin_oe <pin>, <src|val>` / `pin_oe_byte <src|imm>`
//!   - `pin_in <dst_reg>, <pin>` / `pin_in_byte <dst_reg>`
//!   - `pull <dst_reg>` / `pull_nb <dst_reg>`
//!   - `push <src>` / `xbar_send <lane>, <src>` / `xbar_recv <dst_reg>` / `xbar_recv_nb <dst_reg>`
//!   - `shf_out <pin> [msb] [line] [crc]` / `shf_in <pin> [msb] [line] [crc]`
//!   - `jmp <target|label>` / `djnz <target|label>`
//!   - `wait_edge <pin>, <mode>` / `wait_pin <pin>, <0|1>` / `wait_evt <mask>` / `wait_nco` / `wait_at`
//!   - `crc_cfg <width>, <refl01>` / `crc_poly_lo <src|imm>` / `crc_poly_hi <src|imm>`
//!   - `crc_seed_lo <src|imm>` / `crc_seed_hi <src|imm>` / `crc_step <src|imm>`
//!   - `lut_cfg <src|imm> [init1]` / `od_cfg <src|imm>` / `rlc_cfg <en> <tgt> <thr>` / `evt_cfg <src|imm>`
//!   - `loop <end_pc|label>, <count_src>` / `nco_inc <src|imm> [clr]`
//!   - `halt` / `trap <code>`
//!   - Raw universal fallback: `tta dst=<d> src=<s> imm=<i11> [opt]`

use crate::*;
use std::collections::HashMap;

const DST_NAMES: [&str; 16] = [
    "nop", "r0", "r1", "r2", "r3", "pin_out", "pin_oe", "tx_xbar",
    "pc_br", "wait", "shf_out", "shf_in", "crc_cfg", "line_cfg", "loop_nco", "halt_trap",
];
const SRC_NAMES: [&str; 16] = [
    "imm", "r0", "r1", "r2", "r3", "add", "sub", "xor",
    "and", "sh_movh", "pin_in", "rx_xbar", "crc", "line", "time", "stat",
];

fn parse_u32(s: &str) -> Result<u32, String> {
    let t = s.trim().trim_end_matches(',');
    if let Some(hex) = t.strip_prefix("0x").or_else(|| t.strip_prefix("0X")) {
        u32::from_str_radix(hex, 16).map_err(|e| format!("bad hex `{t}`: {e}"))
    } else if let Some(bin) = t.strip_prefix("0b").or_else(|| t.strip_prefix("0B")) {
        u32::from_str_radix(bin, 2).map_err(|e| format!("bad bin `{t}`: {e}"))
    } else {
        t.parse::<u32>().map_err(|e| format!("bad int `{t}`: {e}"))
    }
}

fn parse_dst(s: &str) -> Result<u8, String> {
    let k = s.trim().trim_end_matches(',').to_ascii_lowercase();
    for (i, &n) in DST_NAMES.iter().enumerate() {
        if k == n {
            return Ok(i as u8);
        }
    }
    let v = parse_u32(&k)?;
    if v < 16 { Ok(v as u8) } else { Err(format!("invalid dst `{s}`")) }
}

fn parse_dst_reg(s: &str) -> Result<u8, String> {
    match s.trim().trim_end_matches(',').to_ascii_lowercase().as_str() {
        "r0" => Ok(DST_R0),
        "r1" => Ok(DST_R1),
        "r2" => Ok(DST_R2),
        "r3" => Ok(DST_R3),
        other => Err(format!("expected r0..r3, got `{other}`")),
    }
}

fn parse_src(s: &str) -> Result<u8, String> {
    let k = s.trim().trim_end_matches(',').to_ascii_lowercase();
    for (i, &n) in SRC_NAMES.iter().enumerate() {
        if k == n {
            return Ok(i as u8);
        }
    }
    if k == "gcyc" { return Ok(SRC_TIME); }
    let v = parse_u32(&k)?;
    if v < 16 { Ok(v as u8) } else { Err(format!("invalid src `{s}`")) }
}

fn try_parse_src_name(s: &str) -> Option<u8> {
    let k = s.trim().trim_end_matches(',').to_ascii_lowercase();
    for (i, &n) in SRC_NAMES.iter().enumerate() {
        if i > 0 && k == n {
            return Some(i as u8);
        }
    }
    None
}

fn parse_target(s: &str, labels: &HashMap<String, u8>) -> Result<u8, String> {
    let k = s.trim().trim_end_matches(',');
    if let Some(&pc) = labels.get(k) {
        Ok(pc)
    } else {
        let v = parse_u32(k)?;
        if v < 256 { Ok(v as u8) } else { Err(format!("target out of range: `{k}`")) }
    }
}

fn strip_comment(line: &str) -> &str {
    let mut end = line.len();
    if let Some(i) = line.find("//") { end = end.min(i); }
    if let Some(i) = line.find(';') { end = end.min(i); }
    line[..end].trim()
}

/// Assemble human-readable Chronos-7 TTA text assembly into 32-bit SRAM words.
pub fn assemble(src: &str) -> Result<Vec<u32>, String> {
    // Pass 1: collect labels & instruction lines
    let mut labels: HashMap<String, u8> = HashMap::new();
    let mut lines: Vec<(usize, String)> = Vec::new();
    for (lineno, raw) in src.lines().enumerate() {
        let mut s = strip_comment(raw);
        if s.is_empty() { continue; }
        while let Some(colon) = s.find(':') {
            let lbl = s[..colon].trim();
            if lbl.is_empty() || lbl.contains(' ') { break; }
            if lines.len() >= 256 {
                return Err(format!("line {}: program exceeds 256 SRAM words", lineno + 1));
            }
            labels.insert(lbl.to_string(), lines.len() as u8);
            s = s[colon + 1..].trim();
        }
        if !s.is_empty() {
            lines.push((lineno + 1, s.to_string()));
        }
    }

    // Pass 2: assemble each instruction line
    let mut out = Vec::with_capacity(lines.len());
    for (lineno, text) in lines {
        let raw_toks: Vec<&str> = text.split(|c: char| c.is_whitespace() || c == ',').filter(|t| !t.is_empty()).collect();
        if raw_toks.is_empty() { continue; }

        let mut cond = false;
        let mut cinv = false;
        let mut side = false;
        let mut sval = 0u8;
        let mut delay = 0u8;
        let mut opt_mod = false;
        let mut toks: Vec<&str> = Vec::with_capacity(raw_toks.len());

        for &t in &raw_toks {
            let tl = t.to_ascii_lowercase();
            if tl == "ifz" && toks.is_empty() {
                cond = true; cinv = false;
            } else if tl == "cinv" && !cond {
                cinv = true;
            } else if (tl == "ifnz" || tl == "if!z") && toks.is_empty() {
                cond = true; cinv = true;
            } else if let Some(v) = tl.strip_prefix("dly=") {
                let d = parse_u32(v).map_err(|e| format!("line {lineno}: {e}"))?;
                if d > 31 { return Err(format!("line {lineno}: dly={d} > 31")); }
                delay = d as u8;
            } else if let Some(v) = tl.strip_prefix("side=") {
                let sv = parse_u32(v).map_err(|e| format!("line {lineno}: {e}"))?;
                if sv > 15 { return Err(format!("line {lineno}: side={sv} > 15")); }
                side = true; sval = sv as u8;
            } else if let Some(v) = tl.strip_prefix("sval=") {
                let sv = parse_u32(v).map_err(|e| format!("line {lineno}: {e}"))?;
                if sv > 15 { return Err(format!("line {lineno}: sval={sv} > 15")); }
                sval = sv as u8;
            } else if tl == "opt" && toks.first().map(|x| x.eq_ignore_ascii_case("tta")).unwrap_or(false) {
                opt_mod = true;
            } else {
                toks.push(t);
            }
        }
        if toks.is_empty() {
            return Err(format!("line {lineno}: missing mnemonic"));
        }

        let mnem = toks[0].to_ascii_lowercase();
        let a = &toks[1..];
        let err = |m: String| format!("line {lineno} (`{text}`): {m}");

        let mut insn = match mnem.as_str() {
            "tta" => {
                let mut d = 0u8; let mut s = 0u8; let mut im = 0u16;
                for &kv in a {
                    if let Some(v) = kv.strip_prefix("dst=") { d = parse_dst(v).map_err(&err)?; }
                    else if let Some(v) = kv.strip_prefix("src=") { s = parse_src(v).map_err(&err)?; }
                    else if let Some(v) = kv.strip_prefix("imm=") { im = (parse_u32(v).map_err(&err)? & 0x7FF) as u16; }
                    else { return Err(err(format!("unknown tta field `{kv}`"))); }
                }
                let mut i = TtaInsn::new(d, s, im);
                i.opt = opt_mod;
                i
            }
            "nop" => TtaInsn::nop(),
            "halt" => TtaInsn::halt(),
            "trap" => {
                let code = if a.is_empty() { 0 } else { parse_u32(a[0]).map_err(&err)? as u8 };
                TtaInsn::trap(code)
            }
            "movi" => {
                if a.len() < 2 { return Err(err("usage: movi <r0..r3>, <imm11>".into())); }
                let d = parse_dst_reg(a[0]).map_err(&err)?;
                let im = parse_u32(a[1]).map_err(&err)? as u16;
                TtaInsn::movi(d, im & 0x7FF)
            }
            "movh" => {
                if a.len() < 2 { return Err(err("usage: movh <r0..r3>, <imm8>".into())); }
                let d = parse_dst_reg(a[0]).map_err(&err)?;
                let im = parse_u32(a[1]).map_err(&err)? as u8;
                TtaInsn::movh(d, im)
            }
            "mov" => {
                if a.len() < 2 { return Err(err("usage: mov <dst>, <src>".into())); }
                let d = parse_dst(a[0]).map_err(&err)?;
                let s = parse_src(a[1]).map_err(&err)?;
                let im = if a.len() >= 3 { (parse_u32(a[2]).map_err(&err)? & 0x7FF) as u16 } else { 0 };
                TtaInsn::new(d, s, im)
            }
            "add" => TtaInsn::mov(parse_dst_reg(a.first().copied().ok_or_else(|| err("add needs reg".into()))?).map_err(&err)?, SRC_ADD),
            "sub" => TtaInsn::mov(parse_dst_reg(a.first().copied().ok_or_else(|| err("sub needs reg".into()))?).map_err(&err)?, SRC_SUB),
            "xor" => TtaInsn::mov(parse_dst_reg(a.first().copied().ok_or_else(|| err("xor needs reg".into()))?).map_err(&err)?, SRC_XOR),
            "and" => TtaInsn::mov(parse_dst_reg(a.first().copied().ok_or_else(|| err("and needs reg".into()))?).map_err(&err)?, SRC_AND),
            "shl" => TtaInsn::new(parse_dst_reg(a.first().copied().ok_or_else(|| err("shl needs reg".into()))?).map_err(&err)?, SRC_SH_MOVH, 1),
            "shr" => TtaInsn::new(parse_dst_reg(a.first().copied().ok_or_else(|| err("shr needs reg".into()))?).map_err(&err)?, SRC_SH_MOVH, 0),
            "pin_out" => {
                if a.len() < 2 { return Err(err("usage: pin_out <pin>, <src|0|1>".into())); }
                let pin = parse_u32(a[0]).map_err(&err)? as u8;
                if let Some(s) = try_parse_src_name(a[1]) {
                    TtaInsn::pin_out_bit(pin, s, 0)
                } else {
                    let v = parse_u32(a[1]).map_err(&err)? as u16;
                    TtaInsn::pin_out_bit(pin, SRC_IMM, v)
                }
            }
            "pin_out_byte" => {
                if a.is_empty() { return Err(err("usage: pin_out_byte <src|imm>".into())); }
                if let Some(s) = try_parse_src_name(a[0]) {
                    TtaInsn::pin_out_byte(s, 0)
                } else {
                    TtaInsn::pin_out_byte(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16)
                }
            }
            "pin_oe" => {
                if a.len() < 2 { return Err(err("usage: pin_oe <pin>, <src|0|1>".into())); }
                let pin = parse_u32(a[0]).map_err(&err)? as u8;
                if let Some(s) = try_parse_src_name(a[1]) {
                    TtaInsn::pin_oe_bit(pin, s, 0)
                } else {
                    TtaInsn::pin_oe_bit(pin, SRC_IMM, parse_u32(a[1]).map_err(&err)? as u16)
                }
            }
            "pin_oe_byte" => {
                if a.is_empty() { return Err(err("usage: pin_oe_byte <src|imm>".into())); }
                if let Some(s) = try_parse_src_name(a[0]) {
                    TtaInsn::pin_oe_byte(s, 0)
                } else {
                    TtaInsn::pin_oe_byte(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16)
                }
            }
            "pin_in" => {
                if a.len() < 2 { return Err(err("usage: pin_in <r0..r3>, <pin>".into())); }
                TtaInsn::new(parse_dst_reg(a[0]).map_err(&err)?, SRC_PIN_IN, (parse_u32(a[1]).map_err(&err)? & 7) as u16)
            }
            "pin_in_byte" => {
                if a.is_empty() { return Err(err("usage: pin_in_byte <r0..r3>".into())); }
                TtaInsn::new(parse_dst_reg(a[0]).map_err(&err)?, SRC_PIN_IN, 0).opt()
            }
            "pull" => TtaInsn::new(parse_dst_reg(a.first().copied().ok_or_else(|| err("pull needs reg".into()))?).map_err(&err)?, SRC_RX_XBAR, 0),
            "pull_nb" => TtaInsn::new(parse_dst_reg(a.first().copied().ok_or_else(|| err("pull_nb needs reg".into()))?).map_err(&err)?, SRC_RX_XBAR, 2),
            "xbar_recv" => TtaInsn::new(parse_dst_reg(a.first().copied().ok_or_else(|| err("xbar_recv needs reg".into()))?).map_err(&err)?, SRC_RX_XBAR, 1),
            "xbar_recv_nb" => TtaInsn::new(parse_dst_reg(a.first().copied().ok_or_else(|| err("xbar_recv_nb needs reg".into()))?).map_err(&err)?, SRC_RX_XBAR, 3),
            "push" => {
                if a.is_empty() { return Err(err("usage: push <src>".into())); }
                TtaInsn::rx_push(parse_src(a[0]).map_err(&err)?, 0)
            }
            "xbar_send" => {
                if a.len() < 2 { return Err(err("usage: xbar_send <lane>, <src>".into())); }
                let lane = parse_u32(a[0]).map_err(&err)? as u8;
                TtaInsn::xbar_send(lane, parse_src(a[1]).map_err(&err)?, 0)
            }
            "shf_out" | "shf_in" => {
                if a.is_empty() { return Err(err(format!("usage: {mnem} <pin> [msb] [line] [crc]"))); }
                let pin = parse_u32(a[0]).map_err(&err)? as u8;
                let mut msb = false; let mut line = false; let mut crc = false;
                for &f in &a[1..] {
                    match f.to_ascii_lowercase().as_str() {
                        "msb" => msb = true,
                        "lsb" => msb = false,
                        "line" => line = true,
                        "crc" => crc = true,
                        other => return Err(err(format!("unknown shift flag `{other}`"))),
                    }
                }
                if mnem == "shf_out" { TtaInsn::shf_out(pin, msb, line, crc) } else { TtaInsn::shf_in(pin, msb, line, crc) }
            }
            "jmp" => {
                let t = parse_target(a.first().copied().ok_or_else(|| err("jmp needs target".into()))?, &labels).map_err(&err)?;
                TtaInsn::jmp(t)
            }
            "djnz" => {
                let t = parse_target(a.first().copied().ok_or_else(|| err("djnz needs target".into()))?, &labels).map_err(&err)?;
                TtaInsn::djnz(t)
            }
            "wait_edge" => {
                if a.len() < 2 { return Err(err("usage: wait_edge <pin>, <mode>".into())); }
                TtaInsn::wait_edge(parse_u32(a[0]).map_err(&err)? as u8, parse_u32(a[1]).map_err(&err)? as u8)
            }
            "wait_pin" => {
                if a.len() < 2 { return Err(err("usage: wait_pin <pin>, <0|1>".into())); }
                TtaInsn::wait_pin(parse_u32(a[0]).map_err(&err)? as u8, parse_u32(a[1]).map_err(&err)? != 0)
            }
            "wait_evt" => TtaInsn::wait_evt(parse_u32(a.first().copied().ok_or_else(|| err("wait_evt needs mask".into()))?).map_err(&err)? as u8),
            "wait_nco" => TtaInsn::wait_nco(),
            "wait_at" => TtaInsn::wait_at(),
            "crc_cfg" => {
                if a.len() < 2 { return Err(err("usage: crc_cfg <width>, <refl01>".into())); }
                TtaInsn::crc_cfg(parse_u32(a[0]).map_err(&err)? as u8, parse_u32(a[1]).map_err(&err)? != 0)
            }
            "crc_poly_lo" => {
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::crc_poly_lo(s, 0) }
                else { TtaInsn::crc_poly_lo(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16) }
            }
            "crc_poly_hi" => {
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::crc_poly_hi(s, 0) }
                else { TtaInsn::crc_poly_hi(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16) }
            }
            "crc_seed_lo" => {
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::crc_seed_lo(s, 0) }
                else { TtaInsn::crc_seed_lo(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16) }
            }
            "crc_seed_hi" => {
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::crc_seed_hi(s, 0) }
                else { TtaInsn::crc_seed_hi(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16) }
            }
            "crc_step" => {
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::crc_step(s, 0) }
                else { TtaInsn::crc_step(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16) }
            }
            "lut_cfg" => {
                let init1 = a.get(1).map(|x| x.eq_ignore_ascii_case("init1")).unwrap_or(false);
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::lut_cfg(s, 0, init1) }
                else { TtaInsn::lut_cfg(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16, init1) }
            }
            "od_cfg" => {
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::od_cfg_src(s) }
                else { TtaInsn::od_cfg(parse_u32(a[0]).map_err(&err)? as u8) }
            }
            "rlc_cfg" => {
                if a.len() == 1 {
                    if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::rlc_cfg_src(s) }
                    else { return Err(err("usage: rlc_cfg <en> <tgt> <thr>".into())); }
                } else if a.len() >= 3 {
                    TtaInsn::rlc_cfg(
                        parse_u32(a[0]).map_err(&err)? != 0,
                        parse_u32(a[1]).map_err(&err)? != 0,
                        parse_u32(a[2]).map_err(&err)? as u8,
                    )
                } else { return Err(err("usage: rlc_cfg <en> <tgt> <thr>".into())); }
            }
            "evt_cfg" => {
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::evt_cfg(s, 0) }
                else { TtaInsn::evt_cfg(SRC_IMM, parse_u32(a[0]).map_err(&err)? as u16) }
            }
            "loop" => {
                if a.len() < 2 { return Err(err("usage: loop <end_pc|label>, <count_src>".into())); }
                let end_pc = parse_target(a[0], &labels).map_err(&err)?;
                TtaInsn::hw_loop_src(end_pc, parse_src(a[1]).map_err(&err)?)
            }
            "nco_inc" => {
                let clr = a.get(1).map(|x| x.eq_ignore_ascii_case("clr")).unwrap_or(false);
                if let Some(s) = try_parse_src_name(a[0]) { TtaInsn::nco_inc(s, clr) }
                else {
                    let v = parse_u32(a[0]).map_err(&err)? as u16;
                    let i = TtaInsn::new(DST_LOOP_NCO, SRC_IMM, ((v & 0x3FF) << 1) | 1);
                    if clr { i.opt() } else { i }
                }
            }
            other => return Err(err(format!("unknown mnemonic `{other}`"))),
        };

        insn.cond = cond;
        insn.cinv = cinv;
        insn.side = side;
        insn.sval = sval;
        insn.delay = delay;
        out.push(insn.pack());
    }
    Ok(out)
}

/// Losslessly disassemble a single 32-bit TTA word to canonical Chronos-7 assembly.
pub fn disasm_one(w: u32) -> String {
    let i = TtaInsn::unpack(w);
    let mut parts = Vec::new();
    if i.cond {
        parts.push(if i.cinv { "ifnz" } else { "ifz" }.to_string());
    } else if i.cinv {
        parts.push("cinv".to_string());
    }
    let raw = || {
        format!(
            "tta dst={} src={} imm=0x{:03x}{}",
            DST_NAMES[i.dst as usize],
            SRC_NAMES[i.src as usize],
            i.imm11,
            if i.opt { " opt" } else { "" }
        )
    };
    let sname = SRC_NAMES[i.src as usize];
    let dname = DST_NAMES[i.dst as usize];

    let core = match i.dst {
        DST_NOP if i.src == SRC_IMM && i.imm11 == 0 && !i.opt => "nop".to_string(),
        DST_R0..=DST_R3 => match (i.src, i.opt) {
            (SRC_IMM, false) => format!("movi {dname}, 0x{:03x}", i.imm11),
            (SRC_SH_MOVH, true) if i.imm11 <= 0xFF => format!("movh {dname}, 0x{:02x}", i.imm11),
            (SRC_SH_MOVH, false) if i.imm11 == 0 => format!("shr {dname}"),
            (SRC_SH_MOVH, false) if i.imm11 == 1 => format!("shl {dname}"),
            (SRC_ADD, false) if i.imm11 == 0 => format!("add {dname}"),
            (SRC_SUB, false) if i.imm11 == 0 => format!("sub {dname}"),
            (SRC_XOR, false) if i.imm11 == 0 => format!("xor {dname}"),
            (SRC_AND, false) if i.imm11 == 0 => format!("and {dname}"),
            (SRC_RX_XBAR, false) if i.imm11 == 0 => format!("pull {dname}"),
            (SRC_RX_XBAR, false) if i.imm11 == 2 => format!("pull_nb {dname}"),
            (SRC_RX_XBAR, false) if i.imm11 == 1 => format!("xbar_recv {dname}"),
            (SRC_RX_XBAR, false) if i.imm11 == 3 => format!("xbar_recv_nb {dname}"),
            (SRC_PIN_IN, false) if i.imm11 < 8 => format!("pin_in {dname}, {}", i.imm11),
            (SRC_PIN_IN, true) if i.imm11 == 0 => format!("pin_in_byte {dname}"),
            (_, false) if i.imm11 == 0 && i.src != SRC_IMM => format!("mov {dname}, {sname}"),
            _ => raw(),
        },
        DST_PIN_OUT => match (i.opt, i.src) {
            (true, SRC_IMM) => format!("pin_out_byte 0x{:03x}", i.imm11),
            (true, _) if i.imm11 == 0 => format!("pin_out_byte {sname}"),
            (false, SRC_IMM) if i.imm11 < 16 => format!("pin_out {}, {}", i.imm11 & 7, (i.imm11 >> 3) & 1),
            (false, _) if i.imm11 < 8 && i.src != SRC_IMM => format!("pin_out {}, {sname}", i.imm11 & 7),
            _ => raw(),
        },
        DST_PIN_OE => match (i.opt, i.src) {
            (true, SRC_IMM) => format!("pin_oe_byte 0x{:03x}", i.imm11),
            (true, _) if i.imm11 == 0 => format!("pin_oe_byte {sname}"),
            (false, SRC_IMM) if i.imm11 < 16 => format!("pin_oe {}, {}", i.imm11 & 7, (i.imm11 >> 3) & 1),
            (false, _) if i.imm11 < 8 && i.src != SRC_IMM => format!("pin_oe {}, {sname}", i.imm11 & 7),
            _ => raw(),
        },
        DST_TX_XBAR if !i.opt && i.imm11 == 0 => format!("push {sname}"),
        DST_TX_XBAR if !i.opt && (i.imm11 & !0xF) == 0 && (i.imm11 & 0x8) != 0 => {
            format!("xbar_send {}, {sname}", i.imm11 & 7)
        }
        DST_PC_BR if i.src == SRC_IMM && i.imm11 < 256 => {
            if i.opt { format!("djnz {}", i.imm11) } else { format!("jmp {}", i.imm11) }
        }
        DST_WAIT if i.src == SRC_IMM => match (i.imm11 >> 8, i.opt) {
            (0, false) if (i.imm11 & !0x1F) == 0 => format!("wait_edge {}, {}", i.imm11 & 7, (i.imm11 >> 3) & 3),
            (1, false) if (i.imm11 & 0xF0) == 0 => format!("wait_pin {}, {}", i.imm11 & 7, (i.imm11 >> 3) & 1),
            (2, false) => format!("wait_evt 0x{:02x}", i.imm11 & 0xFF),
            (3, false) if i.imm11 == 0x300 => "wait_nco".to_string(),
            (3, true) if i.imm11 == 0x300 => "wait_at".to_string(),
            _ => raw(),
        },
        DST_SHF_OUT | DST_SHF_IN if i.src == SRC_IMM && !i.opt && (i.imm11 & !0x77) == 0 => {
            let m = if i.dst == DST_SHF_OUT { "shf_out" } else { "shf_in" };
            let mut s = format!("{m} {}", (i.imm11 >> 4) & 7);
            if (i.imm11 & 1) != 0 { s.push_str(" msb"); }
            if (i.imm11 & 2) != 0 { s.push_str(" line"); }
            if (i.imm11 & 4) != 0 { s.push_str(" crc"); }
            s
        }
        DST_CRC_CFG => match (i.imm11 & 3, i.src, i.opt) {
            (0, SRC_IMM, false) => format!("crc_poly_lo 0x{:03x}", i.imm11 >> 2),
            (0, _, false) if i.imm11 == 0 => format!("crc_poly_lo {sname}"),
            (1, SRC_IMM, false) => format!("crc_poly_hi 0x{:03x}", i.imm11 >> 2),
            (1, _, false) if i.imm11 == 1 => format!("crc_poly_hi {sname}"),
            (2, SRC_IMM, false) => format!("crc_seed_lo 0x{:03x}", i.imm11 >> 2),
            (2, _, false) if i.imm11 == 2 => format!("crc_seed_lo {sname}"),
            (2, SRC_IMM, true) => format!("crc_seed_hi 0x{:03x}", i.imm11 >> 2),
            (2, _, true) if i.imm11 == 2 => format!("crc_seed_hi {sname}"),
            (3, SRC_IMM, false) if (i.imm11 & !0xFF) == 0 => {
                format!("crc_cfg {}, {}", ((i.imm11 >> 2) & 0x1F) + 1, (i.imm11 >> 7) & 1)
            }
            (3, SRC_IMM, true) if (i.imm11 >> 2) <= 1 => format!("crc_step {}", i.imm11 >> 2),
            (3, _, true) if i.imm11 == 3 => format!("crc_step {sname}"),
            _ => raw(),
        },
        DST_LINE_CFG => match (i.imm11 & 3, i.src) {
            (0, SRC_IMM) => format!("lut_cfg 0x{:03x}{}", i.imm11 >> 2, if i.opt { " init1" } else { "" }),
            (0, _) if i.imm11 == 0 => format!("lut_cfg {sname}{}", if i.opt { " init1" } else { "" }),
            (1, SRC_IMM) if !i.opt && (i.imm11 >> 2) < 256 => format!("od_cfg 0x{:02x}", i.imm11 >> 2),
            (1, _) if !i.opt && i.imm11 == 1 => format!("od_cfg {sname}"),
            (2, SRC_IMM) if !i.opt && (i.imm11 >> 2) < 32 => {
                let v = i.imm11 >> 2;
                format!("rlc_cfg {} {} {}", (v >> 4) & 1, (v >> 3) & 1, v & 7)
            }
            (2, _) if !i.opt && i.imm11 == 2 => format!("rlc_cfg {sname}"),
            (3, SRC_IMM) if !i.opt => format!("evt_cfg 0x{:03x}", i.imm11 >> 2),
            (3, _) if !i.opt && i.imm11 == 3 => format!("evt_cfg {sname}"),
            _ => raw(),
        },
        DST_LOOP_NCO if !i.opt && (i.imm11 & 1) == 0 && (i.imm11 >> 1) < 256 && i.src != SRC_IMM => {
            format!("loop {}, {sname}", i.imm11 >> 1)
        }
        DST_LOOP_NCO if (i.imm11 & 1) == 1 && i.imm11 == 1 && i.src != SRC_IMM => {
            format!("nco_inc {sname}{}", if i.opt { " clr" } else { "" })
        }
        DST_HALT_TRAP if i.src == SRC_IMM && !i.opt && i.imm11 == 0 => "halt".to_string(),
        DST_HALT_TRAP if i.src == SRC_IMM && !i.opt && (i.imm11 & 0x700) == 0x100 => {
            format!("trap 0x{:02x}", i.imm11 & 0xFF)
        }
        _ => raw(),
    };
    parts.push(core);
    if i.side {
        parts.push(format!("side=0x{:x}", i.sval));
    } else if i.sval != 0 {
        parts.push(format!("sval=0x{:x}", i.sval));
    }
    if i.delay != 0 {
        parts.push(format!("dly={}", i.delay));
    }
    parts.join(" ")
}

/// Disassemble a full program with header comment and PC column comments.
pub fn disassemble_program(name: &str, note: &str, words: &[u32]) -> String {
    let mut s = format!("; Chronos-7 TTA Flagship: {name}\n; {note}\n; Words: {} / 256\n\n", words.len());
    for (pc, &w) in words.iter().enumerate() {
        s.push_str(&format!("{:<38} ; {:03}: {:08x}\n", disasm_one(w), pc, w));
    }
    s
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::flagships::all_flagships;

    #[test]
    fn roundtrip_all_flagships() {
        for f in all_flagships() {
            let txt = disassemble_program(f.name, f.note, &f.words);
            let got = assemble(&txt).unwrap_or_else(|e| panic!("{} failed: {e}\n{txt}", f.name));
            assert_eq!(got, f.words, "round-trip mismatch for {}", f.name);
        }
    }

    #[test]
    fn labels_and_comments() {
        let src = "
            ; UART-like labeled loop
            pin_oe_byte 0x01
            movi r3, 8
        top:
            shf_out 0 lsb
            djnz top dly=8
            halt
        ";
        let words = assemble(src).unwrap();
        assert_eq!(words.len(), 5);
        assert_eq!(TtaInsn::unpack(words[3]).imm11, 2);
        assert_eq!(TtaInsn::unpack(words[3]).delay, 8);
    }

    #[test]
    fn roundtrip_random_words() {
        let mut x: u32 = 0x1234_5678;
        for _ in 0..4096 {
            x ^= x << 13; x ^= x >> 17; x ^= x << 5;
            let txt = disasm_one(x);
            let got = assemble(&txt).unwrap_or_else(|e| panic!("word 0x{x:08x} `{txt}` failed: {e}"));
            assert_eq!(got, vec![x], "word 0x{x:08x} `{txt}` mismatch");
        }
    }
}
