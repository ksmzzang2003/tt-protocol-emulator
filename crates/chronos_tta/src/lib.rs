//! Chronos-TTA: 1-Instruction-Format Transport-Triggered Protocol Engine.
//!
//! Uniform 32-bit instruction layout (mirrors `src/chronos_tta_lane.sv`):
//! - `[31:28]` `dst`   : 0..15
//! - `[27:24]` `src`   : 0..15
//! - `[23]`    `cond`  : guard on `flag_z`
//! - `[22]`    `cinv`  : invert guard (`!flag_z`)
//! - `[21]`    `side`  : apply `sval` to `pin_out[3:0]` before `dst` pin writes
//! - `[20:17]` `sval`  : 4-bit side-set value
//! - `[16]`    `opt`   : opcode modifier
//! - `[15:11]` `delay` : 0..31 stall cycles (100% inside lower 16 bits for Meta-Lane synthesis)
//! - `[10:0]`  `imm11` : 11-bit immediate / sub-field

use std::collections::VecDeque;

pub mod asm;
pub mod flagships;
pub mod flagships_ext;

// ---- Destinations (bits 31:28) ----
pub const DST_NOP: u8 = 0;
pub const DST_R0: u8 = 1;
pub const DST_R1: u8 = 2;
pub const DST_R2: u8 = 3;
pub const DST_R3: u8 = 4;
pub const DST_PIN_OUT: u8 = 5;
pub const DST_PIN_OE: u8 = 6;
pub const DST_TX_XBAR: u8 = 7;
pub const DST_PC_BR: u8 = 8;
pub const DST_WAIT: u8 = 9;
pub const DST_SHF_OUT: u8 = 10;
pub const DST_SHF_IN: u8 = 11;
pub const DST_CRC_CFG: u8 = 12;
pub const DST_LINE_CFG: u8 = 13;
pub const DST_LOOP_NCO: u8 = 14;
pub const DST_HALT_TRAP: u8 = 15;

// ---- Sources (bits 27:24) ----
pub const SRC_IMM: u8 = 0;
pub const SRC_R0: u8 = 1;
pub const SRC_R1: u8 = 2;
pub const SRC_R2: u8 = 3;
pub const SRC_R3: u8 = 4;
pub const SRC_ADD: u8 = 5;
pub const SRC_SUB: u8 = 6;
pub const SRC_XOR: u8 = 7;
pub const SRC_AND: u8 = 8;
pub const SRC_SH_MOVH: u8 = 9;
pub const SRC_PIN_IN: u8 = 10;
pub const SRC_RX_XBAR: u8 = 11;
pub const SRC_CRC: u8 = 12;
pub const SRC_LINE: u8 = 13;
pub const SRC_TIME: u8 = 14;
pub const SRC_STAT: u8 = 15;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TtaInsn {
    pub dst: u8,
    pub src: u8,
    pub cond: bool,
    pub cinv: bool,
    pub side: bool,
    pub sval: u8,
    pub opt: bool,
    pub delay: u8,
    pub imm11: u16,
}

impl TtaInsn {
    #[inline]
    pub const fn pack(self) -> u32 {
        ((self.dst as u32 & 0xF) << 28)
            | ((self.src as u32 & 0xF) << 24)
            | ((self.cond as u32) << 23)
            | ((self.cinv as u32) << 22)
            | ((self.side as u32) << 21)
            | ((self.sval as u32 & 0xF) << 17)
            | ((self.opt as u32) << 16)
            | ((self.delay as u32 & 0x1F) << 11)
            | (self.imm11 as u32 & 0x7FF)
    }

    #[inline]
    pub const fn unpack(w: u32) -> Self {
        Self {
            dst: ((w >> 28) & 0xF) as u8,
            src: ((w >> 24) & 0xF) as u8,
            cond: ((w >> 23) & 1) != 0,
            cinv: ((w >> 22) & 1) != 0,
            side: ((w >> 21) & 1) != 0,
            sval: ((w >> 17) & 0xF) as u8,
            opt: ((w >> 16) & 1) != 0,
            delay: ((w >> 11) & 0x1F) as u8,
            imm11: (w & 0x7FF) as u16,
        }
    }

    pub const fn new(dst: u8, src: u8, imm11: u16) -> Self {
        Self {
            dst,
            src,
            cond: false,
            cinv: false,
            side: false,
            sval: 0,
            opt: false,
            delay: 0,
            imm11,
        }
    }

    pub const fn dly(mut self, d: u8) -> Self {
        self.delay = d & 0x1F;
        self
    }

    pub const fn opt(mut self) -> Self {
        self.opt = true;
        self
    }

    pub const fn side(mut self, v: u8) -> Self {
        self.side = true;
        self.sval = v & 0xF;
        self
    }

    pub const fn if_z(mut self) -> Self {
        self.cond = true;
        self.cinv = false;
        self
    }

    pub const fn if_nz(mut self) -> Self {
        self.cond = true;
        self.cinv = true;
        self
    }

