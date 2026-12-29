//! Chronos ISA v1.0 assembler, disassembler, and static timing verifier.

pub mod timing;

use isa_spec::*;
use std::collections::HashMap;

#[derive(Clone, Debug)]
pub struct TimingAnnotation {
    pub name: String,
    pub start_pc: usize,
    pub end_pc: usize,
    pub min_req: Option<u32>,
    pub max_req: Option<u32>,
    pub exact_req: Option<u32>,
}

#[derive(Clone, Debug)]
pub struct AssembledProgram {
    pub lane: usize,
    pub clock_hz: u64,
    pub words: Vec<u32>,
    pub labels: HashMap<String, u16>,
    pub timings: Vec<TimingAnnotation>,
}

fn parse_num(tok: &str, consts: &HashMap<String, u32>) -> Result<u32, String> {
    if let Some(&v) = consts.get(tok) {
        return Ok(v);
    }
    let s = tok.replace('_', "");
    if let Some(hex) = s.strip_prefix("0x").or_else(|| s.strip_prefix("0X")) {
        u32::from_str_radix(hex, 16).map_err(|e| format!("bad hex '{tok}': {e}"))
    } else if let Some(bin) = s.strip_prefix("0b").or_else(|| s.strip_prefix("0B")) {
        u32::from_str_radix(bin, 2).map_err(|e| format!("bad bin '{tok}': {e}"))
    } else {
        s.parse::<u32>()
            .map_err(|e| format!("bad number/const '{tok}': {e}"))
    }
}

fn parse_reg(tok: &str) -> Result<u8, String> {
    match tok.to_ascii_uppercase().as_str() {
        "R0" => Ok(REG_R0),
        "R1" => Ok(REG_R1),
        "R2" => Ok(REG_R2),
        "R3" => Ok(REG_R3),
        "OSR" => Ok(REG_OSR),
        "ISR" => Ok(REG_ISR),
        "DL" | "DEADLINE" => Ok(REG_DEADLINE),
        "DELTA" | "EDGE_DELTA" => Ok(REG_EDGE_DELTA),
        "AUX" => Ok(REG_AUX),
        "STATUS" => Ok(REG_STATUS),
        _ => Err(format!("unknown register '{tok}'")),
    }
}

fn parse_target(
    tok: &str,
    labels: &HashMap<String, u16>,
    consts: &HashMap<String, u32>,
) -> Result<u16, String> {
    if let Some(&addr) = labels.get(tok) {
        return Ok(addr);
    }
    let v = parse_num(tok, consts)?;
    if v > 511 {
        return Err(format!("target/imm9 {v} out of range (0..511)"));
    }
    Ok(v as u16)
}

fn strip_comment(line: &str) -> &str {
    let l = line.split(';').next().unwrap_or("");
    l.split("//").next().unwrap_or("").trim()
}

fn tokenize_args(rest: &str) -> (Vec<String>, bool, u8, u8) {
    // Extract optional trailing `side <val>` and `[<delay>]`
    let mut side_en = false;
    let mut side_val = 0u8;
    let mut delay = 0u8;

    let raw_toks: Vec<&str> = rest
        .split(|c: char| c == ',' || c.is_whitespace())
        .filter(|t| !t.is_empty())
        .collect();
    let mut args = Vec::new();
    let mut i = 0;
    while i < raw_toks.len() {
        let t = raw_toks[i];
        if t.eq_ignore_ascii_case("side") && i + 1 < raw_toks.len() {
            side_en = true;
            let vtok = raw_toks[i + 1];
            side_val = if let Some(h) = vtok.strip_prefix("0x").or_else(|| vtok.strip_prefix("0X")) {
                u8::from_str_radix(h, 16).unwrap_or(0) & 0x0F
            } else if let Some(b) = vtok.strip_prefix("0b").or_else(|| vtok.strip_prefix("0B")) {
                u8::from_str_radix(b, 2).unwrap_or(0) & 0x0F
            } else {
                vtok.parse::<u8>().unwrap_or(0) & 0x0F
            };
            i += 2;
            continue;
        }
        if t.starts_with('[') && t.ends_with(']') {
            let inner = &t[1..t.len() - 1];
            delay = inner.parse::<u8>().unwrap_or(0) & 0x1F;
            i += 1;
            continue;
        }
        args.push(t.to_string());
        i += 1;
    }
    (args, side_en, side_val, delay)
}

