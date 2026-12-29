//! Single Source of Truth (SSOT) for the Chronos Protocol Emulator ISA v1.0.
//!
//! All 32-bit instructions share one orthogonal layout:
//! ```text
//! [31:28] op       (4b) Major opcode (0x0..0xF)
//! [27:25] sub      (3b) Sub-opcode (0..7)
//! [24:22] rd       (3b) Destination register index (0..7)
//! [21:19] rs       (3b) Source register index (0..7)
//! [18]    side_en  (1b) Apply side-set pin update this cycle
//! [17:14] side_val (4b) Side-set output value
//! [13:9]  delay    (5b) Exact post-execution stall cycles (0..31)
//! [8:0]   imm9     (9b) Immediate / branch target (0..511) / options
//! ```

pub const ISA_WIDTH: usize = 32;
pub const MAX_SRAM_DEPTH: usize = 512;
pub const IMM9_MASK: u32 = 0x1FF;
pub const DELAY_MASK: u32 = 0x1F;
pub const SIDE_VAL_MASK: u32 = 0x0F;
pub const REG_MASK: u32 = 0x07;
pub const SUB_MASK: u32 = 0x07;
pub const OP_MASK: u32 = 0x0F;

pub const SHIFT_OP: u32 = 28;
pub const SHIFT_SUB: u32 = 25;
pub const SHIFT_RD: u32 = 22;
pub const SHIFT_RS: u32 = 19;
pub const SHIFT_SIDE_EN: u32 = 18;
pub const SHIFT_SIDE_VAL: u32 = 14;
pub const SHIFT_DELAY: u32 = 9;
pub const SHIFT_IMM9: u32 = 0;

/// Major 4-bit opcode (`[31:28]`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
#[repr(u8)]
pub enum Opcode {
    NopWait = 0x0,
    PinOp = 0x1,
    ShiftOut = 0x2,
    ShiftIn = 0x3,
    FifoOp = 0x4,
    AluR = 0x5,
    AluI = 0x6,
    Mov = 0x7,
    CrcOp = 0x8,
    CfgLane = 0x9,
    LoopSet = 0xA,
    Jmp = 0xB,
    BrCond = 0xC,
    EvtOp = 0xD,
    NcoOp = 0xE,
    HaltTrap = 0xF,
}

impl Opcode {
    pub const ALL: [Opcode; 16] = [
        Opcode::NopWait,
        Opcode::PinOp,
        Opcode::ShiftOut,
        Opcode::ShiftIn,
        Opcode::FifoOp,
        Opcode::AluR,
        Opcode::AluI,
        Opcode::Mov,
        Opcode::CrcOp,
        Opcode::CfgLane,
        Opcode::LoopSet,
        Opcode::Jmp,
        Opcode::BrCond,
        Opcode::EvtOp,
        Opcode::NcoOp,
        Opcode::HaltTrap,
    ];

    pub const fn from_u8(v: u8) -> Self {
        match v & 0xF {
            0x0 => Opcode::NopWait,
            0x1 => Opcode::PinOp,
            0x2 => Opcode::ShiftOut,
            0x3 => Opcode::ShiftIn,
            0x4 => Opcode::FifoOp,
            0x5 => Opcode::AluR,
            0x6 => Opcode::AluI,
            0x7 => Opcode::Mov,
            0x8 => Opcode::CrcOp,
            0x9 => Opcode::CfgLane,
            0xA => Opcode::LoopSet,
            0xB => Opcode::Jmp,
            0xC => Opcode::BrCond,
            0xD => Opcode::EvtOp,
            0xE => Opcode::NcoOp,
            _ => Opcode::HaltTrap,
        }
    }