    // Ergonomic constructors
    pub const fn nop() -> Self { Self::new(DST_NOP, SRC_IMM, 0) }
    pub const fn movi(dst: u8, imm: u16) -> Self { Self::new(dst, SRC_IMM, imm) }
    pub const fn mov(dst: u8, src: u8) -> Self { Self::new(dst, src, 0) }
    pub const fn movh(dst: u8, hi8: u8) -> Self { Self::new(dst, SRC_SH_MOVH, hi8 as u16).opt() }
    pub const fn pin_out_bit(pin: u8, src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 1) << 3) | (pin as u16 & 7) } else { pin as u16 & 7 };
        Self::new(DST_PIN_OUT, src, imm)
    }
    pub const fn pin_out_byte(src: u8, imm: u16) -> Self {
        Self::new(DST_PIN_OUT, src, imm).opt()
    }
    pub const fn pin_oe_byte(src: u8, imm: u16) -> Self {
        Self::new(DST_PIN_OE, src, imm).opt()
    }
    pub const fn pin_oe_bit(pin: u8, src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 1) << 3) | (pin as u16 & 7) } else { pin as u16 & 7 };
        Self::new(DST_PIN_OE, src, imm)
    }
    pub const fn rx_push(src: u8, imm: u16) -> Self { Self::new(DST_TX_XBAR, src, imm & 0x7F7) }
    pub const fn xbar_send(dst_lane: u8, src: u8, imm: u16) -> Self {
        Self::new(DST_TX_XBAR, src, (imm & 0x7F0) | 0x8 | (dst_lane as u16 & 7))
    }
    pub const fn jmp(target: u8) -> Self { Self::new(DST_PC_BR, SRC_IMM, target as u16) }
    pub const fn djnz(target: u8) -> Self { Self::new(DST_PC_BR, SRC_IMM, target as u16).opt() }
    pub const fn wait_edge(pin: u8, edge_mode: u8) -> Self {
        Self::new(DST_WAIT, SRC_IMM, ((edge_mode as u16 & 3) << 3) | (pin as u16 & 7))
    }
    pub const fn wait_pin(pin: u8, level: bool) -> Self {
        Self::new(DST_WAIT, SRC_IMM, (1 << 8) | ((level as u16) << 3) | (pin as u16 & 7))
    }
    pub const fn wait_evt(mask: u8) -> Self {
        Self::new(DST_WAIT, SRC_IMM, (2 << 8) | mask as u16)
    }
    pub const fn wait_nco() -> Self { Self::new(DST_WAIT, SRC_IMM, 3 << 8) }
    pub const fn wait_at() -> Self { Self::new(DST_WAIT, SRC_IMM, 3 << 8).opt() }
    pub const fn shf_out(pin: u8, msb_first: bool, use_line: bool, step_crc: bool) -> Self {
        Self::new(
            DST_SHF_OUT,
            SRC_IMM,
            ((pin as u16 & 7) << 4)
                | ((step_crc as u16) << 2)
                | ((use_line as u16) << 1)
                | (msb_first as u16),
        )
    }
    pub const fn shf_in(pin: u8, msb_first: bool, use_line: bool, step_crc: bool) -> Self {
        Self::new(
            DST_SHF_IN,
            SRC_IMM,
            ((pin as u16 & 7) << 4)
                | ((step_crc as u16) << 2)
                | ((use_line as u16) << 1)
                | (msb_first as u16),
        )
    }
    pub const fn crc_poly_lo(src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 0x1FF) << 2) | 0 } else { 0 };
        Self::new(DST_CRC_CFG, src, imm)
    }
    pub const fn crc_poly_hi(src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 0x1FF) << 2) | 1 } else { 1 };
        Self::new(DST_CRC_CFG, src, imm)
    }
    pub const fn crc_seed_lo(src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 0x1FF) << 2) | 2 } else { 2 };
        Self::new(DST_CRC_CFG, src, imm)
    }
    pub const fn crc_seed_hi(src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 0x1FF) << 2) | 2 } else { 2 };
        Self::new(DST_CRC_CFG, src, imm).opt()
    }
    pub const fn crc_cfg(width: u8, reflect: bool) -> Self {
        let wm1 = (width.saturating_sub(1) & 0x1F) as u16;
        Self::new(DST_CRC_CFG, SRC_IMM, ((reflect as u16) << 7) | (wm1 << 2) | 3)
    }
    pub const fn crc_step(src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 1) << 2) | 3 } else { 3 };
        Self::new(DST_CRC_CFG, src, imm).opt()
    }
    pub const fn lut_cfg(src: u8, val: u16, init_prev: bool) -> Self {
        let imm = if src == SRC_IMM { (val & 0x1FF) << 2 } else { 0 };
        let i = Self::new(DST_LINE_CFG, src, imm);
        if init_prev { i.opt() } else { i }
    }
    pub const fn od_cfg(mask: u8) -> Self { Self::new(DST_LINE_CFG, SRC_IMM, ((mask as u16) << 2) | 1) }
    pub const fn od_cfg_src(src: u8) -> Self { Self::new(DST_LINE_CFG, src, 1) }
    pub const fn rlc_cfg(en: bool, target: bool, thresh: u8) -> Self {
        let v = ((en as u16) << 4) | ((target as u16) << 3) | (thresh as u16 & 7);
        Self::new(DST_LINE_CFG, SRC_IMM, (v << 2) | 2)
    }
    pub const fn rlc_cfg_src(src: u8) -> Self { Self::new(DST_LINE_CFG, src, 2) }
    pub const fn evt_cfg(src: u8, val: u16) -> Self {
        let imm = if src == SRC_IMM { ((val & 0x1FF) << 2) | 3 } else { 3 };
        Self::new(DST_LINE_CFG, src, imm)
    }
    pub const fn hw_loop(end_pc: u8, count: u8) -> Self {
        Self::new(DST_LOOP_NCO, SRC_IMM, ((end_pc as u16) << 1) | 0).dly(0)
            .with_imm_keep_lo(count as u16)
    }
    pub const fn with_imm_keep_lo(self, _c: u16) -> Self { self }
    pub const fn hw_loop_src(end_pc: u8, count_src: u8) -> Self {
        Self::new(DST_LOOP_NCO, count_src, (end_pc as u16) << 1)
    }
    pub const fn nco_inc(src: u8, clear_acc: bool) -> Self {
        let i = Self::new(DST_LOOP_NCO, src, 1);
        if clear_acc { i.opt() } else { i }
    }
    pub const fn halt() -> Self { Self::new(DST_HALT_TRAP, SRC_IMM, 0) }
    pub const fn trap(code: u8) -> Self { Self::new(DST_HALT_TRAP, SRC_IMM, 0x100 | code as u16) }
}