/// Assemble Chronos ISA v1.0 source text into machine words + metadata.
pub fn assemble(src: &str) -> Result<AssembledProgram, String> {
    let mut lane = 0usize;
    let mut clock_hz = 60_000_000u64;
    let mut consts: HashMap<String, u32> = HashMap::new();
    let mut labels: HashMap<String, u16> = HashMap::new();
    let mut ins_lines: Vec<(usize, String)> = Vec::new();
    let mut open_timings: HashMap<String, (usize, Option<u32>, Option<u32>, Option<u32>)> =
        HashMap::new();
    let mut timings: Vec<TimingAnnotation> = Vec::new();

    // Pass 1: directives, labels, constants
    for (lineno, raw) in src.lines().enumerate() {
        let mut line = strip_comment(raw);
        if line.is_empty() {
            continue;
        }
        // Handle leading label(s)
        while let Some(pos) = line.find(':') {
            let maybe_label = line[..pos].trim();
            if !maybe_label.is_empty() && !maybe_label.contains(' ') && !maybe_label.starts_with('.') {
                labels.insert(maybe_label.to_string(), ins_lines.len() as u16);
                line = line[pos + 1..].trim();
            } else {
                break;
            }
        }
        if line.is_empty() {
            continue;
        }
        if line.starts_with('.') {
            let parts: Vec<&str> = line.split_whitespace().collect();
            match parts[0].to_ascii_lowercase().as_str() {
                ".lane" => {
                    lane = parse_num(parts.get(1).ok_or("missing .lane arg")?, &consts)? as usize;
                }
                ".clock_hz" => {
                    clock_hz =
                        parse_num(parts.get(1).ok_or("missing .clock_hz arg")?, &consts)? as u64;
                }
                ".const" => {
                    let name = parts.get(1).ok_or("missing .const name")?;
                    let val = parse_num(parts.get(2).ok_or("missing .const value")?, &consts)?;
                    consts.insert((*name).to_string(), val);
                }
                ".timing_begin" => {
                    let name = (*parts.get(1).ok_or("missing .timing_begin name")?).to_string();
                    let mut min_req = None;
                    let mut max_req = None;
                    let mut exact_req = None;
                    for kv in &parts[2..] {
                        if let Some(v) = kv.strip_prefix("exact=") {
                            exact_req = Some(parse_num(v, &consts)?);
                        } else if let Some(v) = kv.strip_prefix("min=") {
                            min_req = Some(parse_num(v, &consts)?);
                        } else if let Some(v) = kv.strip_prefix("max=") {
                            max_req = Some(parse_num(v, &consts)?);
                        }
                    }
                    open_timings.insert(name, (ins_lines.len(), min_req, max_req, exact_req));
                }
                ".timing_end" => {
                    let name = (*parts.get(1).ok_or("missing .timing_end name")?).to_string();
                    if let Some((start_pc, min_req, max_req, exact_req)) = open_timings.remove(&name)
                    {
                        timings.push(TimingAnnotation {
                            name,
                            start_pc,
                            end_pc: ins_lines.len(),
                            min_req,
                            max_req,
                            exact_req,
                        });
                    } else {
                        return Err(format!("line {}: unmatched .timing_end {name}", lineno + 1));
                    }
                }
                other => return Err(format!("line {}: unknown directive '{other}'", lineno + 1)),
            }
            continue;
        }
        ins_lines.push((lineno + 1, line.to_string()));
    }

    if !open_timings.is_empty() {
        return Err(format!("unclosed .timing_begin: {:?}", open_timings.keys()));
    }

    // Pass 2: encode instructions
    let mut words = Vec::with_capacity(ins_lines.len());
    for (lineno, line) in ins_lines {
        let mut split = line.splitn(2, char::is_whitespace);
        let mnem = split.next().unwrap().to_ascii_lowercase();
        let rest = split.next().unwrap_or("");
        let (args, side_en, side_val, delay) = tokenize_args(rest);

        let err_ctx = |m: String| format!("line {lineno} ({mnem}): {m}");
        let arg = |i: usize| -> Result<&str, String> {
            args.get(i)
                .map(|s| s.as_str())
                .ok_or_else(|| err_ctx(format!("missing argument {i}")))
        };

        let ins = match mnem.as_str() {
            "nop" => Instruction::new(Opcode::NopWait, SUB_NOP, 0, 0, side_en, side_val, delay, 0),
            "wait_at" => Instruction::new(Opcode::NopWait, SUB_WAIT_AT, 0, 0, side_en, side_val, delay, 0),
            "wait_delta" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::NopWait, SUB_WAIT_DELTA, 0, rs, side_en, side_val, delay, 0)
            }
            "wait_pin" => {
                let pin = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let lvl = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(
                    Opcode::NopWait,
                    SUB_WAIT_PIN,
                    0,
                    0,
                    side_en,
                    side_val,
                    delay,
                    (pin & 7) | ((lvl & 1) << 3),
                )
            }
            "wait_edge" => {
                let pin = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let mode = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(
                    Opcode::NopWait,
                    SUB_WAIT_EDGE,
                    0,
                    0,
                    side_en,
                    side_val,
                    delay,
                    (pin & 7) | ((mode & 3) << 3),
                )
            }
            "wait_evt" => {
                let mask = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::NopWait, SUB_WAIT_EVT, 0, 0, side_en, side_val, delay, mask)
            }
            "wait_nco" => Instruction::new(Opcode::NopWait, SUB_WAIT_NCO, 0, 0, side_en, side_val, delay, 0),
            "wait_idle" => Instruction::new(Opcode::NopWait, SUB_WAIT_IDLE, 0, 0, side_en, side_val, delay, 0),

            "pin_set" => {
                let val = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_PIN_SET, 0, 0, side_en, side_val, delay, val & 0xF)
            }
            "pin_set_r" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::PinOp, SUB_PIN_SET, 0, rs, side_en, side_val, delay, 0x100)
            }
            "pin_oe" => {
                let val = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_PIN_OE, 0, 0, side_en, side_val, delay, val & 0xF)
            }
            "pin_oe_r" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::PinOp, SUB_PIN_OE, 0, rs, side_en, side_val, delay, 0x100)
            }
            "pin_get" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let pin = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_PIN_GET, rd, 0, side_en, side_val, delay, pin & 7)
            }
            "pin_get_all" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::PinOp, SUB_PIN_GET, rd, 0, side_en, side_val, delay, 0x100)
            }
            "pin_set_bit" => {
                let pin = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let v = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_PIN_SET_BIT, 0, 0, side_en, side_val, delay, (pin & 7) | ((v & 1) << 3))
            }
            "pin_oe_bit" => {
                let pin = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let v = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_PIN_OE_BIT, 0, 0, side_en, side_val, delay, (pin & 7) | ((v & 1) << 3))
            }
            "arb_check" => {
                let pin = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_ARB_CHECK, 0, 0, side_en, side_val, delay, pin & 7)
            }
            "pin_toggle" => {
                let mask = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_PIN_TOGGLE, 0, 0, side_en, side_val, delay, mask & 0xF)
            }
            "pin_xform" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                let pin = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::PinOp, SUB_PIN_XFORM, 0, rs, side_en, side_val, delay, pin & 7)
            }

            "shift_out" => {
                let w = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let msb = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let w_enc = match w { 1 => 0, 2 => 1, 4 => 2, 8 => 3, _ => w & 3 };
                Instruction::new(Opcode::ShiftOut, SUB_SHF_RAW, 0, 0, side_en, side_val, delay, w_enc | ((msb & 1) << 3))
            }
            "shift_out_auto" => {
                let w = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let msb = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let w_enc = match w { 1 => 0, 2 => 1, 4 => 2, 8 => 3, _ => w & 3 };
                Instruction::new(Opcode::ShiftOut, SUB_SHF_RAW_AUTO, 0, 0, side_en, side_val, delay, w_enc | ((msb & 1) << 3))
            }
            "shift_peek" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let msb = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::ShiftOut, SUB_SHF_PEEK, rd, 0, side_en, side_val, delay, (msb & 1) << 3)
            }
            "shift_out_lut" => {
                let msb = args.get(0).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::ShiftOut, SUB_SHF_LUT, 0, 0, side_en, side_val, delay, ((msb & 1) << 3) | ((pin & 7) << 4))
            }
            "shift_out_lut_crc" => {
                let msb = args.get(0).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::ShiftOut, SUB_SHF_LUT_CRC, 0, 0, side_en, side_val, delay, ((msb & 1) << 3) | ((pin & 7) << 4))
            }
            "shift_out_raw_crc" => {
                let msb = args.get(0).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::ShiftOut, SUB_SHF_RAW_CRC, 0, 0, side_en, side_val, delay, (msb & 1) << 3)
            }
            "shift_out_lut_stuff" => {
                let msb = args.get(0).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let auto_inv = args.get(2).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(
                    Opcode::ShiftOut,
                    SUB_SHF_LUT_STUFF,
                    0,
                    0,
                    side_en,
                    side_val,
                    delay,
                    ((msb & 1) << 3) | ((pin & 7) << 4) | ((auto_inv & 1) << 7),
                )
            }
            "osr_imm" => {
                let v = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::ShiftOut, SUB_SHF_OSR_IMM, 0, 0, side_en, side_val, delay, v & 0xFF)
            }

            "shift_in" => {
                let w = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let msb = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(2).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let w_enc = match w { 1 => 0, 2 => 1, 4 => 2, 8 => 3, _ => w & 3 };
                Instruction::new(Opcode::ShiftIn, SUB_SHF_RAW, 0, 0, side_en, side_val, delay, w_enc | ((msb & 1) << 3) | ((pin & 7) << 4))
            }
            "shift_in_auto" => {
                let w = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let msb = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(2).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let w_enc = match w { 1 => 0, 2 => 1, 4 => 2, 8 => 3, _ => w & 3 };
                Instruction::new(Opcode::ShiftIn, SUB_SHF_RAW_AUTO, 0, 0, side_en, side_val, delay, w_enc | ((msb & 1) << 3) | ((pin & 7) << 4))
            }
            "shift_in_lut" => {
                let msb = args.get(0).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::ShiftIn, SUB_SHF_LUT, 0, 0, side_en, side_val, delay, ((msb & 1) << 3) | ((pin & 7) << 4))
            }
            "shift_in_lut_crc" => {
                let msb = args.get(0).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::ShiftIn, SUB_SHF_LUT_CRC, 0, 0, side_en, side_val, delay, ((msb & 1) << 3) | ((pin & 7) << 4))
            }
            "shift_in_crc" => {
                let msb = args.get(0).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                let pin = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::ShiftIn, SUB_SHF_RAW_CRC, 0, 0, side_en, side_val, delay, ((msb & 1) << 3) | ((pin & 7) << 4))
            }
            "clr_isr" => Instruction::new(Opcode::ShiftIn, SUB_SHF_CLR_ISR, 0, 0, side_en, side_val, delay, 0),
            "get_isr_cnt" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::ShiftIn, SUB_SHF_GET_CNT, rd, 0, side_en, side_val, delay, 0)
            }
            "rlc_clr" => Instruction::new(Opcode::ShiftIn, SUB_SHF_RLC_CLR, 0, 0, side_en, side_val, delay, 0),

            "pull" => {
                let nb = args.first().map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::FifoOp, SUB_FIFO_PULL, 0, 0, side_en, side_val, delay, nb & 1)
            }
            "push" => {
                let nb = args.first().map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::FifoOp, SUB_FIFO_PUSH, 0, 0, side_en, side_val, delay, nb & 1)
            }
            "pull_rd" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::FifoOp, SUB_FIFO_PULL_RD, rd, 0, side_en, side_val, delay, 0)
            }
            "push_rs" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::FifoOp, SUB_FIFO_PUSH_RS, 0, rs, side_en, side_val, delay, 0)
            }
            "xbar_send" => {
                let dst = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let rs = parse_reg(arg(1)?).map_err(err_ctx)?;
                Instruction::new(Opcode::FifoOp, SUB_XBAR_SEND, 0, rs, side_en, side_val, delay, dst & 7)
            }
            "xbar_recv" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::FifoOp, SUB_XBAR_RECV, rd, 0, side_en, side_val, delay, 0)
            }
            "fifo_stat" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::FifoOp, SUB_FIFO_STAT, rd, 0, side_en, side_val, delay, 0)
            }
            "fifo_clr" => Instruction::new(Opcode::FifoOp, SUB_FIFO_CLR, 0, 0, side_en, side_val, delay, 0),

            "add" | "sub" | "and" | "or" | "xor" | "shl" | "shr" | "cmp" => {
                let sub = match mnem.as_str() {
                    "add" => SUB_ALU_ADD, "sub" => SUB_ALU_SUB, "and" => SUB_ALU_AND,
                    "or" => SUB_ALU_OR, "xor" => SUB_ALU_XOR, "shl" => SUB_ALU_SHL,
                    "shr" => SUB_ALU_SHR, _ => SUB_ALU_CMP,
                };
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let rs = parse_reg(arg(1)?).map_err(err_ctx)?;
                Instruction::new(Opcode::AluR, sub, rd, rs, side_en, side_val, delay, 0)
            }
            "movl" | "movh" | "addi" | "subi" | "andi" | "ori" | "xori" | "cmpi" => {
                let sub = match mnem.as_str() {
                    "movl" => SUB_ALUI_MOVL, "movh" => SUB_ALUI_MOVH, "addi" => SUB_ALUI_ADDI,
                    "subi" => SUB_ALUI_SUBI, "andi" => SUB_ALUI_ANDI, "ori" => SUB_ALUI_ORI,
                    "xori" => SUB_ALUI_XORI, _ => SUB_ALUI_CMPI,
                };
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let imm = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::AluI, sub, rd, 0, side_en, side_val, delay, imm & 0x1FF)
            }
            "mov" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let rs = parse_reg(arg(1)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_COPY, rd, rs, side_en, side_val, delay, 0)
            }
            "bswap" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let rs = parse_reg(arg(1)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_BSWAP, rd, rs, side_en, side_val, delay, 0)
            }
            "brev8" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let rs = parse_reg(arg(1)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_BREV8, rd, rs, side_en, side_val, delay, 0)
            }
            "brev16" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let rs = parse_reg(arg(1)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_BREV16, rd, rs, side_en, side_val, delay, 0)
            }
            "ld_cyc" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_LD_CYC, rd, 0, side_en, side_val, delay, 0)
            }
            "ld_nco" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_LD_NCO, rd, 0, side_en, side_val, delay, 0)
            }
            "ld_rlc" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_LD_RLC, rd, 0, side_en, side_val, delay, 0)
            }
            "ld_dl" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Mov, SUB_MOV_LD_DL, rd, 0, side_en, side_val, delay, 0)
            }

            "crc_poly_lo" => Instruction::new(Opcode::CrcOp, SUB_CRC_POLY_LO, 0, parse_reg(arg(0)?).map_err(err_ctx)?, side_en, side_val, delay, 0),
            "crc_poly_hi" => Instruction::new(Opcode::CrcOp, SUB_CRC_POLY_HI, 0, parse_reg(arg(0)?).map_err(err_ctx)?, side_en, side_val, delay, 0),
            "crc_seed_lo" => Instruction::new(Opcode::CrcOp, SUB_CRC_SEED_LO, 0, parse_reg(arg(0)?).map_err(err_ctx)?, side_en, side_val, delay, 0),
            "crc_seed_hi" => Instruction::new(Opcode::CrcOp, SUB_CRC_SEED_HI, 0, parse_reg(arg(0)?).map_err(err_ctx)?, side_en, side_val, delay, 0),
            "crc_step" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::CrcOp, SUB_CRC_STEP, 0, rs, side_en, side_val, delay, 0)
            }
            "crc_step_i" => {
                let b = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::CrcOp, SUB_CRC_STEP, 0, 0, side_en, side_val, delay, 0x100 | (b & 1))
            }
            "crc_rd_lo" => Instruction::new(Opcode::CrcOp, SUB_CRC_RD_LO, parse_reg(arg(0)?).map_err(err_ctx)?, 0, side_en, side_val, delay, 0),
            "crc_rd_hi" => Instruction::new(Opcode::CrcOp, SUB_CRC_RD_HI, parse_reg(arg(0)?).map_err(err_ctx)?, 0, side_en, side_val, delay, 0),
            "crc_cfg" => {
                let w = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let refl = args.get(1).map(|s| parse_num(s, &consts)).transpose().map_err(err_ctx)?.unwrap_or(0) as u16;
                Instruction::new(Opcode::CrcOp, SUB_CRC_CFG, 0, 0, side_en, side_val, delay, ((w - 1) & 0x1F) | ((refl & 1) << 5))
            }

            "cfg_lut" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::CfgLane, SUB_CFG_LUT, 0, rs, side_en, side_val, delay, 0x100)
            }
            "cfg_rlc" => {
                let thresh = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let target_bit = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u16;
                let en = parse_num(arg(2)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(
                    Opcode::CfgLane,
                    SUB_CFG_RLC,
                    0,
                    0,
                    side_en,
                    side_val,
                    delay,
                    (thresh & 7) | ((target_bit & 1) << 3) | ((en & 1) << 4),
                )
            }
            "cfg_od" => {
                let mask = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::CfgLane, SUB_CFG_OD, 0, 0, side_en, side_val, delay, mask & 0xFF)
            }
            "cfg_nco" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::CfgLane, SUB_CFG_NCO, 0, rs, side_en, side_val, delay, 0)
            }
            "cfg_flags_clr" => Instruction::new(Opcode::CfgLane, SUB_CFG_FLAGS, 0, 0, side_en, side_val, delay, 0),

            "loop_set" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let target = parse_target(arg(1)?, &labels, &consts).map_err(err_ctx)?;
                Instruction::new(Opcode::LoopSet, SUB_LOOP_SET_IMM, rd, 0, side_en, side_val, delay, target)
            }
            "loop_set_const" => {
                let cnt = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                let body_len = parse_num(arg(1)?, &consts).map_err(err_ctx)? as u8;
                Instruction::new(Opcode::LoopSet, SUB_LOOP_SET_CONST, body_len & 7, 0, side_en, side_val, delay, cnt & 0xFF)
            }
            "loop_rd" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::LoopSet, SUB_LOOP_RD, rd, 0, side_en, side_val, delay, 0)
            }
            "loop_cancel" => Instruction::new(Opcode::LoopSet, SUB_LOOP_CANCEL, 0, 0, side_en, side_val, delay, 0),

            "jmp" => {
                let target = parse_target(arg(0)?, &labels, &consts).map_err(err_ctx)?;
                Instruction::new(Opcode::Jmp, SUB_JMP_ABS, 0, 0, side_en, side_val, delay, target)
            }
            "jmp_ind" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::Jmp, SUB_JMP_IND, 0, rs, side_en, side_val, delay, 0)
            }
            "call" => {
                let target = parse_target(arg(0)?, &labels, &consts).map_err(err_ctx)?;
                Instruction::new(Opcode::Jmp, SUB_JMP_CALL, 0, 0, side_en, side_val, delay, target)
            }
            "ret" => Instruction::new(Opcode::Jmp, SUB_JMP_RET, 0, 0, side_en, side_val, delay, 0),

            "bz" | "bnz" | "bc" | "brlc" => {
                let sub = match mnem.as_str() {
                    "bz" => SUB_BR_BZ, "bnz" => SUB_BR_BNZ, "bc" => SUB_BR_BC, _ => SUB_BR_BRLC,
                };
                let target = parse_target(arg(0)?, &labels, &consts).map_err(err_ctx)?;
                Instruction::new(Opcode::BrCond, sub, 0, 0, side_en, side_val, delay, target)
            }
            "bpin_hi" | "bpin_lo" => {
                let sub = if mnem == "bpin_hi" { SUB_BR_BPIN_HI } else { SUB_BR_BPIN_LO };
                let pin = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u8;
                let target = parse_target(arg(1)?, &labels, &consts).map_err(err_ctx)?;
                Instruction::new(Opcode::BrCond, sub, pin & 7, 0, side_en, side_val, delay, target)
            }
            "btx_ne" | "brx_nf" | "bxbar" | "barb" => {
                let sel = match mnem.as_str() {
                    "btx_ne" => 0, "brx_nf" => 1, "bxbar" => 2, _ => 3,
                };
                let target = parse_target(arg(0)?, &labels, &consts).map_err(err_ctx)?;
                Instruction::new(Opcode::BrCond, SUB_BR_BFIFO, sel, 0, side_en, side_val, delay, target)
            }
            "djnz" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                let target = parse_target(arg(1)?, &labels, &consts).map_err(err_ctx)?;
                Instruction::new(Opcode::BrCond, SUB_BR_DJNZ, rd, 0, side_en, side_val, delay, target)
            }

            "evt_trig" => {
                let m = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::EvtOp, SUB_EVT_TRIG, 0, 0, side_en, side_val, delay, m & 0xFF)
            }
            "evt_clr" => {
                let m = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::EvtOp, SUB_EVT_CLR, 0, 0, side_en, side_val, delay, m & 0xFF)
            }
            "sync_dl" => {
                let imm = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::EvtOp, SUB_EVT_SYNC_DL, 0, 0, side_en, side_val, delay, imm & 0x1FF)
            }
            "add_dl" => {
                let imm = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::EvtOp, SUB_EVT_ADD_DL, 0, 0, side_en, side_val, delay, imm & 0x1FF)
            }
            "add_dl_r" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::EvtOp, SUB_EVT_ADD_DL_R, 0, rs, side_en, side_val, delay, 0)
            }
            "evt_wait_r" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::EvtOp, SUB_EVT_WAIT_MASK, 0, rs, side_en, side_val, delay, 0)
            }
            "evt_rd" => {
                let rd = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::EvtOp, SUB_EVT_RD, rd, 0, side_en, side_val, delay, 0)
            }
            "dl_chk" => Instruction::new(Opcode::EvtOp, SUB_EVT_DL_CHK, 0, 0, side_en, side_val, delay, 0),

            "nco_reset" => Instruction::new(Opcode::NcoOp, SUB_NCO_RESET, 0, 0, side_en, side_val, delay, 0),
            "nco_tick" => Instruction::new(Opcode::NcoOp, SUB_NCO_TICK, 0, 0, side_en, side_val, delay, 0),
            "nco_set_inc" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::NcoOp, SUB_NCO_SET_INC, 0, rs, side_en, side_val, delay, 0)
            }
            "nco_add_phase" => {
                let rs = parse_reg(arg(0)?).map_err(err_ctx)?;
                Instruction::new(Opcode::NcoOp, SUB_NCO_ADD_PHASE, 0, rs, side_en, side_val, delay, 0)
            }

            "halt" => Instruction::new(Opcode::HaltTrap, SUB_HALT, 0, 0, side_en, side_val, delay, 0),
            "trap" => {
                let code = parse_num(arg(0)?, &consts).map_err(err_ctx)? as u16;
                Instruction::new(Opcode::HaltTrap, SUB_TRAP, 0, 0, side_en, side_val, delay, code & 0xFF)
            }

            other => return Err(format!("line {lineno}: unknown mnemonic '{other}'")),
        };
        words.push(ins.encode());
    }

    Ok(AssembledProgram {
        lane,
        clock_hz,
        words,
        labels,
        timings,
    })
}