    pub const fn sv_name(self) -> &'static str {
        match self {
            Opcode::NopWait => "OP_NOP_WAIT",
            Opcode::PinOp => "OP_PIN_OP",
            Opcode::ShiftOut => "OP_SHIFT_OUT",
            Opcode::ShiftIn => "OP_SHIFT_IN",
            Opcode::FifoOp => "OP_FIFO_OP",
            Opcode::AluR => "OP_ALU_R",
            Opcode::AluI => "OP_ALU_I",
            Opcode::Mov => "OP_MOV",
            Opcode::CrcOp => "OP_CRC_OP",
            Opcode::CfgLane => "OP_CFG_LANE",
            Opcode::LoopSet => "OP_LOOP_SET",
            Opcode::Jmp => "OP_JMP",
            Opcode::BrCond => "OP_BR_COND",
            Opcode::EvtOp => "OP_EVT_OP",
            Opcode::NcoOp => "OP_NCO_OP",
            Opcode::HaltTrap => "OP_HALT_TRAP",
        }
    }

    pub const fn lean_name(self) -> &'static str {
        match self {
            Opcode::NopWait => "opNopWait",
            Opcode::PinOp => "opPinOp",
            Opcode::ShiftOut => "opShiftOut",
            Opcode::ShiftIn => "opShiftIn",
            Opcode::FifoOp => "opFifoOp",
            Opcode::AluR => "opAluR",
            Opcode::AluI => "opAluI",
            Opcode::Mov => "opMov",
            Opcode::CrcOp => "opCrcOp",
            Opcode::CfgLane => "opCfgLane",
            Opcode::LoopSet => "opLoopSet",
            Opcode::Jmp => "opJmp",
            Opcode::BrCond => "opBrCond",
            Opcode::EvtOp => "opEvtOp",
            Opcode::NcoOp => "opNcoOp",
            Opcode::HaltTrap => "opHaltTrap",
        }
    }

    pub const fn doc(self) -> &'static str {
        match self {
            Opcode::NopWait => "NOP and exact deadline / pin / edge / event / NCO waits",
            Opcode::PinOp => "Pin set/OE/get/toggle, open-drain arb check, LUT-driven pin write",
            Opcode::ShiftOut => "Shift OSR out (1/2/4/8b) with optional Line-Code LUT, RLC, inline CRC",
            Opcode::ShiftIn => "Shift pins into ISR with optional inverse LUT, RLC, inline CRC",
            Opcode::FifoOp => "TX/RX FIFO pull/push and zero-latency inter-lane crossbar send/recv",
            Opcode::AluR => "16-bit register-register ALU (ADD/SUB/AND/OR/XOR/SHL/SHR/CMP)",
            Opcode::AluI => "16-bit register-immediate ALU (MOVL/MOVH/ADDI/SUBI/ANDI/ORI/XORI/CMPI)",
            Opcode::Mov => "Register copy, byte-swap, bit-reverse, read cycle/NCO/RLC/deadline",
            Opcode::CrcOp => "Programmable 1..32-bit universal GF(2) LFSR/CRC setup, step, read",
            Opcode::CfgLane => "Configure Line-Code LUT16, RLC, open-drain mask, pins, NCO, sync",
            Opcode::LoopSet => "Zero-bubble hardware loop setup/cancel/read",
            Opcode::Jmp => "Unconditional jump, 4-deep call, return, indirect jump",
            Opcode::BrCond => "Conditional branches (Z/NZ/C/RLC/PIN/FIFO/DJNZ)",
            Opcode::EvtOp => "Inter-lane event trigger/clear/wait and absolute deadline math",
            Opcode::NcoOp => "16-bit fractional NCO reset/tick/inc/phase",
            Opcode::HaltTrap => "Lane halt, host IRQ trap, trace marker/enable",
        }
    }
}

/// Register index encoding (`rd` / `rs`, 3 bits).
pub const REG_R0: u8 = 0;
pub const REG_R1: u8 = 1;
pub const REG_R2: u8 = 2;
pub const REG_R3: u8 = 3;
pub const REG_OSR: u8 = 4;
pub const REG_ISR: u8 = 5;
pub const REG_DEADLINE: u8 = 6; // rd target; rs reads EDGE_DELTA
pub const REG_EDGE_DELTA: u8 = 6;
pub const REG_AUX: u8 = 7; // rd target; rs reads STATUS
pub const REG_STATUS: u8 = 7;

// Sub-opcodes (grouped cleanly by major opcode)
pub const SUB_NOP: u8 = 0;
pub const SUB_WAIT_AT: u8 = 1;
pub const SUB_WAIT_DELTA: u8 = 2;
pub const SUB_WAIT_PIN: u8 = 3;
pub const SUB_WAIT_EDGE: u8 = 4;
pub const SUB_WAIT_EVT: u8 = 5;
pub const SUB_WAIT_NCO: u8 = 6;
pub const SUB_WAIT_IDLE: u8 = 7;

pub const SUB_PIN_SET: u8 = 0;
pub const SUB_PIN_OE: u8 = 1;
pub const SUB_PIN_GET: u8 = 2;
pub const SUB_PIN_SET_BIT: u8 = 3;
pub const SUB_PIN_OE_BIT: u8 = 4;
pub const SUB_ARB_CHECK: u8 = 5;
pub const SUB_PIN_TOGGLE: u8 = 6;
pub const SUB_PIN_XFORM: u8 = 7;

pub const SUB_SHF_RAW: u8 = 0;
pub const SUB_SHF_LUT: u8 = 1;
pub const SUB_SHF_LUT_CRC: u8 = 2;
pub const SUB_SHF_RAW_CRC: u8 = 3;
pub const SUB_SHF_RAW_AUTO: u8 = 4;
pub const SUB_SHF_LUT_STUFF: u8 = 5; // ShiftOut; ShiftIn: CLR_ISR
pub const SUB_SHF_CLR_ISR: u8 = 5;
pub const SUB_SHF_PEEK: u8 = 6; // ShiftOut; ShiftIn: GET_CNT
pub const SUB_SHF_GET_CNT: u8 = 6;
pub const SUB_SHF_OSR_IMM: u8 = 7; // ShiftOut; ShiftIn: RLC_CLR
pub const SUB_SHF_RLC_CLR: u8 = 7;

pub const SUB_FIFO_PULL: u8 = 0;
pub const SUB_FIFO_PUSH: u8 = 1;
pub const SUB_FIFO_PULL_RD: u8 = 2;
pub const SUB_FIFO_PUSH_RS: u8 = 3;
pub const SUB_XBAR_SEND: u8 = 4;
pub const SUB_XBAR_RECV: u8 = 5;
pub const SUB_FIFO_STAT: u8 = 6;
pub const SUB_FIFO_CLR: u8 = 7;