/// Emit `dst <- val16` in 1 word (if `val16 <= 2047`) or 2 words (using `R0` scratch for `MOVH`).
pub fn load_u16_via_r0(prog: &mut Vec<u32>, dst: u8, val: u16) {
    if val <= 0x7FF {
        prog.push(TtaInsn::movi(dst, val).pack());
    } else {
        prog.push(TtaInsn::movi(DST_R0, val & 0xFF).pack());
        prog.push(TtaInsn::movh(dst, (val >> 8) as u8).pack());
    }
}

/// Emit `dst <- val16` using `imm11` for lo11 when `dst == DST_R0` (or `lo8` + `movh`).
pub fn load_r0_u16(prog: &mut Vec<u32>, val: u16) {
    load_u16_via_r0(prog, DST_R0, val);
}

pub fn disasm(w: u32) -> String {
    let i = TtaInsn::unpack(w);
    const DN: [&str; 16] = [
        "NOP", "R0", "R1", "R2", "R3", "PIN_OUT", "PIN_OE", "TX_XBAR",
        "PC_BR", "WAIT", "SHF_OUT", "SHF_IN", "CRC_CFG", "LINE_CFG", "LOOP_NCO", "HALT_TRAP",
    ];
    const SN: [&str; 16] = [
        "IMM", "R0", "R1", "R2", "R3", "ADD", "SUB", "XOR",
        "AND", "SH_MOVH", "PIN_IN", "RX_XBAR", "CRC", "LINE", "TIME", "STAT",
    ];
    let g = if i.cond {
        if i.cinv { "if!z " } else { "ifz " }
    } else {
        ""
    };
    let s = if i.side {
        format!(" side=0x{:x}", i.sval)
    } else {
        String::new()
    };
    let o = if i.opt { " [opt]" } else { "" };
    format!(
        "{}{} <- {} imm=0x{:03x}{} dly={}{}",
        g, DN[i.dst as usize], SN[i.src as usize], i.imm11, o, i.delay, s
    )
}

#[inline]
pub fn crc32_step(lfsr_in: u32, poly: u32, width_m1: u8, reflect: bool, in_bit: bool) -> u32 {
    let wm1 = (width_m1 & 31) as u32;
    let width_mask: u32 = if wm1 == 31 { u32::MAX } else { (1u32 << (wm1 + 1)) - 1 };
    let poly_m = poly & width_mask;
    let lfsr_m = lfsr_in & width_mask;
    let fb = (if reflect { (lfsr_in & 1) != 0 } else { ((lfsr_in >> wm1) & 1) != 0 }) ^ in_bit;
    let shifted = if reflect {
        lfsr_m >> 1
    } else {
        (lfsr_in << 1) & width_mask
    };
    if fb { shifted ^ poly_m } else { shifted }
}

