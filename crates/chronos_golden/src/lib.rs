//! Cycle-accurate golden behavioral model of the Chronos-5 protocol emulator.
//!
//! Matches `src/chronos_lane.sv` bit-for-bit and cycle-for-cycle:
//! - Zero-Bubble Direct-SRAM execution:
//!   - On first cycle after `run_en` (when `!ir_ready`): fetches `sram[0]`, sets `ir_ready = true`.
//!   - While `delay_cnt > 0`: holds `pc`, `A_DOUT`, decrements `delay_cnt`.
//!   - While blocking wait/FIFO condition unmet: holds `pc`, `A_DOUT`.
//!   - Else: executes `sram[pc]`, updates state & `next_pc` (0-cycle taken branch, 0-cycle HW loop),
//!     arms `delay_cnt = ins.delay`, and fetches `sram[next_pc]` on the SAME clock edge!
//! - Hardware open-drain safety invariant checked EVERY cycle:
//!   `od_mask[b] == 1  ==>  !(pin_out[b] && pin_oe[b])`

use isa_spec::*;
use std::collections::VecDeque;

pub const SRAM_DEPTH: usize = 256;
pub const FIFO_DEPTH: usize = 16;

/// Bit-exact cycle observation struct for Verilator Rust-FFI lockstep comparison.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct LaneSnapshot {
    pub pc: u8,
    pub r: [u16; 4],
    pub osr: u32,
    pub isr: u32,
    pub lfsr: u32,
    pub rlc_cnt: u8,
    pub rlc_hit: bool,
    pub pin_out: u8,
    pub pin_oe: u8,
    pub halted: bool,
    pub trapped: bool,
}

#[derive(Clone, Debug)]
pub struct Lane {
    pub id: usize,
    pub sram: Vec<u32>,
    pub pc: usize,
    pub ir_ready: bool,
    pub running: bool,
    pub halted: bool,
    pub trapped: bool,
    pub trap_code: u8,

    // Pipeline & timing state
    pub delay_cnt: u8,

    // Register file & shifters
    pub r: [u16; 4],
    pub osr: u32,
    pub osr_cnt: u8,
    pub isr: u32,
    pub isr_cnt: u8,

    // FIFOs
    pub tx_fifo: VecDeque<u8>,
    pub rx_fifo: VecDeque<u8>,

    // Programmable 4-state Mealy Line-Code LUT16
    // Legacy 2-state when (lut16 & 0xFFF0) == 0; full 4-state when (lut16 & 0xFFF0) != 0
    pub lut16: u16,
    pub line_prev_state: u8,
    pub line_s1: u8,

    // Run-Length Counter (for USB/CAN/HDLC bit-stuffing; rlc_hit sticky until RLC_CLR / CFG_FLAGS / CFG_RLC)
    pub rlc_en: bool,
    pub rlc_target_bit: u8,
    pub rlc_thresh: u8,
    pub rlc_cnt: u8,
    pub rlc_hit: bool,

    // Universal GF(2) LFSR / CRC (1..32-bit programmable polynomial)
    pub lfsr: u32,
    pub crc_poly: u32,
    pub crc_width_m1: u8, // 0..31 -> width 1..32
    pub crc_reflect: bool,

    // Deadline / Edge / NCO
    pub deadline: u16,
    pub edge_delta: u16,
    pub prev_pin_in: u8,
    pub last_edge_cyc: u16,
    pub nco_acc: u16,
    pub nco_inc: u16,

    // Hardware loop & call stack
    pub loop_start: usize,
    pub loop_end: usize,
    pub loop_cnt: u16,
    pub loop_active: bool,
    pub ret_stack: [usize; 4],
    pub sp: u8,

    // Pins (8-bit local view)
    pub pin_out: u8,
    pub pin_oe: u8,
    pub od_mask: u8,
    pub pin_in: u8,

    // Flags
    pub flag_z: bool,
    pub flag_c: bool,
    pub flag_n: bool,
    pub flag_timeout: bool,
    pub flag_arb_loss: bool,
}