pub const SUB_ALU_ADD: u8 = 0;
pub const SUB_ALU_SUB: u8 = 1;
pub const SUB_ALU_AND: u8 = 2;
pub const SUB_ALU_OR: u8 = 3;
pub const SUB_ALU_XOR: u8 = 4;
pub const SUB_ALU_SHL: u8 = 5;
pub const SUB_ALU_SHR: u8 = 6;
pub const SUB_ALU_CMP: u8 = 7;

pub const SUB_ALUI_MOVL: u8 = 0;
pub const SUB_ALUI_MOVH: u8 = 1;
pub const SUB_ALUI_ADDI: u8 = 2;
pub const SUB_ALUI_SUBI: u8 = 3;
pub const SUB_ALUI_ANDI: u8 = 4;
pub const SUB_ALUI_ORI: u8 = 5;
pub const SUB_ALUI_XORI: u8 = 6;
pub const SUB_ALUI_CMPI: u8 = 7;

pub const SUB_MOV_COPY: u8 = 0;
pub const SUB_MOV_BSWAP: u8 = 1;
pub const SUB_MOV_BREV8: u8 = 2;
pub const SUB_MOV_BREV16: u8 = 3;
pub const SUB_MOV_LD_CYC: u8 = 4;
pub const SUB_MOV_LD_NCO: u8 = 5;
pub const SUB_MOV_LD_RLC: u8 = 6;
pub const SUB_MOV_LD_DL: u8 = 7;

pub const SUB_CRC_POLY_LO: u8 = 0;
pub const SUB_CRC_POLY_HI: u8 = 1;
pub const SUB_CRC_SEED_LO: u8 = 2;
pub const SUB_CRC_SEED_HI: u8 = 3;
pub const SUB_CRC_STEP: u8 = 4;
pub const SUB_CRC_RD_LO: u8 = 5;
pub const SUB_CRC_RD_HI: u8 = 6;
pub const SUB_CRC_CFG: u8 = 7;

pub const SUB_CFG_LUT: u8 = 0;
pub const SUB_CFG_RLC: u8 = 1;
pub const SUB_CFG_OD: u8 = 2;
pub const SUB_CFG_PINS: u8 = 3;
pub const SUB_CFG_NCO: u8 = 4;
pub const SUB_CFG_THRESH: u8 = 5;
pub const SUB_CFG_SYNC: u8 = 6;
pub const SUB_CFG_FLAGS: u8 = 7;

pub const SUB_LOOP_SET_IMM: u8 = 0; // start=pc+1, end=imm9, cnt=rd
pub const SUB_LOOP_SET_CONST: u8 = 1; // start=pc+1, end=pc+1+rd[5:0], cnt=imm9[7:0]
pub const SUB_LOOP_CANCEL: u8 = 2;
pub const SUB_LOOP_RD: u8 = 3;

pub const SUB_JMP_ABS: u8 = 0;
pub const SUB_JMP_CALL: u8 = 1;
pub const SUB_JMP_RET: u8 = 2;
pub const SUB_JMP_IND: u8 = 3;

pub const SUB_BR_BZ: u8 = 0;
pub const SUB_BR_BNZ: u8 = 1;
pub const SUB_BR_BC: u8 = 2;
pub const SUB_BR_BRLC: u8 = 3;
pub const SUB_BR_BPIN_HI: u8 = 4;
pub const SUB_BR_BPIN_LO: u8 = 5;
pub const SUB_BR_BFIFO: u8 = 6;
pub const SUB_BR_DJNZ: u8 = 7;

pub const SUB_EVT_TRIG: u8 = 0;
pub const SUB_EVT_CLR: u8 = 1;
pub const SUB_EVT_SYNC_DL: u8 = 2;
pub const SUB_EVT_ADD_DL: u8 = 3;
pub const SUB_EVT_ADD_DL_R: u8 = 4;
pub const SUB_EVT_WAIT_MASK: u8 = 5;
pub const SUB_EVT_RD: u8 = 6;
pub const SUB_EVT_DL_CHK: u8 = 7;

pub const SUB_NCO_RESET: u8 = 0;
pub const SUB_NCO_TICK: u8 = 1;
pub const SUB_NCO_SET_INC: u8 = 2;
pub const SUB_NCO_ADD_PHASE: u8 = 3;
pub const SUB_NCO_WAIT_EDGE: u8 = 4;

pub const SUB_HALT: u8 = 0;
pub const SUB_TRAP: u8 = 1;
pub const SUB_TRACE_MARK: u8 = 2;
pub const SUB_TRACE_EN: u8 = 3;