/// Disassemble a 32-bit Chronos instruction word to canonical text.
pub fn disassemble(word: u32) -> String {
    let ins = Instruction::decode(word);
    let mut s = format!("{:?}(sub={}, rd={}, rs={}, imm={})", ins.op, ins.sub, ins.rd, ins.rs, ins.imm9);
    if ins.side_en {
        s.push_str(&format!(" side 0x{:X}", ins.side_val));
    }
    if ins.delay > 0 {
        s.push_str(&format!(" [{}]", ins.delay));
    }
    s
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn assemble_and_verify_timing() {
        let src = r#"
            .lane 0
            .clock_hz 60000000
            .timing_begin manchester_bit exact=6
            side_a:
                shift_out_lut_crc 1, 0 side 0x1 [2]
                nop side 0x2 [2]
            .timing_end manchester_bit
                halt
        "#;
        let prog = assemble(src).unwrap();
        assert_eq!(prog.words.len(), 3);
        let report = timing::verify_timings(&prog).unwrap();
        assert_eq!(report[0].min_cycles, 6);
        assert_eq!(report[0].max_cycles, 6);
        assert!(disassemble(prog.words[0]).contains("side 0x1"));
        assert!(disassemble(prog.words[0]).contains("[2]"));
    }

    #[test]
    fn assemble_extended_mnemonics() {
        let src = r#"
            pin_get_all r0
            shift_out_auto 4, 1
            shift_peek r1, 1
            shift_in_auto 1, 0, 2
            shift_in_lut 0, 2
            shift_in_lut_crc 0, 2
            get_isr_cnt r2
            bswap r0, r1
            brev8 r1, r2
            brev16 r2, r3
            ld_nco r0
            ld_dl r1
            loop_set_const 8, 2
            loop_rd r3
            jmp_ind r0
        tgt:
            btx_ne tgt
            brx_nf tgt
            bxbar tgt
            barb tgt
            add_dl_r r0
            evt_wait_r r1
            evt_rd r2
            dl_chk
            nco_reset
            nco_tick
            nco_set_inc r0
            nco_add_phase r1
            halt
        "#;
        let prog = assemble(src).unwrap();
        assert_eq!(prog.words.len(), 28);
        assert_eq!(Instruction::decode(prog.words[0]).op, Opcode::PinOp);
        assert_eq!(Instruction::decode(prog.words[1]).sub, SUB_SHF_RAW_AUTO);
        assert_eq!(Instruction::decode(prog.words[15]).rd, 0); // btx_ne
        assert_eq!(Instruction::decode(prog.words[18]).rd, 3); // barb
        assert_eq!(Instruction::decode(prog.words[23]).op, Opcode::NcoOp);
    }
}