impl Lane {
    pub fn new(id: usize) -> Self {
        Self {
            id,
            sram: vec![Instruction::nop().encode(); SRAM_DEPTH],
            pc: 0,
            ir_ready: false,
            running: false,
            halted: false,
            trapped: false,
            trap_code: 0,
            delay_cnt: 0,
            r: [0; 4],
            osr: 0,
            osr_cnt: 0,
            isr: 0,
            isr_cnt: 0,
            tx_fifo: VecDeque::new(),
            rx_fifo: VecDeque::new(),
            lut16: 0x000A, // NRZ identity
            line_prev_state: 0,
            line_s1: 0,
            rlc_en: false,
            rlc_target_bit: 1,
            rlc_thresh: 6,
            rlc_cnt: 0,
            rlc_hit: false,
            lfsr: 0xFFFF_FFFF,
            crc_poly: 0x04C1_1DB7,
            crc_width_m1: 31,
            crc_reflect: false,
            deadline: 0,
            edge_delta: 0,
            prev_pin_in: 0,
            last_edge_cyc: 0,
            nco_acc: 0,
            nco_inc: 0,
            loop_start: 0,
            loop_end: 0,
            loop_cnt: 0,
            loop_active: false,
            ret_stack: [0; 4],
            sp: 0,
            pin_out: 0,
            pin_oe: 0,
            od_mask: 0,
            pin_in: 0,
            flag_z: false,
            flag_c: false,
            flag_n: false,
            flag_timeout: false,
            flag_arb_loss: false,
        }
    }

    pub fn snapshot(&self) -> LaneSnapshot {
        LaneSnapshot {
            pc: (self.pc & 0xFF) as u8,
            r: self.r,
            osr: self.osr,
            isr: self.isr,
            lfsr: self.lfsr,
            rlc_cnt: self.rlc_cnt,
            rlc_hit: self.rlc_hit,
            pin_out: self.pin_out,
            pin_oe: self.pin_oe,
            halted: self.halted,
            trapped: self.trapped,
        }
    }

    pub fn load_program(&mut self, words: &[u32]) {
        assert!(words.len() <= self.sram.len(), "program exceeds SRAM_DEPTH={}", self.sram.len());
        self.sram.fill(Instruction::nop().encode());
        self.sram[..words.len()].copy_from_slice(words);
        self.pc = 0;
        self.ir_ready = false;
        self.halted = false;
        self.trapped = false;
        self.running = true;
        self.delay_cnt = 0;
    }

    /// Hardware open-drain safety clamp: NEVER drive strong high on an od_mask bit.
    #[inline]
    pub fn apply_pin_out(&mut self, bit: u8, val: u8) {
        let b = bit & 7;
        let m = 1u8 << b;
        if (self.od_mask & m) != 0 {
            self.pin_out &= !m;
            if val != 0 {
                self.pin_oe &= !m;
            } else {
                self.pin_oe |= m;
            }
        } else {
            if val != 0 {
                self.pin_out |= m;
            } else {
                self.pin_out &= !m;
            }
            self.pin_oe |= m;
        }
    }

    #[inline]
    pub fn assert_open_drain_invariant(&self) {
        assert_eq!(
            self.od_mask & self.pin_out & self.pin_oe,
            0,
            "OPEN-DRAIN CONTENTION on lane {}: od=0x{:02x} out=0x{:02x} oe=0x{:02x}",
            self.id,
            self.od_mask,
            self.pin_out,
            self.pin_oe
        );
    }

    #[inline]
    pub fn crc_step_bit(&mut self, in_bit: u8) {
        let w = (self.crc_width_m1 & 31) as u32 + 1;
        let mask = if w == 32 { u32::MAX } else { (1u32 << w) - 1 };
        let poly_m = self.crc_poly & mask;
        if self.crc_reflect {
            let fb = ((self.lfsr & 1) as u8) ^ (in_bit & 1);
            let shifted = (self.lfsr & mask) >> 1;
            self.lfsr = if fb != 0 { shifted ^ poly_m } else { shifted };
        } else {
            let msb = ((self.lfsr >> (w - 1)) & 1) as u8;
            let fb = msb ^ (in_bit & 1);
            let shifted = (self.lfsr << 1) & mask;
            self.lfsr = if fb != 0 { shifted ^ poly_m } else { shifted };
        }
    }

    #[inline]
    pub fn lut_transform_and_rlc(&mut self, in_bit: u8) -> u8 {
        let b = in_bit & 1;
        let mealy4 = (self.lut16 & 0xFFF0) != 0;
        let idx = ((if mealy4 { self.line_s1 & 1 } else { 0 }) << 2)
            | ((self.line_prev_state & 1) << 1)
            | b;
        let out = ((self.lut16 >> idx) & 1) as u8;
        self.line_prev_state = out;
        self.line_s1 = if mealy4 { ((self.lut16 >> (8 + idx)) & 1) as u8 } else { 0 };
        if self.rlc_en {
            if b == (self.rlc_target_bit & 1) {
                let nc = self.rlc_cnt.saturating_add(1).min(7);
                self.rlc_cnt = nc;
                if nc >= self.rlc_thresh {
                    self.rlc_hit = true;
                }
            } else {
                self.rlc_cnt = 0;
            }
        }
        out
    }