/// Host SPI slave command bytes.
pub const HOST_CMD_NOP: u8 = 0x00;
pub const HOST_CMD_WRITE_SRAM: u8 = 0x01;
pub const HOST_CMD_READ_SRAM: u8 = 0x02;
pub const HOST_CMD_WRITE_CSR: u8 = 0x03;
pub const HOST_CMD_READ_CSR: u8 = 0x04;
pub const HOST_CMD_PUSH_TX_FIFO: u8 = 0x05;
pub const HOST_CMD_POP_RX_FIFO: u8 = 0x06;
pub const HOST_CMD_STATUS_POLL: u8 = 0x07;

/// Global CSR addresses (8-bit).
pub const CSR_LANE_RUN_MASK: u8 = 0x00;
pub const CSR_LANE_RESET_MASK: u8 = 0x01;
pub const CSR_LANE_HALT_STATUS: u8 = 0x02;
pub const CSR_LANE_TRAP_STATUS: u8 = 0x03;
pub const CSR_GLOBAL_CYCLE_LO: u8 = 0x04;
pub const CSR_GLOBAL_CYCLE_HI: u8 = 0x05;
pub const CSR_PIN_RECLAIM: u8 = 0x06;
pub const CSR_TRACE_CTRL: u8 = 0x07;
pub const CSR_LANE_PC_BASE: u8 = 0x10; // + lane_idx
pub const CSR_LANE_TRAP_CODE_BASE: u8 = 0x20; // + lane_idx
pub const CSR_LANE_STATUS_BASE: u8 = 0x30; // + lane_idx
pub const CSR_PIN_MAP_BASE: u8 = 0x40; // + pin_idx

/// Decoded 32-bit Chronos instruction.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct Instruction {
    pub op: Opcode,
    pub sub: u8,
    pub rd: u8,
    pub rs: u8,
    pub side_en: bool,
    pub side_val: u8,
    pub delay: u8,
    pub imm9: u16,
}

impl Instruction {
    pub const fn new(
        op: Opcode,
        sub: u8,
        rd: u8,
        rs: u8,
        side_en: bool,
        side_val: u8,
        delay: u8,
        imm9: u16,
    ) -> Self {
        Self {
            op,
            sub: sub & 0x07,
            rd: rd & 0x07,
            rs: rs & 0x07,
            side_en,
            side_val: side_val & 0x0F,
            delay: delay & 0x1F,
            imm9: imm9 & 0x1FF,
        }
    }

    pub const fn nop() -> Self {
        Self::new(Opcode::NopWait, SUB_NOP, 0, 0, false, 0, 0, 0)
    }

    /// Encode to 32-bit machine word.
    pub const fn encode(self) -> u32 {
        (((self.op as u32) & OP_MASK) << SHIFT_OP)
            | (((self.sub as u32) & SUB_MASK) << SHIFT_SUB)
            | (((self.rd as u32) & REG_MASK) << SHIFT_RD)
            | (((self.rs as u32) & REG_MASK) << SHIFT_RS)
            | ((if self.side_en { 1u32 } else { 0u32 }) << SHIFT_SIDE_EN)
            | (((self.side_val as u32) & SIDE_VAL_MASK) << SHIFT_SIDE_VAL)
            | (((self.delay as u32) & DELAY_MASK) << SHIFT_DELAY)
            | ((self.imm9 as u32) & IMM9_MASK)
    }

    /// Decode from 32-bit machine word.
    pub const fn decode(word: u32) -> Self {
        Self {
            op: Opcode::from_u8(((word >> SHIFT_OP) & OP_MASK) as u8),
            sub: ((word >> SHIFT_SUB) & SUB_MASK) as u8,
            rd: ((word >> SHIFT_RD) & REG_MASK) as u8,
            rs: ((word >> SHIFT_RS) & REG_MASK) as u8,
            side_en: ((word >> SHIFT_SIDE_EN) & 1) != 0,
            side_val: ((word >> SHIFT_SIDE_VAL) & SIDE_VAL_MASK) as u8,
            delay: ((word >> SHIFT_DELAY) & DELAY_MASK) as u8,
            imm9: (word & IMM9_MASK) as u16,
        }
    }
}

