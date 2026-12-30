//! Timing-Typed Protocol DSL Compiler (`chronos_dsl`) for Chronos-5.
//!
//! Enforces static cycle-exact (`timing exact N`) and bounded (`timing bounds lo..hi`)
//! contracts at compile time BEFORE emitting Chronos-5 assembly, machine words, or Lean 4 certs.

use chronos_asm::{
    assemble,
    timing::{
        emit_lean_bounded_certificate, emit_lean_certificate, instr_cycles, verify_timings,
        TimingResult,
    },
    AssembledProgram,
};

#[derive(Clone, Debug)]
pub struct CompiledProtocol {
    pub name: String,
    pub lane: usize,
    pub clock_hz: u64,
    pub asm_src: String,
    pub assembled: AssembledProgram,
    pub lean_src: String,
    pub timings: Vec<TimingResult>,
}

#[derive(Clone, Debug, PartialEq, Eq)]
enum TimingKind {
    Exact(u32),
    Bounds(u32, u32),
}

struct Emitter {
    lines: Vec<String>,
    next_lbl: usize,
    /// Stack of open (name, kind, start_line_count, emitted_instr_cycles)
    timing_stack: Vec<(String, TimingKind, usize, u32)>,
    /// Recorded timing annotations for Lean cert emission
    certs: Vec<(String, TimingKind)>,
}

impl Emitter {
    fn new() -> Self {
        Self {
            lines: Vec::new(),
            next_lbl: 0,
            timing_stack: Vec::new(),
            certs: Vec::new(),
        }
    }

    fn fresh_label(&mut self, prefix: &str) -> String {
        let id = self.next_lbl;
        self.next_lbl += 1;
        format!("{prefix}_{id}")
    }

    fn emit_instr(&mut self, line: String, cycles: u32) {
        self.lines.push(format!("    {line}"));
        for frame in &mut self.timing_stack {
            frame.3 += cycles;
        }
    }

    fn emit_delay_chain(&mut self, total: u32, first_op: &str, side: Option<u8>) -> Result<(), String> {
        if total == 0 {
            return Err("cycle duration must be >= 1".into());
        }
        let side_s = side.map(|s| format!(" side 0x{s:x}")).unwrap_or_default();
        let mut rem = total;
        let d0 = (rem - 1).min(31);
        let ins0 = if d0 > 0 {
            format!("{first_op}{side_s} [{d0}]")
        } else {
            format!("{first_op}{side_s}")
        };
        self.emit_instr(ins0, d0 + 1);
        rem -= d0 + 1;
        while rem > 0 {
            let d = (rem - 1).min(31);
            let ins = if d > 0 {
                format!("nop{side_s} [{d}]")
            } else {
                format!("nop{side_s}")
            };
            self.emit_instr(ins, d + 1);
            rem -= d + 1;
        }
        Ok(())
    }
}

fn parse_u32(tok: &str) -> Result<u32, String> {
    let s = tok.replace('_', "");
    if let Some(h) = s.strip_prefix("0x").or_else(|| s.strip_prefix("0X")) {
        u32::from_str_radix(h, 16).map_err(|e| format!("bad hex '{tok}': {e}"))
    } else if let Some(b) = s.strip_prefix("0b").or_else(|| s.strip_prefix("0B")) {
        u32::from_str_radix(b, 2).map_err(|e| format!("bad bin '{tok}': {e}"))
    } else {
        s.parse::<u32>().map_err(|e| format!("bad integer '{tok}': {e}"))
    }
}

fn strip_comments(src: &str) -> String {
    let mut out = String::new();
    for line in src.lines() {
        let l = line.split("//").next().unwrap_or("");
        out.push_str(l);
        out.push('\n');
    }
    out
}

/// Simple token stream keeping quoted strings intact and `{`, `}`, `;` as standalone tokens.
fn tokenize(src: &str) -> Result<Vec<String>, String> {
    let clean = strip_comments(src);
    let mut toks = Vec::new();
    let chars: Vec<char> = clean.chars().collect();
    let mut i = 0;
    while i < chars.len() {
        let c = chars[i];
        if c.is_whitespace() {
            i += 1;
            continue;
        }
        if c == '{' || c == '}' || c == ';' {
            toks.push(c.to_string());
            i += 1;
            continue;
        }
        if c == '"' {
            i += 1;
            let mut s = String::from("\"");
            while i < chars.len() && chars[i] != '"' {
                s.push(chars[i]);
                i += 1;
            }
            if i >= chars.len() {
                return Err("unterminated string literal".into());
            }
            s.push('"');
            i += 1;
            toks.push(s);
            continue;
        }
        let start = i;
        while i < chars.len() && !chars[i].is_whitespace() && !matches!(chars[i], '{' | '}' | ';' | '"') {
            i += 1;
        }
        toks.push(chars[start..i].iter().collect());
    }
    Ok(toks)
}