    fn read_reg(&self, idx: u8) -> u16 {
        match idx & 7 {
            0..=3 => self.r[idx as usize],
            REG_OSR => (self.osr & 0xFFFF) as u16,
            REG_ISR => (self.isr & 0xFFFF) as u16,
            REG_EDGE_DELTA => self.edge_delta,
            _ => {
                (self.flag_z as u16)
                    | ((self.flag_c as u16) << 1)
                    | ((self.flag_n as u16) << 2)
                    | ((self.rlc_hit as u16) << 3)
                    | ((self.flag_timeout as u16) << 4)
                    | ((self.flag_arb_loss as u16) << 5)
            }
        }
    }

    fn write_reg(&mut self, idx: u8, val: u16) {
        match idx & 7 {
            0..=3 => self.r[idx as usize] = val,
            REG_OSR => {
                self.osr = val as u32;
                self.osr_cnt = 16;
            }
            REG_ISR => {
                self.isr = val as u32;
                self.isr_cnt = 16;
            }
            REG_DEADLINE => self.deadline = val,
            _ => {}
        }
    }

    #[inline]
    fn compute_seq_next_pc(&self) -> (usize, bool, u16) {
        if self.loop_active && self.pc == self.loop_end {
            if self.loop_cnt > 1 {
                return (self.loop_start, true, self.loop_cnt - 1);
            } else {
                return ((self.pc + 1) & (SRAM_DEPTH - 1), false, 0);
            }
        }
        ((self.pc + 1) & (SRAM_DEPTH - 1), self.loop_active, self.loop_cnt)
    }