/// Generate SystemVerilog package `chronos_isa_pkg.sv`.
pub fn generate_sv_pkg() -> String {
    let mut s = String::new();
    s.push_str("// AUTO-GENERATED by `cargo run --release --bin chronos_codegen`.\n");
    s.push_str("// DO NOT EDIT MANUALLY. Source of truth: crates/isa_spec/src/lib.rs\n\n");
    s.push_str("`ifndef CHRONOS_ISA_PKG_SV\n`define CHRONOS_ISA_PKG_SV\n\n");
    s.push_str("package chronos_isa_pkg;\n");
    s.push_str("  // Bitfield positions\n");
    s.push_str("  localparam int ISA_WIDTH      = 32;\n");
    s.push_str("  localparam int OP_MSB         = 31;\n  localparam int OP_LSB         = 28;\n");
    s.push_str("  localparam int SUB_MSB        = 27;\n  localparam int SUB_LSB        = 25;\n");
    s.push_str("  localparam int RD_MSB         = 24;\n  localparam int RD_LSB         = 22;\n");
    s.push_str("  localparam int RS_MSB         = 21;\n  localparam int RS_LSB         = 19;\n");
    s.push_str("  localparam int SIDE_EN_BIT    = 18;\n");
    s.push_str("  localparam int SIDE_VAL_MSB   = 17;\n  localparam int SIDE_VAL_LSB   = 14;\n");
    s.push_str("  localparam int DELAY_MSB      = 13;\n  localparam int DELAY_LSB      = 9;\n");
    s.push_str("  localparam int IMM9_MSB       = 8;\n  localparam int IMM9_LSB       = 0;\n\n");

    s.push_str("  // Major opcodes [31:28]\n");
    for op in Opcode::ALL {
        s.push_str(&format!(
            "  localparam logic [3:0] {:<14} = 4'h{:X};\n",
            op.sv_name(),
            op as u8
        ));
    }

    s.push_str("\n  // Registers [24:22] / [21:19]\n");
    for (name, val) in [
        ("REG_R0", REG_R0),
        ("REG_R1", REG_R1),
        ("REG_R2", REG_R2),
        ("REG_R3", REG_R3),
        ("REG_OSR", REG_OSR),
        ("REG_ISR", REG_ISR),
        ("REG_DEADLINE", REG_DEADLINE),
        ("REG_EDGE_DELTA", REG_EDGE_DELTA),
        ("REG_AUX", REG_AUX),
        ("REG_STATUS", REG_STATUS),
    ] {
        s.push_str(&format!("  localparam logic [2:0] {name:<14} = 3'd{val};\n"));
    }

    let sub_consts: &[(&str, u8)] = &[
        ("SUB_NOP", SUB_NOP),
        ("SUB_WAIT_AT", SUB_WAIT_AT),
        ("SUB_WAIT_DELTA", SUB_WAIT_DELTA),
        ("SUB_WAIT_PIN", SUB_WAIT_PIN),
        ("SUB_WAIT_EDGE", SUB_WAIT_EDGE),
        ("SUB_WAIT_EVT", SUB_WAIT_EVT),
        ("SUB_WAIT_NCO", SUB_WAIT_NCO),
        ("SUB_WAIT_IDLE", SUB_WAIT_IDLE),
        ("SUB_PIN_SET", SUB_PIN_SET),
        ("SUB_PIN_OE", SUB_PIN_OE),
        ("SUB_PIN_GET", SUB_PIN_GET),
        ("SUB_PIN_SET_BIT", SUB_PIN_SET_BIT),
        ("SUB_PIN_OE_BIT", SUB_PIN_OE_BIT),
        ("SUB_ARB_CHECK", SUB_ARB_CHECK),
        ("SUB_PIN_TOGGLE", SUB_PIN_TOGGLE),
        ("SUB_PIN_XFORM", SUB_PIN_XFORM),
        ("SUB_SHF_RAW", SUB_SHF_RAW),
        ("SUB_SHF_LUT", SUB_SHF_LUT),
        ("SUB_SHF_LUT_CRC", SUB_SHF_LUT_CRC),
        ("SUB_SHF_RAW_CRC", SUB_SHF_RAW_CRC),
        ("SUB_SHF_RAW_AUTO", SUB_SHF_RAW_AUTO),
        ("SUB_SHF_LUT_STUFF", SUB_SHF_LUT_STUFF),
        ("SUB_SHF_CLR_ISR", SUB_SHF_CLR_ISR),
        ("SUB_SHF_PEEK", SUB_SHF_PEEK),
        ("SUB_SHF_GET_CNT", SUB_SHF_GET_CNT),
        ("SUB_SHF_OSR_IMM", SUB_SHF_OSR_IMM),
        ("SUB_SHF_RLC_CLR", SUB_SHF_RLC_CLR),
        ("SUB_FIFO_PULL", SUB_FIFO_PULL),
        ("SUB_FIFO_PUSH", SUB_FIFO_PUSH),
        ("SUB_FIFO_PULL_RD", SUB_FIFO_PULL_RD),
        ("SUB_FIFO_PUSH_RS", SUB_FIFO_PUSH_RS),
        ("SUB_XBAR_SEND", SUB_XBAR_SEND),
        ("SUB_XBAR_RECV", SUB_XBAR_RECV),
        ("SUB_FIFO_STAT", SUB_FIFO_STAT),
        ("SUB_FIFO_CLR", SUB_FIFO_CLR),
        ("SUB_ALU_ADD", SUB_ALU_ADD),
        ("SUB_ALU_SUB", SUB_ALU_SUB),
        ("SUB_ALU_AND", SUB_ALU_AND),
        ("SUB_ALU_OR", SUB_ALU_OR),
        ("SUB_ALU_XOR", SUB_ALU_XOR),
        ("SUB_ALU_SHL", SUB_ALU_SHL),
        ("SUB_ALU_SHR", SUB_ALU_SHR),
        ("SUB_ALU_CMP", SUB_ALU_CMP),
        ("SUB_ALUI_MOVL", SUB_ALUI_MOVL),
        ("SUB_ALUI_MOVH", SUB_ALUI_MOVH),
        ("SUB_ALUI_ADDI", SUB_ALUI_ADDI),
        ("SUB_ALUI_SUBI", SUB_ALUI_SUBI),
        ("SUB_ALUI_ANDI", SUB_ALUI_ANDI),
        ("SUB_ALUI_ORI", SUB_ALUI_ORI),
        ("SUB_ALUI_XORI", SUB_ALUI_XORI),
        ("SUB_ALUI_CMPI", SUB_ALUI_CMPI),
        ("SUB_MOV_COPY", SUB_MOV_COPY),
        ("SUB_MOV_BSWAP", SUB_MOV_BSWAP),
        ("SUB_MOV_BREV8", SUB_MOV_BREV8),
        ("SUB_MOV_BREV16", SUB_MOV_BREV16),
        ("SUB_MOV_LD_CYC", SUB_MOV_LD_CYC),
        ("SUB_MOV_LD_NCO", SUB_MOV_LD_NCO),
        ("SUB_MOV_LD_RLC", SUB_MOV_LD_RLC),
        ("SUB_MOV_LD_DL", SUB_MOV_LD_DL),
        ("SUB_CRC_POLY_LO", SUB_CRC_POLY_LO),
        ("SUB_CRC_POLY_HI", SUB_CRC_POLY_HI),
        ("SUB_CRC_SEED_LO", SUB_CRC_SEED_LO),
        ("SUB_CRC_SEED_HI", SUB_CRC_SEED_HI),
        ("SUB_CRC_STEP", SUB_CRC_STEP),
        ("SUB_CRC_RD_LO", SUB_CRC_RD_LO),
        ("SUB_CRC_RD_HI", SUB_CRC_RD_HI),
        ("SUB_CRC_CFG", SUB_CRC_CFG),
        ("SUB_CFG_LUT", SUB_CFG_LUT),
        ("SUB_CFG_RLC", SUB_CFG_RLC),
        ("SUB_CFG_OD", SUB_CFG_OD),
        ("SUB_CFG_PINS", SUB_CFG_PINS),
        ("SUB_CFG_NCO", SUB_CFG_NCO),
        ("SUB_CFG_THRESH", SUB_CFG_THRESH),
        ("SUB_CFG_SYNC", SUB_CFG_SYNC),
        ("SUB_CFG_FLAGS", SUB_CFG_FLAGS),
        ("SUB_LOOP_SET_IMM", SUB_LOOP_SET_IMM),
        ("SUB_LOOP_SET_CONST", SUB_LOOP_SET_CONST),
        ("SUB_LOOP_CANCEL", SUB_LOOP_CANCEL),
        ("SUB_LOOP_RD", SUB_LOOP_RD),
        ("SUB_JMP_ABS", SUB_JMP_ABS),
        ("SUB_JMP_CALL", SUB_JMP_CALL),
        ("SUB_JMP_RET", SUB_JMP_RET),
        ("SUB_JMP_IND", SUB_JMP_IND),
        ("SUB_BR_BZ", SUB_BR_BZ),
        ("SUB_BR_BNZ", SUB_BR_BNZ),
        ("SUB_BR_BC", SUB_BR_BC),
        ("SUB_BR_BRLC", SUB_BR_BRLC),
        ("SUB_BR_BPIN_HI", SUB_BR_BPIN_HI),
        ("SUB_BR_BPIN_LO", SUB_BR_BPIN_LO),
        ("SUB_BR_BFIFO", SUB_BR_BFIFO),
        ("SUB_BR_DJNZ", SUB_BR_DJNZ),
        ("SUB_EVT_TRIG", SUB_EVT_TRIG),
        ("SUB_EVT_CLR", SUB_EVT_CLR),
        ("SUB_EVT_SYNC_DL", SUB_EVT_SYNC_DL),
        ("SUB_EVT_ADD_DL", SUB_EVT_ADD_DL),
        ("SUB_EVT_ADD_DL_R", SUB_EVT_ADD_DL_R),
        ("SUB_EVT_WAIT_MASK", SUB_EVT_WAIT_MASK),
        ("SUB_EVT_RD", SUB_EVT_RD),
        ("SUB_EVT_DL_CHK", SUB_EVT_DL_CHK),
        ("SUB_NCO_RESET", SUB_NCO_RESET),
        ("SUB_NCO_TICK", SUB_NCO_TICK),
        ("SUB_NCO_SET_INC", SUB_NCO_SET_INC),
        ("SUB_NCO_ADD_PHASE", SUB_NCO_ADD_PHASE),
        ("SUB_NCO_WAIT_EDGE", SUB_NCO_WAIT_EDGE),
        ("SUB_HALT", SUB_HALT),
        ("SUB_TRAP", SUB_TRAP),
        ("SUB_TRACE_MARK", SUB_TRACE_MARK),
        ("SUB_TRACE_EN", SUB_TRACE_EN),
    ];

    s.push_str("\n  // Sub-opcodes [27:25]\n");
    for (name, val) in sub_consts {
        s.push_str(&format!("  localparam logic [2:0] {name:<18} = 3'd{val};\n"));
    }

    s.push_str("\n  // Host SPI commands\n");
    for (name, val) in [
        ("HOST_CMD_NOP", HOST_CMD_NOP),
        ("HOST_CMD_WRITE_SRAM", HOST_CMD_WRITE_SRAM),
        ("HOST_CMD_READ_SRAM", HOST_CMD_READ_SRAM),
        ("HOST_CMD_WRITE_CSR", HOST_CMD_WRITE_CSR),
        ("HOST_CMD_READ_CSR", HOST_CMD_READ_CSR),
        ("HOST_CMD_PUSH_TX_FIFO", HOST_CMD_PUSH_TX_FIFO),
        ("HOST_CMD_POP_RX_FIFO", HOST_CMD_POP_RX_FIFO),
        ("HOST_CMD_STATUS_POLL", HOST_CMD_STATUS_POLL),
    ] {
        s.push_str(&format!("  localparam logic [7:0] {name:<22} = 8'h{val:02X};\n"));
    }

    s.push_str("\n  // Global CSR addresses\n");
    for (name, val) in [
        ("CSR_LANE_RUN_MASK", CSR_LANE_RUN_MASK),
        ("CSR_LANE_RESET_MASK", CSR_LANE_RESET_MASK),
        ("CSR_LANE_HALT_STATUS", CSR_LANE_HALT_STATUS),
        ("CSR_LANE_TRAP_STATUS", CSR_LANE_TRAP_STATUS),
        ("CSR_GLOBAL_CYCLE_LO", CSR_GLOBAL_CYCLE_LO),
        ("CSR_GLOBAL_CYCLE_HI", CSR_GLOBAL_CYCLE_HI),
        ("CSR_PIN_RECLAIM", CSR_PIN_RECLAIM),
        ("CSR_TRACE_CTRL", CSR_TRACE_CTRL),
        ("CSR_LANE_PC_BASE", CSR_LANE_PC_BASE),
        ("CSR_LANE_TRAP_CODE_BASE", CSR_LANE_TRAP_CODE_BASE),
        ("CSR_LANE_STATUS_BASE", CSR_LANE_STATUS_BASE),
        ("CSR_PIN_MAP_BASE", CSR_PIN_MAP_BASE),
    ] {
        s.push_str(&format!("  localparam logic [7:0] {name:<24} = 8'h{val:02X};\n"));
    }

    s.push_str("endpackage\n\n`endif // CHRONOS_ISA_PKG_SV\n");
    s
}