fn expect_tok<'a>(toks: &'a [String], pos: &mut usize, exp: &str) -> Result<(), String> {
    let got = toks.get(*pos).map(|s| s.as_str()).unwrap_or("<EOF>");
    if got != exp {
        return Err(format!("expected '{exp}', got '{got}' at token {}", *pos));
    }
    *pos += 1;
    Ok(())
}

fn next_tok<'a>(toks: &'a [String], pos: &mut usize) -> Result<&'a str, String> {
    let s = toks.get(*pos).ok_or_else(|| format!("unexpected EOF at token {}", *pos))?;
    *pos += 1;
    Ok(s.as_str())
}

fn parse_optional_side(toks: &[String], pos: &mut usize) -> Result<Option<u8>, String> {
    if toks.get(*pos).map(|s| s.as_str()) == Some("side") {
        *pos += 1;
        let v = parse_u32(next_tok(toks, pos)?)?;
        if v > 15 {
            return Err(format!("side-set value {v} out of range 0..15"));
        }
        Ok(Some(v as u8))
    } else {
        Ok(None)
    }
}

fn parse_block(toks: &[String], pos: &mut usize, em: &mut Emitter) -> Result<(), String> {
    expect_tok(toks, pos, "{")?;
    while *pos < toks.len() && toks[*pos] != "}" {
        let kw = next_tok(toks, pos)?.to_string();
        match kw.as_str() {
            "od" => {
                let mask = parse_u32(next_tok(toks, pos)?)?;
                expect_tok(toks, pos, ";")?;
                em.emit_instr(format!("cfg_od 0x{mask:x}"), 1);
            }
            "idle" | "drive" => {
                let mask = parse_u32(next_tok(toks, pos)?)?;
                let side = parse_optional_side(toks, pos)?;
                expect_tok(toks, pos, "for")?;
                let cyc = parse_u32(next_tok(toks, pos)?)?;
                expect_tok(toks, pos, ";")?;
                em.emit_delay_chain(cyc, &format!("pin_set 0x{mask:x}"), side)?;
            }
            "nop" => {
                let side = parse_optional_side(toks, pos)?;
                expect_tok(toks, pos, "for")?;
                let cyc = parse_u32(next_tok(toks, pos)?)?;
                expect_tok(toks, pos, ";")?;
                if let Some(s) = side {
                    let mut rem = cyc.max(1);
                    while rem > 0 {
                        let d = (rem - 1).min(31);
                        let ins = if d > 0 { format!("nop side 0x{s:x} [{d}]") } else { format!("nop side 0x{s:x}") };
                        em.emit_instr(ins, d + 1);
                        rem -= d + 1;
                    }
                } else {
                    em.emit_delay_chain(cyc, "nop", None)?;
                }
            }
            "pull" => {
                expect_tok(toks, pos, ";")?;
                em.emit_instr("pull".into(), 1);
            }
            "push" => {
                let side = parse_optional_side(toks, pos)?;
                expect_tok(toks, pos, ";")?;
                let ss = side.map(|s| format!(" side 0x{s:x}")).unwrap_or_default();
                em.emit_instr(format!("push{ss}"), 1);
            }
            "clr_isr" => {
                expect_tok(toks, pos, ";")?;
                em.emit_instr("clr_isr".into(), 1);
            }
            "halt" => {
                expect_tok(toks, pos, ";")?;
                em.emit_instr("halt".into(), 1);
            }
            "trap" => {
                let code = parse_u32(next_tok(toks, pos)?)?;
                expect_tok(toks, pos, ";")?;
                em.emit_instr(format!("trap 0x{code:x}"), 1);
            }
            "wait_edge" => {
                let pin = parse_u32(next_tok(toks, pos)?)?;
                let dir = next_tok(toks, pos)?;
                let edge_bit = match dir {
                    "rise" | "0" => 0,
                    "fall" | "1" => 1,
                    other => return Err(format!("wait_edge expected rise|fall, got '{other}'")),
                };
                expect_tok(toks, pos, ";")?;
                em.emit_instr(format!("wait_edge {pin}, {edge_bit}"), 1);
            }
            "shift_out" => {
                let width = parse_u32(next_tok(toks, pos)?)?;
                let order = next_tok(toks, pos)?;
                let msb = match order {
                    "msb" | "1" => 1,
                    "lsb" | "0" => 0,
                    other => return Err(format!("shift_out expected msb|lsb, got '{other}'")),
                };
                let side = parse_optional_side(toks, pos)?;
                expect_tok(toks, pos, "for")?;
                let cyc = parse_u32(next_tok(toks, pos)?)?;
                expect_tok(toks, pos, ";")?;
                em.emit_delay_chain(cyc, &format!("shift_out {width}, {msb}"), side)?;
            }
            "shift_in" => {
                let width = parse_u32(next_tok(toks, pos)?)?;
                let order = next_tok(toks, pos)?;
                let msb = match order {
                    "msb" | "1" => 1,
                    "lsb" | "0" => 0,
                    other => return Err(format!("shift_in expected msb|lsb, got '{other}'")),
                };
                expect_tok(toks, pos, "pin")?;
                let pin = parse_u32(next_tok(toks, pos)?)?;
                let side = parse_optional_side(toks, pos)?;
                expect_tok(toks, pos, "for")?;
                let cyc = parse_u32(next_tok(toks, pos)?)?;
                expect_tok(toks, pos, ";")?;
                em.emit_delay_chain(cyc, &format!("shift_in {width}, {msb}, {pin}"), side)?;
            }
            "crc_poly" => {
                let poly = parse_u32(next_tok(toks, pos)?)?;
                expect_tok(toks, pos, ";")?;
                em.emit_instr(format!("movl r0, 0x{:02x}", poly & 0xFF), 1);
                em.emit_instr(format!("movh r0, 0x{:02x}", (poly >> 8) & 0xFF), 1);
                em.emit_instr("crc_poly_lo r0".into(), 1);
                if poly > 0xFFFF {
                    em.emit_instr(format!("movl r0, 0x{:02x}", (poly >> 16) & 0xFF), 1);
                    em.emit_instr(format!("movh r0, 0x{:02x}", (poly >> 24) & 0xFF), 1);
                    em.emit_instr("crc_poly_hi r0".into(), 1);
                }
            }
            "crc_cfg" => {
                let w = parse_u32(next_tok(toks, pos)?)?;
                let mode = next_tok(toks, pos)?;
                let refl = match mode { "lsb" | "1" => 1, _ => 0 };
                expect_tok(toks, pos, ";")?;
                em.emit_instr(format!("crc_cfg {w}, {refl}"), 1);
            }
            "asm" => {
                let lit = next_tok(toks, pos)?;
                if !(lit.starts_with('"') && lit.ends_with('"')) {
                    return Err(format!("asm expects quoted string, got {lit}"));
                }
                let inner = &lit[1..lit.len() - 1];
                expect_tok(toks, pos, ";")?;
                // Estimate delay if trailing [d] present
                let mut cyc = 1u32;
                if let Some(br) = inner.rfind('[') {
                    if let Some(end) = inner[br..].find(']') {
                        if let Ok(d) = inner[br + 1..br + end].trim().parse::<u32>() {
                            cyc = 1 + d;
                        }
                    }
                }
                em.emit_instr(inner.to_string(), cyc);
            }
            "loop" => {
                let cnt = parse_u32(next_tok(toks, pos)?)?;
                if cnt == 0 {
                    return Err("loop count must be >= 1".into());
                }
                let lbl_end = em.fresh_label("cdsl_lend");
                em.emit_instr(format!("movl r1, {cnt}"), 1);
                em.emit_instr(format!("loop_set r1, {lbl_end}"), 1);
                // Place loop end label cleanly on the LAST emitted instruction of the body
                let body_start_idx = em.lines.len();
                parse_block(toks, pos, em)?;
                // Find last non-label, non-directive instruction line inside the loop body
                let mut last_inst_idx = None;
                for i in (body_start_idx..em.lines.len()).rev() {
                    let tr = em.lines[i].trim();
                    if !tr.is_empty() && !tr.ends_with(':') && !tr.starts_with('.') {
                        last_inst_idx = Some(i);
                        break;
                    }
                }
                if let Some(li) = last_inst_idx {
                    em.lines.insert(li, format!("{lbl_end}:"));
                } else {
                    return Err("loop body cannot be empty".into());
                }
            }
            "timing" => {
                let mode = next_tok(toks, pos)?;
                let kind = match mode {
                    "exact" => {
                        let n = parse_u32(next_tok(toks, pos)?)?;
                        TimingKind::Exact(n)
                    }
                    "bounds" => {
                        let rng = next_tok(toks, pos)?;
                        let parts: Vec<&str> = rng.split("..").collect();
                        if parts.len() != 2 {
                            return Err(format!("timing bounds expects lo..hi, got '{rng}'"));
                        }
                        let lo = parse_u32(parts[0])?;
                        let hi = parse_u32(parts[1])?;
                        if lo > hi {
                            return Err(format!("timing bounds invalid: {lo} > {hi}"));
                        }
                        TimingKind::Bounds(lo, hi)
                    }
                    other => return Err(format!("timing expected exact|bounds, got '{other}'")),
                };
                let tname = next_tok(toks, pos)?.to_string();
                let dir = match &kind {
                    TimingKind::Exact(n) => format!(".timing_begin {tname} exact={n}"),
                    TimingKind::Bounds(lo, hi) => format!(".timing_begin {tname} min={lo} max={hi}"),
                };
                em.lines.push(format!("    {dir}"));
                let start_idx = em.lines.len();
                em.timing_stack.push((tname.clone(), kind.clone(), start_idx, 0));
                parse_block(toks, pos, em)?;
                let (name, k, _si, actual_cyc) = em.timing_stack.pop().unwrap();
                // Static Timing Type-Check BEFORE assembly or codegen!
                match &k {
                    TimingKind::Exact(n) => {
                        if actual_cyc != *n {
                            return Err(format!(
                                "TimingTypeError in '{name}': expected exact {n} cycles, inferred {actual_cyc} cycles"
                            ));
                        }
                    }
                    TimingKind::Bounds(lo, hi) => {
                        if actual_cyc < *lo || actual_cyc > *hi {
                            return Err(format!(
                                "TimingTypeError in '{name}': expected bounds {lo}..{hi} cycles, inferred {actual_cyc} cycles"
                            ));
                        }
                    }
                }
                em.lines.push(format!("    .timing_end {name}"));
                em.certs.push((name, k));
            }
            other => return Err(format!("unknown statement '{other}'")),
        }
    }
    expect_tok(toks, pos, "}")?;
    Ok(())
}