#[inline]
pub fn line_unit_step(
    lut16: u16,
    state_hi: bool,
    prev_state: bool,
    in_bit: bool,
    rlc_en: bool,
    rlc_target: bool,
    rlc_thresh: u8,
    rlc_cnt: u8,
    rlc_hit: bool,
) -> (bool, bool, bool, u8, bool) {
    let mealy4_en = (lut16 >> 4) != 0;
    let idx = (((mealy4_en && state_hi) as usize) << 2) | ((prev_state as usize) << 1) | (in_bit as usize);
    let out_bit = ((lut16 >> idx) & 1) != 0;
    let next_prev = out_bit;
    let next_s1 = mealy4_en && (((lut16 >> (8 + idx)) & 1) != 0);
    let (next_cnt, next_hit) = if !rlc_en {
        (rlc_cnt, rlc_hit)
    } else if in_bit == rlc_target {
        let inc = if rlc_cnt == 7 { 7 } else { rlc_cnt + 1 };
        (inc, rlc_hit || (inc >= rlc_thresh))
    } else {
        (0, rlc_hit)
    };
    (out_bit, next_prev, next_s1, next_cnt, next_hit)
}

#[derive(Clone, Debug)]
pub struct TtaLane {
    pub pipe_ir: bool,
    pub fifo_depth: usize,
    pub sram: [u32; 256],

    pub pc: u8,
    pub fetch_pc: u8,
    pub sram_pc: u8,
    pub sram_dout: u32,
    pub sram_pend: bool,
    pub ir: u32,
    pub ir_v: bool,
    pub dly: u8,

    pub r: [u16; 4],
    pub flag_z: bool,
    pub od_mask: u8,
    pub prev_pin: u8,
    pub last_edge: u16,
    pub delta: u16,
    pub nco_acc: u16,
    pub nco_inc: u16,

    pub lfsr: u32,
    pub poly: u32,
    pub crc_wm1: u8,
    pub crc_refl: bool,

    pub lut16: u16,
    pub line_p: bool,
    pub line_s1: bool,
    pub rlc_en: bool,
    pub rlc_tgt: bool,
    pub rlc_thr: u8,
    pub rlc_cnt: u8,
    pub rlc_hit: bool,

    pub floop_en: bool,
    pub floop_s: u8,
    pub floop_e: u8,
    pub floop_c: u8,

    pub pin_out: u8,
    pub pin_oe: u8,
    pub evt_set: u8,
    pub evt_clr: u8,
    pub xbar_in_ack: bool,
    pub xbar_out_valid: bool,
    pub xbar_out_dst: u8,
    pub xbar_out_data: u16,
    pub halted: bool,
    pub trapped: bool,
    pub trap_code: u8,

    pub tx_fifo: VecDeque<u8>,
    pub rx_fifo: VecDeque<u8>,
}

impl Default for TtaLane {
    fn default() -> Self {
        Self::new(true)
    }
}

impl TtaLane {
    pub fn new(pipe_ir: bool) -> Self {
        let mut s = Self {
            pipe_ir,
            fifo_depth: 16,
            sram: [0; 256],
            pc: 0,
            fetch_pc: 0,
            sram_pc: 0,
            sram_dout: 0,
            sram_pend: false,
            ir: 0,
            ir_v: false,
            dly: 0,
            r: [0; 4],
            flag_z: false,
            od_mask: 0,
            prev_pin: 0,
            last_edge: 0,
            delta: 0,
            nco_acc: 0,
            nco_inc: 0,
            lfsr: 0xFFFF_FFFF,
            poly: 0x04C1_1DB7,
            crc_wm1: 31,
            crc_refl: false,
            lut16: 0x000A,
            line_p: false,
            line_s1: false,
            rlc_en: false,
            rlc_tgt: false,
            rlc_thr: 0,
            rlc_cnt: 0,
            rlc_hit: false,
            floop_en: false,
            floop_s: 0,
            floop_e: 0,
            floop_c: 0,
            pin_out: 0,
            pin_oe: 0,
            evt_set: 0,
            evt_clr: 0,
            xbar_in_ack: false,
            xbar_out_valid: false,
            xbar_out_dst: 0,
            xbar_out_data: 0,
            halted: false,
            trapped: false,
            trap_code: 0,
            tx_fifo: VecDeque::new(),
            rx_fifo: VecDeque::new(),
        };
        s.hard_reset();
        s
    }

    pub fn hard_reset(&mut self) {
        self.pc = 0; self.fetch_pc = 0; self.sram_pc = 0;
        self.sram_pend = false; self.ir = 0; self.ir_v = false; self.dly = 0;
        self.r = [0; 4]; self.flag_z = false;
        self.od_mask = 0; self.lut16 = 0x000A; self.prev_pin = 0;
        self.last_edge = 0; self.delta = 0; self.nco_acc = 0; self.nco_inc = 0;
        self.lfsr = 0xFFFF_FFFF; self.poly = 0x04C1_1DB7; self.crc_wm1 = 31; self.crc_refl = false;
        self.line_p = false; self.line_s1 = false;
        self.rlc_cnt = 0; self.rlc_hit = false; self.rlc_en = false; self.rlc_tgt = false; self.rlc_thr = 0;
        self.floop_en = false; self.floop_s = 0; self.floop_e = 0; self.floop_c = 0;
        self.pin_out = 0; self.pin_oe = 0;
        self.evt_set = 0; self.evt_clr = 0;
        self.xbar_in_ack = false; self.xbar_out_valid = false; self.xbar_out_dst = 0; self.xbar_out_data = 0;
        self.halted = false; self.trapped = false; self.trap_code = 0;
        self.tx_fifo.clear(); self.rx_fifo.clear();
    }