    /// Execute one exact clock cycle for this lane (standalone or inside `Fabric`).
    /// Returns `(evt_set, evt_clr, xbar_send_opt, xbar_ack)`.
    pub fn step_cycle(
        &mut self,
        gcyc: u16,
        evt_in: u8,
        xbar_in_valid: bool,
        xbar_in_data: u16,
    ) -> (u8, u8, Option<(usize, u16)>, bool) {
        let mut evt_set = 0u8;
        let mut evt_clr = 0u8;
        let mut xbar_send = None;
        let mut xbar_ack = false;

        let prev_in = self.prev_pin_in;
        self.prev_pin_in = self.pin_in;

        // Enforce open-drain safety even when idle/stalled
        self.pin_out &= !self.od_mask;

        if !self.running || self.halted {
            self.assert_open_drain_invariant();
            return (0, 0, None, false);
        }

        // Cycle 0 boot fetch: matches SRAM synchronous read latency of word 0
        if !self.ir_ready {
            self.ir_ready = true;
            self.assert_open_drain_invariant();
            return (0, 0, None, false);
        }

        // Inline post-execution delay stall (SRAM A_MEN = 0, A_DOUT holds)
        if self.delay_cnt > 0 {
            self.delay_cnt -= 1;
            self.assert_open_drain_invariant();
            return (0, 0, None, false);
        }

        let word = self.sram[self.pc];
        let ins = Instruction::decode(word);

        // Check blocking stall conditions BEFORE side effects / PC advance
        let blocking_stall = match (ins.op, ins.sub) {
            (Opcode::NopWait, SUB_WAIT_AT) => gcyc != self.deadline,
            (Opcode::NopWait, SUB_WAIT_PIN) => {
                let pin = (ins.imm9 & 7) as u8;
                let lvl = ((ins.imm9 >> 3) & 1) as u8;
                ((self.pin_in >> pin) & 1) != lvl
            }
            (Opcode::NopWait, SUB_WAIT_EDGE) => {
                let pin = (ins.imm9 & 7) as u8;
                let mode = ((ins.imm9 >> 3) & 3) as u8; // 0=rise, 1=fall, 2=any
                let p_old = (prev_in >> pin) & 1;
                let p_new = (self.pin_in >> pin) & 1;
                let hit = match mode {
                    0 => p_old == 0 && p_new == 1,
                    1 => p_old == 1 && p_new == 0,
                    _ => p_old != p_new,
                };
                if hit {
                    self.edge_delta = gcyc.wrapping_sub(self.last_edge_cyc);
                    self.last_edge_cyc = gcyc;
                }
                !hit
            }
            (Opcode::NopWait, SUB_WAIT_EVT) => (evt_in & (ins.imm9 as u8)) == 0,
            (Opcode::NopWait, SUB_WAIT_NCO) => {
                let (res, c) = self.nco_acc.overflowing_add(self.nco_inc);
                self.nco_acc = res;
                self.flag_c = c;
                !c
            }
            (Opcode::FifoOp, SUB_FIFO_PULL) => (ins.imm9 & 1) == 0 && self.tx_fifo.is_empty(),
            (Opcode::FifoOp, SUB_FIFO_PUSH) => (ins.imm9 & 1) == 0 && self.rx_fifo.len() >= FIFO_DEPTH,
            (Opcode::FifoOp, SUB_XBAR_RECV) => (ins.imm9 & 1) == 0 && !xbar_in_valid,
            (Opcode::EvtOp, SUB_EVT_WAIT_MASK) => (evt_in & (self.read_reg(ins.rs) as u8)) == 0,
            _ => false,
        };

        if blocking_stall {
            self.assert_open_drain_invariant();
            return (0, 0, None, false);
        }

        // Disjoint side-set drives pins [4:1] (never clobbers shift_out pin 0!)
        if ins.side_en {
            for b in 0..4u8 {
                self.apply_pin_out(b + 1, (ins.side_val >> b) & 1);
            }
        }

        let (seq_pc, seq_lact, seq_lcnt) = self.compute_seq_next_pc();
        let mut next_pc = seq_pc;
        let mut next_lact = seq_lact;
        let mut next_lcnt = seq_lcnt;
        let mut next_delay = ins.delay;

        match ins.op {
            Opcode::NopWait => match ins.sub {
                SUB_WAIT_DELTA => {
                    let d = self.read_reg(ins.rs).min(31) as u8;
                    next_delay = d;
                }
                _ => {}
            },

            Opcode::PinOp => match ins.sub {
                SUB_PIN_SET => {
                    let v = if (ins.imm9 & 0x100) != 0 {
                        self.read_reg(ins.rs) as u8
                    } else {
                        (ins.imm9 & 0xF) as u8
                    };
                    for b in 0..4u8 {
                        self.apply_pin_out(b, (v >> b) & 1);
                    }
                }
                SUB_PIN_OE => {
                    let v = if (ins.imm9 & 0x100) != 0 {
                        self.read_reg(ins.rs) as u8
                    } else {
                        (ins.imm9 & 0xF) as u8
                    };
                    self.pin_oe = (self.pin_oe & 0xF0) | (v & 0x0F);
                    self.pin_out &= !self.od_mask;
                }
                SUB_PIN_GET => {
                    let bit = if (ins.imm9 & 0x100) != 0 {
                        self.pin_in as u16
                    } else {
                        ((self.pin_in >> (ins.imm9 & 7)) & 1) as u16
                    };
                    self.write_reg(ins.rd, bit);
                }
                SUB_PIN_SET_BIT => {
                    self.apply_pin_out((ins.imm9 & 7) as u8, ((ins.imm9 >> 3) & 1) as u8);
                }
                SUB_PIN_OE_BIT => {
                    let m = 1u8 << (ins.imm9 & 7);
                    if ((ins.imm9 >> 3) & 1) != 0 {
                        self.pin_oe |= m;
                    } else {
                        self.pin_oe &= !m;
                    }
                    self.pin_out &= !self.od_mask;
                }
                SUB_ARB_CHECK => {
                    let pin = (ins.imm9 & 7) as u8;
                    if ((self.pin_oe >> pin) & 1) == 0 && ((self.pin_in >> pin) & 1) == 0 {
                        self.flag_arb_loss = true;
                    }
                }
                SUB_PIN_TOGGLE => {
                    self.pin_out ^= ((ins.imm9 & 0xF) as u8) & !self.od_mask;
                }
                _ => {
                    // SUB_PIN_XFORM
                    let pin = (ins.imm9 & 7) as u8;
                    let xb = self.lut_transform_and_rlc((self.read_reg(ins.rs) & 1) as u8);
                    self.apply_pin_out(pin, xb);
                }
            },

            Opcode::ShiftOut => match ins.sub {
                SUB_SHF_RAW | SUB_SHF_RAW_AUTO => {
                    let w = 1u8 << (ins.imm9 & 3);
                    let msb = ((ins.imm9 >> 3) & 1) != 0;
                    for b in 0..w {
                        let bit = if msb { ((self.osr >> 7) & 1) as u8 } else { (self.osr & 1) as u8 };
                        self.osr = if msb { self.osr << 1 } else { self.osr >> 1 };
                        self.apply_pin_out(b & 7, bit);
                        if self.osr_cnt > 0 {
                            self.osr_cnt -= 1;
                        }
                    }
                    if ins.sub == SUB_SHF_RAW_AUTO && self.osr_cnt == 0 {
                        if let Some(byte) = self.tx_fifo.pop_front() {
                            self.osr = byte as u32;
                            self.osr_cnt = 8;
                        }
                    }
                }
                SUB_SHF_LUT | SUB_SHF_LUT_CRC | SUB_SHF_LUT_STUFF => {
                    let msb = ((ins.imm9 >> 3) & 1) != 0;
                    let pin = ((ins.imm9 >> 4) & 7) as u8;
                    let bit = if msb { ((self.osr >> 7) & 1) as u8 } else { (self.osr & 1) as u8 };
                    self.osr = if msb { self.osr << 1 } else { self.osr >> 1 };
                    if self.osr_cnt > 0 {
                        self.osr_cnt -= 1;
                    }
                    let xb = self.lut_transform_and_rlc(bit);
                    self.apply_pin_out(pin, xb);
                    if ins.sub == SUB_SHF_LUT_CRC {
                        self.crc_step_bit(bit);
                    }
                }
                SUB_SHF_RAW_CRC => {
                    let msb = ((ins.imm9 >> 3) & 1) != 0;
                    let bit = if msb { ((self.osr >> 7) & 1) as u8 } else { (self.osr & 1) as u8 };
                    self.osr = if msb { self.osr << 1 } else { self.osr >> 1 };
                    if self.osr_cnt > 0 {
                        self.osr_cnt -= 1;
                    }
                    self.apply_pin_out(0, bit);
                    self.crc_step_bit(bit);
                }
                SUB_SHF_PEEK => {
                    let msb = ((ins.imm9 >> 3) & 1) != 0;
                    let bit = if msb { ((self.osr >> 7) & 1) as u16 } else { (self.osr & 1) as u16 };
                    self.write_reg(ins.rd, bit);
                }
                SUB_SHF_OSR_IMM => {
                    self.osr = (ins.imm9 & 0xFF) as u32;
                    self.osr_cnt = 8;
                }
                _ => {}
            },

            Opcode::ShiftIn => match ins.sub {
                SUB_SHF_RAW | SUB_SHF_RAW_AUTO | SUB_SHF_RAW_CRC | SUB_SHF_LUT | SUB_SHF_LUT_CRC => {
                    let w = if ins.sub == SUB_SHF_RAW || ins.sub == SUB_SHF_RAW_AUTO {
                        1u8 << (ins.imm9 & 3)
                    } else {
                        1u8
                    };
                    let msb = ((ins.imm9 >> 3) & 1) != 0;
                    let pin = ((ins.imm9 >> 4) & 7) as u8;
                    for b in 0..w {
                        let sbit = (self.pin_in >> ((pin + b) & 7)) & 1;
                        let ibit = if ins.sub == SUB_SHF_LUT || ins.sub == SUB_SHF_LUT_CRC {
                            self.lut_transform_and_rlc(sbit)
                        } else {
                            sbit
                        };
                        self.isr = if msb {
                            (self.isr << 1) | (ibit as u32)
                        } else {
                            (self.isr >> 1) | ((ibit as u32) << 7)
                        };
                        self.isr_cnt = self.isr_cnt.saturating_add(1).min(32);
                        if ins.sub == SUB_SHF_RAW_CRC || ins.sub == SUB_SHF_LUT_CRC {
                            self.crc_step_bit(ibit);
                        }
                    }
                    if ins.sub == SUB_SHF_RAW_AUTO && self.isr_cnt >= 8 && self.rx_fifo.len() < FIFO_DEPTH {
                        self.rx_fifo.push_back((self.isr & 0xFF) as u8);
                        self.isr_cnt = 0;
                    }
                }
                SUB_SHF_CLR_ISR => {
                    self.isr = 0;
                    self.isr_cnt = 0;
                }
                SUB_SHF_GET_CNT => {
                    self.write_reg(ins.rd, self.isr_cnt as u16);
                }
                SUB_SHF_RLC_CLR => {
                    self.rlc_cnt = 0;
                    self.rlc_hit = false;
                    self.line_s1 = 0;
                }
                _ => {}
            },

            Opcode::FifoOp => match ins.sub {
                SUB_FIFO_PULL => {
                    if let Some(b) = self.tx_fifo.pop_front() {
                        self.osr = b as u32;
                        self.osr_cnt = 8;
                    }
                }
                SUB_FIFO_PUSH => {
                    if self.rx_fifo.len() < FIFO_DEPTH {
                        self.rx_fifo.push_back((self.isr & 0xFF) as u8);
                    }
                }
                SUB_FIFO_PULL_RD => {
                    if let Some(b) = self.tx_fifo.pop_front() {
                        self.write_reg(ins.rd, b as u16);
                        self.flag_z = false;
                    } else {
                        self.flag_z = true;
                    }
                }
                SUB_FIFO_PUSH_RS => {
                    if self.rx_fifo.len() < FIFO_DEPTH {
                        self.rx_fifo.push_back((self.read_reg(ins.rs) & 0xFF) as u8);
                    }
                }
                SUB_XBAR_SEND => {
                    xbar_send = Some(((ins.imm9 & 7) as usize, self.read_reg(ins.rs)));
                }
                SUB_XBAR_RECV => {
                    if xbar_in_valid {
                        self.write_reg(ins.rd, xbar_in_data);
                        xbar_ack = true;
                        self.flag_z = false;
                    } else {
                        self.flag_z = true;
                    }
                }
                SUB_FIFO_STAT => {
                    let st = (self.tx_fifo.is_empty() as u16)
                        | (((self.tx_fifo.len() == FIFO_DEPTH) as u16) << 1)
                        | ((self.rx_fifo.is_empty() as u16) << 2)
                        | (((self.rx_fifo.len() == FIFO_DEPTH) as u16) << 3)
                        | ((xbar_in_valid as u16) << 4);
                    self.write_reg(ins.rd, st);
                }
                SUB_FIFO_CLR => {
                    self.tx_fifo.clear();
                    self.rx_fifo.clear();
                }
                _ => {}
            },

            Opcode::AluR => {
                let a = self.read_reg(ins.rd);
                let b = self.read_reg(ins.rs);
                let (res, carry, wb) = match ins.sub {
                    SUB_ALU_ADD => { let (r, c) = a.overflowing_add(b); (r, c, true) }
                    SUB_ALU_SUB => { let (r, c) = a.overflowing_sub(b); (r, c, true) }
                    SUB_ALU_AND => (a & b, false, true),
                    SUB_ALU_OR  => (a | b, false, true),
                    SUB_ALU_XOR => (a ^ b, false, true),
                    SUB_ALU_SHL => (a << (b & 15), false, true),
                    SUB_ALU_SHR => (a >> (b & 15), false, true),
                    _           => { let (r, c) = a.overflowing_sub(b); (r, c, false) }
                };
                self.flag_z = res == 0;
                self.flag_c = carry;
                self.flag_n = (res & 0x8000) != 0;
                if wb {
                    self.write_reg(ins.rd, res);
                }
            }

            Opcode::AluI => {
                let imm = (ins.imm9 & 0xFF) as u16;
                let a = self.read_reg(ins.rd);
                let (res, carry, wb) = match ins.sub {
                    SUB_ALUI_MOVL => (imm, false, true),
                    SUB_ALUI_MOVH => ((a & 0x00FF) | (imm << 8), false, true),
                    SUB_ALUI_ADDI => { let (r, c) = a.overflowing_add(imm); (r, c, true) }
                    SUB_ALUI_SUBI => { let (r, c) = a.overflowing_sub(imm); (r, c, true) }
                    SUB_ALUI_ANDI => (a & imm, false, true),
                    SUB_ALUI_ORI  => (a | imm, false, true),
                    SUB_ALUI_XORI => (a ^ imm, false, true),
                    _             => { let (r, c) = a.overflowing_sub(imm); (r, c, false) }
                };
                self.flag_z = res == 0;
                self.flag_c = carry;
                self.flag_n = (res & 0x8000) != 0;
                if wb {
                    self.write_reg(ins.rd, res);
                }
            }

            Opcode::Mov => match ins.sub {
                SUB_MOV_COPY => { let v = self.read_reg(ins.rs); self.write_reg(ins.rd, v); }
                SUB_MOV_BSWAP => { let v = self.read_reg(ins.rs).swap_bytes(); self.write_reg(ins.rd, v); }
                SUB_MOV_BREV8 => { let v = (self.read_reg(ins.rs) as u8).reverse_bits() as u16; self.write_reg(ins.rd, v); }
                SUB_MOV_BREV16 => { let v = self.read_reg(ins.rs).reverse_bits(); self.write_reg(ins.rd, v); }
                SUB_MOV_LD_CYC => self.write_reg(ins.rd, gcyc),
                SUB_MOV_LD_NCO => self.write_reg(ins.rd, self.nco_acc),
                SUB_MOV_LD_RLC => {
                    let v = (self.rlc_cnt as u16)
                        | ((self.rlc_hit as u16) << 3)
                        | (((self.line_s1 & 1) as u16) << 4);
                    self.write_reg(ins.rd, v);
                }
                _ => self.write_reg(ins.rd, self.deadline),
            },

            Opcode::CrcOp => match ins.sub {
                SUB_CRC_POLY_LO => self.crc_poly = (self.crc_poly & 0xFFFF_0000) | (self.read_reg(ins.rs) as u32),
                SUB_CRC_POLY_HI => self.crc_poly = (self.crc_poly & 0x0000_FFFF) | ((self.read_reg(ins.rs) as u32) << 16),
                SUB_CRC_SEED_LO => self.lfsr = (self.lfsr & 0xFFFF_0000) | (self.read_reg(ins.rs) as u32),
                SUB_CRC_SEED_HI => self.lfsr = (self.lfsr & 0x0000_FFFF) | ((self.read_reg(ins.rs) as u32) << 16),
                SUB_CRC_STEP => {
                    let b = if (ins.imm9 & 0x100) != 0 { (ins.imm9 & 1) as u8 } else { (self.read_reg(ins.rs) & 1) as u8 };
                    self.crc_step_bit(b);
                }
                SUB_CRC_RD_LO => self.write_reg(ins.rd, (self.lfsr & 0xFFFF) as u16),
                SUB_CRC_RD_HI => self.write_reg(ins.rd, ((self.lfsr >> 16) & 0xFFFF) as u16),
                _ => {
                    self.crc_width_m1 = (ins.imm9 & 0x1F) as u8;
                    self.crc_reflect = ((ins.imm9 >> 5) & 1) != 0;
                }
            },

            Opcode::CfgLane => match ins.sub {
                SUB_CFG_LUT => {
                    self.lut16 = if (ins.imm9 & 0x100) != 0 { self.read_reg(ins.rs) } else { ins.imm9 };
                    self.line_s1 = 0;
                }
                SUB_CFG_RLC => {
                    self.rlc_thresh = (ins.imm9 & 7) as u8;
                    self.rlc_target_bit = ((ins.imm9 >> 3) & 1) as u8;
                    self.rlc_en = ((ins.imm9 >> 4) & 1) != 0;
                    self.rlc_cnt = 0;
                    self.rlc_hit = false;
                }
                SUB_CFG_OD => {
                    self.od_mask = (ins.imm9 & 0xFF) as u8;
                    self.pin_out &= !self.od_mask;
                }
                SUB_CFG_NCO => self.nco_inc = self.read_reg(ins.rs),
                SUB_CFG_FLAGS => {
                    self.flag_timeout = false;
                    self.flag_arb_loss = false;
                    self.rlc_hit = false;
                }
                _ => {}
            },

            Opcode::LoopSet => match ins.sub {
                SUB_LOOP_SET_IMM => {
                    let cnt = self.read_reg(ins.rd);
                    self.loop_start = (self.pc + 1) & (SRAM_DEPTH - 1);
                    self.loop_end = (ins.imm9 as usize) & (SRAM_DEPTH - 1);
                    next_lcnt = cnt;
                    next_lact = cnt > 0;
                    next_pc = (self.pc + 1) & (SRAM_DEPTH - 1);
                }
                SUB_LOOP_SET_CONST => {
                    let cnt = (ins.imm9 & 0xFF) as u16;
                    self.loop_start = (self.pc + 1) & (SRAM_DEPTH - 1);
                    self.loop_end = (self.pc + 1 + (ins.rd as usize)) & (SRAM_DEPTH - 1);
                    next_lcnt = cnt;
                    next_lact = cnt > 0;
                    next_pc = (self.pc + 1) & (SRAM_DEPTH - 1);
                }
                SUB_LOOP_CANCEL => {
                    next_lact = false;
                    next_lcnt = 0;
                }
                SUB_LOOP_RD => self.write_reg(ins.rd, self.loop_cnt),
                _ => {}
            },

            Opcode::Jmp => match ins.sub {
                SUB_JMP_ABS => next_pc = (ins.imm9 as usize) & (SRAM_DEPTH - 1),
                SUB_JMP_CALL => {
                    self.ret_stack[(self.sp & 3) as usize] = (self.pc + 1) & (SRAM_DEPTH - 1);
                    self.sp = self.sp.wrapping_add(1) & 3;
                    next_pc = (ins.imm9 as usize) & (SRAM_DEPTH - 1);
                }
                SUB_JMP_RET => {
                    let nsp = self.sp.wrapping_sub(1) & 3;
                    self.sp = nsp;
                    next_pc = self.ret_stack[nsp as usize];
                }
                _ => next_pc = (self.read_reg(ins.rs) as usize) & (SRAM_DEPTH - 1),
            },

            Opcode::BrCond => {
                let take = match ins.sub {
                    SUB_BR_BZ => self.flag_z,
                    SUB_BR_BNZ => !self.flag_z,
                    SUB_BR_BC => self.flag_c,
                    SUB_BR_BRLC => self.rlc_hit,
                    SUB_BR_BPIN_HI => ((self.pin_in >> (ins.rd & 7)) & 1) != 0,
                    SUB_BR_BPIN_LO => ((self.pin_in >> (ins.rd & 7)) & 1) == 0,
                    SUB_BR_BFIFO => match ins.rd & 3 {
                        0 => !self.tx_fifo.is_empty(),
                        1 => self.rx_fifo.len() < FIFO_DEPTH,
                        2 => xbar_in_valid,
                        _ => self.flag_arb_loss,
                    },
                    _ => {
                        let v = self.read_reg(ins.rd).wrapping_sub(1);
                        self.write_reg(ins.rd, v);
                        v != 0
                    }
                };
                if take {
                    next_pc = (ins.imm9 as usize) & (SRAM_DEPTH - 1);
                }
            }

            Opcode::EvtOp => match ins.sub {
                SUB_EVT_TRIG => evt_set = (ins.imm9 & 0xFF) as u8,
                SUB_EVT_CLR => evt_clr = (ins.imm9 & 0xFF) as u8,
                SUB_EVT_SYNC_DL => self.deadline = gcyc.wrapping_add(ins.imm9),
                SUB_EVT_ADD_DL => self.deadline = self.deadline.wrapping_add(ins.imm9),
                SUB_EVT_ADD_DL_R => self.deadline = self.deadline.wrapping_add(self.read_reg(ins.rs)),
                SUB_EVT_RD => self.write_reg(ins.rd, evt_in as u16),
                SUB_EVT_DL_CHK => {
                    if gcyc >= self.deadline {
                        self.flag_timeout = true;
                    }
                }
                _ => {}
            },

            Opcode::NcoOp => match ins.sub {
                SUB_NCO_RESET => self.nco_acc = 0,
                SUB_NCO_TICK => {
                    let (res, c) = self.nco_acc.overflowing_add(self.nco_inc);
                    self.nco_acc = res;
                    self.flag_c = c;
                }
                SUB_NCO_SET_INC => self.nco_inc = self.read_reg(ins.rs),
                SUB_NCO_ADD_PHASE => self.nco_acc = self.nco_acc.wrapping_add(self.read_reg(ins.rs)),
                _ => {}
            },

            Opcode::HaltTrap => match ins.sub {
                SUB_HALT => {
                    self.halted = true;
                    self.running = false;
                }
                SUB_TRAP => {
                    self.trapped = true;
                    self.trap_code = (ins.imm9 & 0xFF) as u8;
                    self.halted = true;
                    self.running = false;
                    // Fail-safe hardware trap disengage: release all pins to hi-Z!
                    self.pin_out = 0;
                    self.pin_oe = 0;
                }
                _ => {}
            },
        }

        if !self.halted {
            self.pc = next_pc;
            self.loop_active = next_lact;
            self.loop_cnt = next_lcnt;
            self.delay_cnt = next_delay;
        }
        // Phase 4: OSR/ISR are architecturally 16-bit registers
        self.osr &= 0xFFFF;
        self.isr &= 0xFFFF;
        if self.trapped {
            self.pin_out = 0;
            self.pin_oe = 0;
        }
        self.pin_out &= !self.od_mask;
        self.assert_open_drain_invariant();
        (evt_set, evt_clr, xbar_send, xbar_ack)
    }
}