/// Compile a `.cdsl` source string into timing-checked Chronos-5 assembly, machine words, and Lean 4 cert.
pub fn compile_dsl(src: &str) -> Result<CompiledProtocol, String> {
    let toks = tokenize(src)?;
    let mut pos = 0;
    expect_tok(&toks, &mut pos, "protocol")?;
    let name = next_tok(&toks, &mut pos)?.to_string();
    expect_tok(&toks, &mut pos, "lane")?;
    let lane = parse_u32(next_tok(&toks, &mut pos)?)? as usize;
    if lane >= 5 {
        return Err(format!("lane {lane} out of range 0..4"));
    }
    expect_tok(&toks, &mut pos, "clock")?;
    let clock_hz = next_tok(&toks, &mut pos)?
        .replace('_', "")
        .parse::<u64>()
        .map_err(|e| format!("bad clock hz: {e}"))?;

    let mut em = Emitter::new();
    parse_block(&toks, &mut pos, &mut em)?;
    if pos != toks.len() {
        return Err(format!("unexpected trailing token '{}'", toks[pos]));
    }

    let mut asm_src = format!(
        "; AUTO-GENERATED by chronos_dslc from protocol '{name}'\n\
         .lane {lane}\n\
         .clock_hz {clock_hz}\n\n"
    );
    for l in &em.lines {
        asm_src.push_str(l);
        asm_src.push('\n');
    }

    let assembled = assemble(&asm_src)?;
    if assembled.words.len() > 256 {
        return Err(format!("protocol '{name}' exceeds 256 SRAM words ({})", assembled.words.len()));
    }
    // Independent post-assembly verification against decoded machine words
    let timings = verify_timings(&assembled)?;
    for ann in &assembled.timings {
        let sum: u32 = assembled.words[ann.start_pc..ann.end_pc].iter().map(|&w| instr_cycles(w).0).sum();
        if let Some(ex) = ann.exact_req {
            if sum != ex {
                return Err(format!("post-asm exact timing mismatch in '{}': {sum} != {ex}", ann.name));
            }
        }
    }

    let mut lean_src = format!(
        "-- AUTO-GENERATED by chronos_dslc for protocol '{name}'\n\
         import Chronos.Timing\n\n\
         namespace Chronos.Dsl.{name}\n\n\
         open Chronos.Timing\n\n"
    );
    for ann in &assembled.timings {
        if let Some(ex) = ann.exact_req {
            lean_src.push_str(&emit_lean_certificate(&ann.name, &assembled, ann.start_pc, ann.end_pc, ex));
            lean_src.push('\n');
        } else if let (Some(lo), Some(hi)) = (ann.min_req, ann.max_req) {
            lean_src.push_str(&emit_lean_bounded_certificate(&ann.name, &assembled, ann.start_pc, ann.end_pc, lo, hi));
            lean_src.push('\n');
        }
    }
    lean_src.push_str(&format!("end Chronos.Dsl.{name}\n"));

    Ok(CompiledProtocol {
        name,
        lane,
        clock_hz,
        asm_src,
        assembled,
        lean_src,
        timings,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::PathBuf;

    #[test]
    fn compile_all_6_cdsl_examples_and_verify_timings() {
        let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).parent().unwrap().parent().unwrap().to_path_buf();
        let dsl_dir = root.join("dsl");
        let names = ["uart_tx", "spi_m0", "ws2812b", "dshot600", "i2c_bit", "hdlc_bit"];
        for name in names {
            let p = dsl_dir.join(format!("{name}.cdsl"));
            let src = std::fs::read_to_string(&p)
                .unwrap_or_else(|e| panic!("missing {}: {e}", p.display()));
            let cp = compile_dsl(&src)
                .unwrap_or_else(|e| panic!("failed compiling {name}.cdsl: {e}"));
            assert!(cp.assembled.words.len() <= 256, "{name} too large");
            assert!(!cp.timings.is_empty(), "{name} must have >=1 timing cert");
            assert!(cp.lean_src.contains("theorem "), "{name} missing Lean theorem");
            assert!(!cp.lean_src.contains("sorryAx"), "{name} contains sorryAx!");
            assert!(!cp.lean_src.contains("native_decide"), "{name} contains native_decide!");
        }
    }

    #[test]
    fn negative_timing_type_errors_rejected_at_compile_time() {
        let mistimed_exact_plus1 = r#"
protocol bad_plus1 lane 0 clock 60000000 {
    timing exact 60 bad_bit {
        drive 0x00 for 61;
    }
    halt;
}
"#;
        let err1 = compile_dsl(mistimed_exact_plus1).unwrap_err();
        assert!(err1.contains("TimingTypeError") && err1.contains("60") && err1.contains("61"), "unexpected: {err1}");

        let mistimed_exact_minus1 = r#"
protocol bad_minus1 lane 0 clock 60000000 {
    timing exact 60 bad_bit {
        drive 0x00 for 59;
    }
    halt;
}
"#;
        let err2 = compile_dsl(mistimed_exact_minus1).unwrap_err();
        assert!(err2.contains("TimingTypeError") && err2.contains("60") && err2.contains("59"), "unexpected: {err2}");

        let out_of_bounds = r#"
protocol bad_bounds lane 0 clock 60000000 {
    timing bounds 20..40 bad_pulse {
        drive 0x01 for 41;
    }
    halt;
}
"#;
        let err3 = compile_dsl(out_of_bounds).unwrap_err();
        assert!(err3.contains("TimingTypeError") && err3.contains("20..40") && err3.contains("41"), "unexpected: {err3}");
    }

    #[test]
    fn uart_tx_cdsl_executes_exact_60c_in_golden_model() {
        let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).parent().unwrap().parent().unwrap().to_path_buf();
        let src = std::fs::read_to_string(root.join("dsl/uart_tx.cdsl")).unwrap();
        let cp = compile_dsl(&src).unwrap();
        let mut lane = chronos_golden::Lane::new(0);
        lane.load_program(&cp.assembled.words);
        lane.tx_fifo.push_back(b'A');
        lane.running = true;
        let mut wave = Vec::new();
        for cyc in 0..800u16 {
            lane.step_cycle(cyc, 0, false, 0);
            wave.push(lane.pin_out & 1);
            if lane.halted {
                break;
            }
        }
        // Decode 8N1 LSB-first at exact 60 cycles/bit
        let mut i = 1;
        while i < wave.len() && wave[i] == 0 { i += 1; } // idle high
        while i < wave.len() && wave[i] == 1 { i += 1; } // start low
        let mut got = 0u8;
        for b in 0..8 {
            got |= wave[i + 60 * (b + 1) + 30] << b;
        }
        assert_eq!(got, b'A', "uart_tx.cdsl decoded 0x{got:02x} != 'A'");
    }
}