/// Generate plain include header `chronos_isa_defs.svh` (100% compatible with Yosys, SBY, EQY, Verilator, and LibreLane).
pub fn generate_svh_defs() -> String {
    let pkg = generate_sv_pkg();
    let mut s = String::new();
    for line in pkg.lines() {
        if line.starts_with("package ")
            || line.starts_with("endpackage")
            || line.starts_with("`ifndef ")
            || line.starts_with("`define ")
            || line.starts_with("`endif")
        {
            continue;
        }
        s.push_str(&line.replace("  localparam ", "localparam "));
        s.push('\n');
    }
    s
}

/// Generate Lean 4 `Chronos/ISADefs.lean`.
pub fn generate_lean_defs() -> String {
    let mut s = String::new();
    s.push_str("-- AUTO-GENERATED by `cargo run --release --bin chronos_codegen`.\n");
    s.push_str("-- DO NOT EDIT MANUALLY. Source of truth: crates/isa_spec/src/lib.rs\n\n");
    s.push_str("namespace Chronos.ISADefs\n\n");
    s.push_str("def isaWidth : Nat := 32\n");
    s.push_str("def shiftOp : Nat := 28\n");
    s.push_str("def shiftSub : Nat := 25\n");
    s.push_str("def shiftRd : Nat := 22\n");
    s.push_str("def shiftRs : Nat := 19\n");
    s.push_str("def shiftSideEn : Nat := 18\n");
    s.push_str("def shiftSideVal : Nat := 14\n");
    s.push_str("def shiftDelay : Nat := 9\n");
    s.push_str("def shiftImm9 : Nat := 0\n\n");

    s.push_str("/-- Major 4-bit opcode (`[31:28]`). -/\n");
    s.push_str("inductive Opcode where\n");
    for op in Opcode::ALL {
        s.push_str(&format!("  | {}\n", op.lean_name()));
    }
    s.push_str("  deriving Repr, DecidableEq\n\n");

    s.push_str("def Opcode.toNat : Opcode → Nat\n");
    for op in Opcode::ALL {
        s.push_str(&format!("  | .{} => {}\n", op.lean_name(), op as u8));
    }

    s.push_str("\ndef Opcode.decodeNat (n : Nat) : Opcode :=\n  match n % 16 with\n");
    for op in Opcode::ALL {
        if (op as u8) < 15 {
            s.push_str(&format!("  | {} => .{}\n", op as u8, op.lean_name()));
        } else {
            s.push_str(&format!("  | _ => .{}\n", op.lean_name()));
        }
    }

    s.push_str("\ntheorem Opcode.decodeNat_toNat (op : Opcode) : Opcode.decodeNat op.toNat = op := by\n");
    s.push_str("  cases op <;> rfl\n\n");
    s.push_str("theorem Opcode.toNat_lt_16 (op : Opcode) : op.toNat < 16 := by\n");
    s.push_str("  cases op <;> decide\n\n");

    s.push_str("end Chronos.ISADefs\n");
    s
}