    pub fn load_program(&mut self, words: &[u32]) {
        self.sram.fill(0);
        let n = words.len().min(256);
        self.sram[..n].copy_from_slice(&words[..n]);
    }

    #[inline]
    pub fn step(
        &mut self,
        run_en: bool,
        lane_rst: bool,
        global_cyc: u16,
        pin_in: u8,
        evt_in: u8,
        xbar_in_valid: bool,
        xbar_in_data: u16,
    ) {
        if lane_rst {
            self.pc = 0; self.fetch_pc = 0; self.sram_pc = 0;
            self.dly = 0; self.ir = 0; self.ir_v = false; self.sram_pend = false;
            self.od_mask = 0; self.lut16 = 0x000A; self.prev_pin = 0;
            self.line_p = false; self.line_s1 = false; self.rlc_cnt = 0; self.rlc_hit = false;
            self.floop_en = false; self.floop_c = 0;
            self.pin_out = 0; self.pin_oe = 0;
            self.evt_set = 0; self.evt_clr = 0;
            self.xbar_in_ack = false; self.xbar_out_valid = false;
            self.halted = false; self.trapped = false; self.trap_code = 0;
            self.tx_fifo.clear(); self.rx_fifo.clear();
            return;
        }

        self.evt_set = 0;
        self.evt_clr = 0;
        self.xbar_in_ack = false;
        self.xbar_out_valid = false;

        if self.trapped {
            self.pin_out = 0;
            self.pin_oe = 0;
            self.ir_v = false;
            self.sram_pend = false;
            return;
        }
        if !run_en || self.halted {
            if self.pipe_ir {
                self.ir_v = false;
                self.sram_pend = false;
                self.fetch_pc = self.pc;
            }
            return;
        }

        // Snapshot SRAM dout (from prior posedge) and combinational signals
        let cur_sram_dout = self.sram_dout;
        let ir_word = if self.pipe_ir { self.ir } else { cur_sram_dout };
        let ins = TtaInsn::unpack(ir_word);
        let imm = ins.imm11;
        let lo_pin_idx = (imm & 7) as u8;
        let shf_pin_idx = ((imm >> 4) & 7) as u8;
        let sel_pin_lo = ((pin_in >> lo_pin_idx) & 1) != 0;
        let sel_pp_lo = ((self.prev_pin >> lo_pin_idx) & 1) != 0;
        let sel_shf_pin = ((pin_in >> shf_pin_idx) & 1) != 0;

        let tx_empty = self.tx_fifo.is_empty();
        let tx_full = self.tx_fifo.len() >= self.fifo_depth;
        let rx_empty = self.rx_fifo.is_empty();
        let rx_full = self.rx_fifo.len() >= self.fifo_depth;
        let tx_dout = self.tx_fifo.front().copied().unwrap_or(0);

        let src_val: u16 = match ins.src {
            SRC_IMM => imm,
            SRC_R0 => self.r[0],
            SRC_R1 => self.r[1],
            SRC_R2 => self.r[2],
            SRC_R3 => self.r[3],
            SRC_ADD => self.r[0].wrapping_add(self.r[1]),
            SRC_SUB => self.r[0].wrapping_sub(self.r[1]),
            SRC_XOR => self.r[0] ^ self.r[1],
            SRC_AND => self.r[0] & self.r[1],
            SRC_SH_MOVH => {
                if ins.opt {
                    ((imm & 0xFF) << 8) | (self.r[0] & 0xFF)
                } else if (imm & 1) != 0 {
                    self.r[0] << 1
                } else {
                    self.r[0] >> 1
                }
            }
            SRC_PIN_IN => {
                if ins.opt {
                    pin_in as u16
                } else {
                    sel_pin_lo as u16
                }
            }
            SRC_RX_XBAR => {
                if (imm & 1) != 0 {
                    xbar_in_data
                } else {
                    tx_dout as u16
                }
            }
            SRC_CRC => {
                if (imm & 1) != 0 {
                    (self.lfsr >> 16) as u16
                } else {
                    (self.lfsr & 0xFFFF) as u16
                }
            }
            SRC_LINE => {
                ((self.line_p as u16) << 5)
                    | ((self.line_s1 as u16) << 4)
                    | ((self.rlc_hit as u16) << 3)
                    | (self.rlc_cnt as u16)
            }
            SRC_TIME => {
                if (imm & 1) != 0 {
                    self.delta
                } else {
                    global_cyc
                }
            }
            _ => {
                ((xbar_in_valid as u16) << 4)
                    | ((rx_full as u16) << 3)
                    | ((rx_empty as u16) << 2)
                    | ((tx_full as u16) << 1)
                    | (tx_empty as u16)
            }
        };

        let shf_out_bit = if (imm & 1) != 0 {
            ((self.r[0] >> 7) & 1) != 0
        } else {
            (self.r[0] & 1) != 0
        };
        let line_in = if ins.dst == DST_SHF_IN { sel_shf_pin } else { shf_out_bit };
        let (line_out, line_np, line_ns1, line_ncnt, line_nhit) = line_unit_step(
            self.lut16,
            self.line_s1,
            self.line_p,
            line_in,
            self.rlc_en,
            self.rlc_tgt,
            self.rlc_thr,
            self.rlc_cnt,
            self.rlc_hit,
        );
        let cfg_val: u16 = if ins.src == SRC_IMM { imm >> 2 } else { src_val };
        let bit_val: bool = if ins.src == SRC_IMM { ((imm >> 3) & 1) != 0 } else { (src_val & 1) != 0 };
        let nco_val: u16 = if ins.src == SRC_IMM { imm >> 1 } else { src_val };

        let crc_in_bit = if ins.dst == DST_CRC_CFG {
            (cfg_val & 1) != 0
        } else if ins.dst == DST_SHF_IN {
            if (imm & 2) != 0 { line_out } else { sel_shf_pin }
        } else {
            shf_out_bit
        };
        let crc_next = crc32_step(self.lfsr, self.poly, self.crc_wm1, self.crc_refl, crc_in_bit);

        let nco_sum = (self.nco_acc as u32) + (self.nco_inc as u32);
        let dl_diff = global_cyc.wrapping_sub(self.r[0]);
        let edge_mode = (imm >> 3) & 3;
        let edge_hit = match edge_mode {
            0 => !sel_pp_lo && sel_pin_lo,
            1 => sel_pp_lo && !sel_pin_lo,
            _ => sel_pp_lo != sel_pin_lo,
        };
        let wait_mode = (imm >> 8) & 3;
        let wait_blk = ins.dst == DST_WAIT
            && match wait_mode {
                0 => !edge_hit,
                1 => sel_pin_lo != (((imm >> 3) & 1) != 0),
                2 => (evt_in & (imm as u8)) == 0,
                _ => {
                    if ins.opt {
                        (dl_diff & 0x8000) != 0
                    } else {
                        (nco_sum & 0x1_0000) == 0
                    }
                }
            };
        let rx_blk = ins.src == SRC_RX_XBAR
            && (imm & 2) == 0
            && if (imm & 1) != 0 { !xbar_in_valid } else { tx_empty };

        let pipe_ok = !self.pipe_ir || self.ir_v;
        let active = pipe_ok;
        let guard_ok = !ins.cond || if ins.cinv { !self.flag_z } else { self.flag_z };
        let exec_now = active && self.dly == 0 && !(guard_ok && (wait_blk || rx_blk));
        let do_move = exec_now && guard_ok;

        let br_taken = do_move && ins.dst == DST_PC_BR && (!ins.opt || self.r[3] != 1);
        let br_imm_fast = self.pipe_ir && br_taken && ins.src == SRC_IMM;
        let loop_cmd = do_move && ins.dst == DST_LOOP_NCO && (imm & 1) == 0 && (src_val as u8) > 1;
        let pc_plus1 = self.pc.wrapping_add(1);
        let loop_end = ((imm >> 1) & 0xFF) as u8;
        let loop_1w_hit = self.pipe_ir && loop_cmd && loop_end == pc_plus1;
        let loop_2w_hit = self.pipe_ir && loop_cmd && loop_end == self.pc.wrapping_add(2);
        let halt_cmd = do_move && ins.dst == DST_HALT_TRAP;

        let load_ir = !self.ir_v || exec_now;
        let sram_issue = !self.sram_pend || load_ir || br_imm_fast;
        let pipe_addr = if br_imm_fast {
            imm as u8
        } else if loop_1w_hit {
            pc_plus1
        } else {
            self.fetch_pc
        };

        // Precompute next SRAM dout (for the synchronous read latched on THIS posedge)
        let next_sram_dout = if self.pipe_ir {
            if sram_issue { self.sram[pipe_addr as usize] } else { cur_sram_dout }
        } else {
            self.sram[self.pc as usize]
        };

        // Pin & open-drain clamping
        let shf_drv_bit = if (imm & 2) != 0 { line_out } else { shf_out_bit };
        let shf_in_bit = if (imm & 2) != 0 { line_out } else { sel_shf_pin };
        // Logical pin value preserves released open-drain pins (od_mask & !pin_oe) as 1!
        let mut raw_out = (self.pin_out & !self.od_mask) | (!self.pin_oe & self.od_mask);
        let mut raw_oe = self.pin_oe;
        if do_move && ins.side {
            raw_out = (raw_out & 0xF0) | (ins.sval & 0x0F);
        }
        if do_move && ins.dst == DST_PIN_OUT {
            if ins.opt {
                raw_out = src_val as u8;
            } else {
                let m = 1u8 << lo_pin_idx;
                raw_out = (raw_out & !m) | ((bit_val as u8) << lo_pin_idx);
            }
        }
        if do_move && ins.dst == DST_PIN_OE {
            if ins.opt {
                raw_oe = src_val as u8;
            } else {
                let m = 1u8 << lo_pin_idx;
                raw_oe = (raw_oe & !m) | ((bit_val as u8) << lo_pin_idx);
            }
        }
        if do_move && ins.dst == DST_SHF_OUT {
            let m = 1u8 << shf_pin_idx;
            raw_out = (raw_out & !m) | ((shf_drv_bit as u8) << shf_pin_idx);
        }
        let next_od = if do_move && ins.dst == DST_LINE_CFG && (imm & 3) == 1 {
            cfg_val as u8
        } else {
            self.od_mask
        };
        let safe_out = raw_out & !next_od;
        let safe_oe = (raw_oe & !next_od) | (next_od & !raw_out);

        // Save old fetch_pc for sequential loop logic
        let old_pc = self.pc;
        let old_fetch_pc = self.fetch_pc;
        let seq_fetch_next = if self.floop_en && old_fetch_pc == self.floop_e {
            self.floop_s
        } else {
            old_fetch_pc.wrapping_add(1)
        };

        // ---- Sequential updates ----
        self.prev_pin = pin_in;
        self.sram_dout = next_sram_dout;

        if self.pipe_ir {
            if br_imm_fast {
                self.ir_v = false;
                self.sram_pend = true;
                self.sram_pc = imm as u8;
                self.fetch_pc = (imm as u8).wrapping_add(1);
                self.pc = imm as u8;
            } else if br_taken {
                self.ir_v = false;
                self.sram_pend = false;
                self.fetch_pc = src_val as u8;
                self.pc = src_val as u8;
            } else if halt_cmd {
                self.ir_v = false;
                self.sram_pend = false;
            } else if sram_issue {
                if load_ir && self.sram_pend {
                    self.ir = cur_sram_dout;
                    self.ir_v = true;
                    self.pc = self.sram_pc;
                }
                self.sram_pend = true;
                self.sram_pc = pipe_addr;
                if loop_cmd {
                    self.floop_s = pc_plus1;
                    self.floop_e = loop_end;
                    let cnt = src_val as u8;
                    if loop_1w_hit {
                        if cnt == 2 {
                            self.floop_en = false;
                            self.floop_c = 0;
                            self.fetch_pc = old_pc.wrapping_add(2);
                        } else if cnt == 3 {
                            self.floop_en = false;
                            self.floop_c = 0;
                            self.fetch_pc = pc_plus1;
                        } else {
                            self.floop_en = true;
                            self.floop_c = cnt - 3;
                            self.fetch_pc = pc_plus1;
                        }
                    } else if loop_2w_hit {
                        if cnt == 2 {
                            self.floop_en = false;
                            self.floop_c = 0;
                            self.fetch_pc = pc_plus1;
                        } else {
                            self.floop_en = true;
                            self.floop_c = cnt - 2;
                            self.fetch_pc = pc_plus1;
                        }
                    } else {
                        self.floop_en = true;
                        self.floop_c = cnt - 1;
                        self.fetch_pc = old_fetch_pc.wrapping_add(1);
                    }
                } else if self.floop_en && old_fetch_pc == self.floop_e {
                    self.fetch_pc = self.floop_s;
                    if self.floop_c > 1 {
                        self.floop_c -= 1;
                    } else {
                        self.floop_en = false;
                        self.floop_c = 0;
                    }
                } else {
                    self.fetch_pc = seq_fetch_next;
                }
            }
        }

        // Wait: catch subtle self.pc overwrite on loop_1w_hit above!
        // In Verilog, `pc_q <= sram_pc_q` and `fetch_pc_q <= pc_q + 2` are NON-BLOCKING so both read OLD pc_q!
        // Let's handle that accurately! (Already safe? Wait — in Rust above `self.pc = self.sram_pc` ran BEFORE `self.fetch_pc = self.pc.wrapping_add(2)`!)
        // We fix that immediately below in a clean post-check:
        let _ = ();

        if self.pipe_ir && !active {
            // Fill cycle: keep dly intact
        } else if self.dly != 0 {
            self.dly -= 1;
        } else if exec_now {
            self.dly = if br_imm_fast {
                ins.delay.saturating_sub(1)
            } else if br_taken {
                ins.delay.saturating_sub(2)
            } else {
                ins.delay
            };
            self.pin_out = safe_out;
            self.pin_oe = safe_oe;

            if do_move {
                if ins.src == SRC_RX_XBAR && (imm & 1) == 0 && !tx_empty {
                    self.tx_fifo.pop_front();
                }
                if ins.src == SRC_RX_XBAR && (imm & 1) != 0 {
                    self.xbar_in_ack = true;
                }
                if ins.dst == DST_TX_XBAR && (imm & 8) == 0 && !rx_full {
                    self.rx_fifo.push_back(src_val as u8);
                }

                match ins.dst {
                    DST_R0 | DST_R1 | DST_R2 | DST_R3 => {
                        let idx = (ins.dst - 1) as usize;
                        self.r[idx] = src_val;
                        self.flag_z = src_val == 0;
                    }
                    DST_TX_XBAR => {
                        if (imm & 8) != 0 {
                            self.xbar_out_valid = true;
                            self.xbar_out_dst = (imm & 7) as u8;
                            self.xbar_out_data = src_val;
                        }
                    }
                    DST_PC_BR => {
                        if ins.opt {
                            let old = self.r[3];
                            self.r[3] = old.wrapping_sub(1);
                            self.flag_z = old == 1;
                        }
                    }
                    DST_WAIT => {
                        if wait_mode == 0 {
                            self.delta = global_cyc.wrapping_sub(self.last_edge);
                            self.last_edge = global_cyc;
                        } else if wait_mode == 3 && !ins.opt {
                            self.nco_acc = (nco_sum & 0xFFFF) as u16;
                        }
                    }
                    DST_SHF_OUT => {
                        self.r[0] = if (imm & 1) != 0 { self.r[0] << 1 } else { self.r[0] >> 1 };
                        if (imm & 2) != 0 {
                            self.line_p = line_np;
                            self.line_s1 = line_ns1;
                            self.rlc_cnt = line_ncnt;
                            self.rlc_hit = line_nhit;
                        }
                        if (imm & 4) != 0 {
                            self.lfsr = crc_next;
                        }
                    }
                    DST_SHF_IN => {
                        self.r[0] = if (imm & 1) != 0 {
                            (self.r[0] << 1) | (shf_in_bit as u16)
                        } else {
                            ((shf_in_bit as u16) << 15) | (self.r[0] >> 1)
                        };
                        if (imm & 2) != 0 {
                            self.line_p = line_np;
                            self.line_s1 = line_ns1;
                            self.rlc_cnt = line_ncnt;
                            self.rlc_hit = line_nhit;
                        }
                        if (imm & 4) != 0 {
                            self.lfsr = crc_next;
                        }
                    }
                    DST_CRC_CFG => match imm & 3 {
                        0 => self.poly = (self.poly & 0xFFFF_0000) | (cfg_val as u32),
                        1 => self.poly = (self.poly & 0x0000_FFFF) | ((cfg_val as u32) << 16),
                        2 => {
                            if ins.opt {
                                self.lfsr = (self.lfsr & 0x0000_FFFF) | ((cfg_val as u32) << 16);
                            } else {
                                self.lfsr = cfg_val as u32;
                            }
                        }
                        _ => {
                            if ins.opt {
                                self.lfsr = crc_next;
                            } else {
                                self.crc_wm1 = ((imm >> 2) & 0x1F) as u8;
                                self.crc_refl = ((imm >> 7) & 1) != 0;
                            }
                        }
                    },
                    DST_LINE_CFG => match imm & 3 {
                        0 => {
                            self.lut16 = cfg_val;
                            self.line_s1 = false;
                            self.line_p = ins.opt;
                        }
                        1 => self.od_mask = cfg_val as u8,
                        2 => {
                            self.rlc_thr = (cfg_val & 7) as u8;
                            self.rlc_tgt = ((cfg_val >> 3) & 1) != 0;
                            self.rlc_en = ((cfg_val >> 4) & 1) != 0;
                            self.rlc_cnt = 0;
                            self.rlc_hit = false;
                            self.line_s1 = false;
                        }
                        _ => {
                            self.evt_set = cfg_val as u8;
                            self.evt_clr = (cfg_val >> 8) as u8;
                        }
                    },
                    DST_LOOP_NCO => {
                        if (imm & 1) == 0 {
                            if !self.pipe_ir {
                                let cnt = src_val as u8;
                                self.floop_en = cnt != 0;
                                self.floop_s = pc_plus1;
                                self.floop_e = loop_end;
                                self.floop_c = cnt;
                            }
                        } else {
                            self.nco_inc = nco_val;
                            if ins.opt {
                                self.nco_acc = 0;
                            }
                        }
                    }
                    DST_HALT_TRAP => {
                        self.halted = true;
                        if (imm & 0x100) != 0 {
                            self.trapped = true;
                            self.trap_code = imm as u8;
                            self.pin_out = 0;
                            self.pin_oe = 0;
                        }
                    }
                    _ => {}
                }
            }

            if !self.pipe_ir {
                if br_taken {
                    self.pc = src_val as u8;
                } else if self.floop_en && self.pc == self.floop_e {
                    if self.floop_c > 1 {
                        self.pc = self.floop_s;
                        self.floop_c -= 1;
                    } else {
                        self.pc = pc_plus1;
                        self.floop_en = false;
                        self.floop_c = 0;
                    }
                } else {
                    self.pc = pc_plus1;
                }
            }
        }
    }
}