/// Multi-lane Chronos-5 fabric with shared global cycle counter, event bus, and crossbar mailbox.
pub struct Fabric {
    pub lanes: Vec<Lane>,
    pub global_cycle: u64,
    pub evt_latched: u8,
    pub xbar_valid: Vec<bool>,
    pub xbar_data: Vec<u16>,
}

impl Fabric {
    pub fn new(num_lanes: usize) -> Self {
        Self {
            lanes: (0..num_lanes).map(Lane::new).collect(),
            global_cycle: 0,
            evt_latched: 0,
            xbar_valid: vec![false; num_lanes],
            xbar_data: vec![0; num_lanes],
        }
    }

    pub fn tick(&mut self) {
        let n = self.lanes.len();
        let gcyc = self.global_cycle as u16;
        let evt = self.evt_latched;
        let mut evt_set_all = 0u8;
        let mut evt_clr_all = 0u8;
        let mut xbar_writes: Vec<(usize, u16)> = Vec::new();
        let mut xbar_acks = vec![false; n];

        for i in 0..n {
            let (es, ec, xs, ack) =
                self.lanes[i].step_cycle(gcyc, evt, self.xbar_valid[i], self.xbar_data[i]);
            evt_set_all |= es;
            evt_clr_all |= ec;
            if let Some((dst, val)) = xs {
                if dst < n {
                    xbar_writes.push((dst, val));
                }
            }
            xbar_acks[i] = ack;
        }

        self.evt_latched = (self.evt_latched & !evt_clr_all) | evt_set_all;
        for i in 0..n {
            if xbar_acks[i] {
                self.xbar_valid[i] = false;
            }
        }
        for (dst, val) in xbar_writes {
            self.xbar_data[dst] = val;
            self.xbar_valid[dst] = true;
        }
        self.global_cycle += 1;
    }
}