/// Generate Markdown ISA Reference.
pub fn generate_md_doc() -> String {
    let mut s = String::new();
    s.push_str("# Chronos ISA v1.0 Reference\n\n");
    s.push_str("> AUTO-GENERATED by `cargo run --release --bin chronos_codegen` from `crates/isa_spec/src/lib.rs`.\n\n");
    s.push_str("## 32-bit Instruction Format\n\n");
    s.push_str("| Field | Bits | Width | Description |\n|---|---|---:|---|\n");
    s.push_str("| `op` | `[31:28]` | 4 | Major opcode (`0x0..0xF`) |\n");
    s.push_str("| `sub` | `[27:25]` | 3 | Sub-opcode (`0..7`) |\n");
    s.push_str("| `rd` | `[24:22]` | 3 | Dest reg (`0..3=R0..R3`, `4=OSR`, `5=ISR`, `6=DEADLINE`, `7=AUX`) |\n");
    s.push_str("| `rs` | `[21:19]` | 3 | Src reg (`0..3=R0..R3`, `4=OSR`, `5=ISR`, `6=EDGE_DELTA`, `7=STATUS`) |\n");
    s.push_str("| `side_en` | `[18]` | 1 | Side-set enable |\n");
    s.push_str("| `side_val` | `[17:14]` | 4 | Side-set pin output value |\n");
    s.push_str("| `delay` | `[13:9]` | 5 | Exact post-execution stall cycles (`0..31`) |\n");
    s.push_str("| `imm9` | `[8:0]` | 9 | Immediate / branch target (`0..511`) / options |\n\n");

    s.push_str("## Major Opcodes\n\n| Hex | Name | Purpose |\n|---|---|---|\n");
    for op in Opcode::ALL {
        s.push_str(&format!("| `0x{:X}` | `{}` | {} |\n", op as u8, op.sv_name(), op.doc()));
    }

    s.push_str("\n## Host SPI Commands\n\n| Byte | Name |\n|---|---|\n");
    for (name, val) in [
        ("HOST_CMD_NOP", HOST_CMD_NOP),
        ("HOST_CMD_WRITE_SRAM", HOST_CMD_WRITE_SRAM),
        ("HOST_CMD_READ_SRAM", HOST_CMD_READ_SRAM),
        ("HOST_CMD_WRITE_CSR", HOST_CMD_WRITE_CSR),
        ("HOST_CMD_READ_CSR", HOST_CMD_READ_CSR),
        ("HOST_CMD_PUSH_TX_FIFO", HOST_CMD_PUSH_TX_FIFO),
        ("HOST_CMD_POP_RX_FIFO", HOST_CMD_POP_RX_FIFO),
        ("HOST_CMD_STATUS_POLL", HOST_CMD_STATUS_POLL),
    ] {
        s.push_str(&format!("| `0x{val:02X}` | `{name}` |\n"));
    }

    s.push_str("\n## Global CSR Map\n\n| Addr | Name |\n|---|---|\n");
    for (name, val) in [
        ("CSR_LANE_RUN_MASK", CSR_LANE_RUN_MASK),
        ("CSR_LANE_RESET_MASK", CSR_LANE_RESET_MASK),
        ("CSR_LANE_HALT_STATUS", CSR_LANE_HALT_STATUS),
        ("CSR_LANE_TRAP_STATUS", CSR_LANE_TRAP_STATUS),
        ("CSR_GLOBAL_CYCLE_LO", CSR_GLOBAL_CYCLE_LO),
        ("CSR_GLOBAL_CYCLE_HI", CSR_GLOBAL_CYCLE_HI),
        ("CSR_PIN_RECLAIM", CSR_PIN_RECLAIM),
        ("CSR_TRACE_CTRL", CSR_TRACE_CTRL),
        ("CSR_LANE_PC_BASE", CSR_LANE_PC_BASE),
        ("CSR_LANE_TRAP_CODE_BASE", CSR_LANE_TRAP_CODE_BASE),
        ("CSR_LANE_STATUS_BASE", CSR_LANE_STATUS_BASE),
        ("CSR_PIN_MAP_BASE", CSR_PIN_MAP_BASE),
    ] {
        s.push_str(&format!("| `0x{val:02X}` | `{name}` |\n"));
    }
    s
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn round_trip_all_opcodes_and_boundaries() {
        for op in Opcode::ALL {
            for sub in 0u8..8 {
                for (rd, rs) in [(0, 7), (3, 4), (6, 2), (7, 0)] {
                    for side_en in [false, true] {
                        for side_val in [0u8, 0x5, 0xA, 0xF] {
                            for delay in [0u8, 1, 15, 31] {
                                for imm9 in [0u16, 1, 255, 256, 511] {
                                    let ins = Instruction::new(
                                        op, sub, rd, rs, side_en, side_val, delay, imm9,
                                    );
                                    let w = ins.encode();
                                    let dec = Instruction::decode(w);
                                    assert_eq!(dec, ins, "mismatch for word=0x{w:08x}");
                                    assert_eq!(dec.encode(), w);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
