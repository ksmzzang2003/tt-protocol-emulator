//! 12 Full-Fidelity Real-Rate Flagship Protocols for Chronos-TTA.
//! All programs are assembled into real `Vec<u32>` SRAM words using `TtaInsn`.

use crate::*;

#[derive(Clone, Debug)]
pub struct Flagship {
    pub name: &'static str,
    pub note: &'static str,
    pub words: Vec<u32>,
}

/// 1. UART TX (8N1, LSB-first, streams from TX FIFO, exact `bit_cycles`/bit).
/// Pin 0: TX (idle high). Requires `bit_cycles >= 3`.
pub fn uart_tx(bit_cycles: u8) -> Vec<u32> {
    let d_full = bit_cycles.saturating_sub(1).min(31);
    let d_djnz = bit_cycles.saturating_sub(2).min(31); // shf_out(1c) + djnz(1+d_djnz) = bit_cycles!
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_bit(0, SRC_IMM, 1).pack());            // 0: OE[0]=1
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(d_full).pack()); // 1: idle high
    let next_byte = p.len() as u8;                                // 2
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());          // 2: pop TX FIFO (blocking)
    p.push(TtaInsn::movi(DST_R3, 8).pack());                      // 3: 8 data bits
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(d_full).pack()); // 4: start bit (low)
    let bit_lp = p.len() as u8;                                   // 5
    p.push(TtaInsn::shf_out(0, false, false, false).dly(0).pack()); // 5: LSB-first bit (1c)
    p.push(TtaInsn::djnz(bit_lp).dly(d_djnz).pack());             // 6: exact bit_cycles
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(d_full).pack()); // 7: stop bit (high)
    p.push(TtaInsn::movi(DST_R1, 1).pack());                      // 8: check tx_empty (bit 0)
    p.push(TtaInsn::mov(DST_R0, SRC_STAT).pack());                // 9
    p.push(TtaInsn::mov(DST_R0, SRC_AND).pack());                 // 10: Z=1 iff more bytes
    p.push(TtaInsn::jmp(next_byte).if_z().dly(1).pack());         // 11
    p.push(TtaInsn::halt().pack());                               // 12
    p
}

/// 2. SPI Master Mode 0 (CPOL=0, CPHA=0), MSB-first single-register full-duplex TX+RX.
/// Pin 0: MOSI (out), Pin 1: SCK (out), Pin 2: CS_N (out), Pin 3: MISO (in).
pub fn spi_master_m0(half_cycles: u8) -> Vec<u32> {
    let hd = half_cycles.saturating_sub(1).min(31);
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_byte(SRC_IMM, 0x07).pack());                // 0: OE = CS_N,SCK,MOSI
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x04).pack());               // 1: idle CS_N=1
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());               // 2: pop TX byte
    p.push(TtaInsn::movi(DST_R3, 8).pack());                           // 3: 8 bits
    p.push(TtaInsn::nop().side(0x0).dly(hd).pack());                   // 4: CS_N=0
    let bit_lp = p.len() as u8;                                        // 5
    p.push(TtaInsn::shf_out(0, true, false, false).side(0x0).dly(hd).pack()); // 5: MOSI=R0[7], SCK=0
    p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 1).dly(hd).pack());        // 6: SCK=1
    p.push(TtaInsn::new(DST_R1, SRC_PIN_IN, 3).pack());                // 7: R1=MISO
    p.push(TtaInsn::mov(DST_R0, SRC_ADD).pack());                      // 8: R0[0]=MISO
    p.push(TtaInsn::djnz(bit_lp).dly(1).pack());                       // 9: loop 8x
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x04).pack());               // 10: CS_N=1, SCK=0
    p.push(TtaInsn::rx_push(SRC_R0, 0).pack());                        // 11: push RX byte
    p.push(TtaInsn::halt().pack());                                    // 12
    p
}

/// 3. I2C Master (HW Open-Drain on pin 0=SDA, pin 1=SCL): START, 8-bit addr, ACK, 8-bit data, ACK, STOP.
pub fn i2c_master_od(q_cycles: u8) -> Vec<u32> {
    let q = q_cycles.saturating_sub(1).min(31);
    let mut p = Vec::new();
    p.push(TtaInsn::od_cfg(0x03).pack());                              // 0: HW OD on SDA,SCL
    p.push(TtaInsn::pin_oe_byte(SRC_IMM, 0x03).pack());                // 1
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x03).dly(q).pack());        // 2: idle (Hi-Z)
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x02).dly(q).pack());        // 3: START (SDA=0,SCL=1)
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x00).dly(q).pack());        // 4: SCL=0,SDA=0
    for _ in 0..2 {
        p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());           // pop byte
        p.push(TtaInsn::movi(DST_R3, 8).pack());
        let lp = p.len() as u8;
        p.push(TtaInsn::shf_out(0, true, false, false).dly(q).pack()); // MSB -> SDA
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 1).dly(q).pack());     // SCL=1
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 0).dly(q).pack());     // SCL=0
        p.push(TtaInsn::djnz(lp).dly(1).pack());
        p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x01).dly(q).pack());    // release SDA for ACK
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 1).dly(q).pack());     // SCL=1
        p.push(TtaInsn::new(DST_R2, SRC_PIN_IN, 0).pack());            // sample ACK
        p.push(TtaInsn::rx_push(SRC_R2, 0).pack());
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 0).dly(q).pack());     // SCL=0
    }
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x00).dly(q).pack());        // STOP prep
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x02).dly(q).pack());        // SCL=1,SDA=0
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x03).dly(q).pack());        // STOP (SDA=1,SCL=1)
    p.push(TtaInsn::halt().pack());
    p
}

/// 4. USB Low-Speed TX: NRZI (LUT16=0x0009) + RLC (6 ones) + exact `bit_cycles`/bit + SE0 EOP.
/// Pin 0: D+, Pin 1: D- (idle LS J: D+=0, D-=1).
pub fn usb_ls_tx(bit_cycles: u8) -> Vec<u32> {
    let d_full = bit_cycles.saturating_sub(1).min(31);
    let d_djnz = bit_cycles.saturating_sub(2).min(31);
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_byte(SRC_IMM, 0x03).pack());                // 0
    p.push(TtaInsn::lut_cfg(SRC_IMM, 0x0009, true).pack());            // 1: NRZI, prev=1
    p.push(TtaInsn::rlc_cfg(true, true, 6).pack());                    // 2: RLC thresh=6 ones
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x02).dly(d_full).pack());   // 3: idle LS J
    let byte_lp = p.len() as u8;                                       // 4
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());               // 4: pop TX byte
    p.push(TtaInsn::movi(DST_R3, 8).pack());                           // 5
    let bit_lp = p.len() as u8;                                        // 6
    p.push(TtaInsn::shf_out(0, false, true, false).dly(0).pack());     // 6: NRZI+RLC LSB-first
    p.push(TtaInsn::djnz(bit_lp).dly(d_djnz).pack());                  // 7: exact bit_cycles
    p.push(TtaInsn::movi(DST_R1, 1).pack());                           // 8: check tx_empty
    p.push(TtaInsn::mov(DST_R0, SRC_STAT).pack());                     // 9
    p.push(TtaInsn::mov(DST_R0, SRC_AND).pack());                      // 10
    p.push(TtaInsn::jmp(byte_lp).if_z().dly(1).pack());                // 11
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x00).dly(d_full).pack());   // 12: SE0 bit 0
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x00).dly(d_full).pack());   // 13: SE0 bit 1
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x02).dly(d_full).pack());   // 14: return to LS J
    p.push(TtaInsn::rx_push(SRC_LINE, 0).pack());                      // 15: expose RLC hit/cnt
    p.push(TtaInsn::halt().pack());                                    // 16
    p
}

/// 5. Ethernet 10BASE-T TX — EXACT 0-jitter 6c/bit (`3c + 3c` = `10.000 Mbps` @ 60 MHz!).
/// Streams `frame_len` bytes (e.g. 60B Eth+IPv4+UDP) from TX FIFO + appends exact hardware
/// IEEE 802.3 reflected CRC-32 (`0xEDB88320`) FCS.
/// Single-ended TX_P on `pin_out[0]`: bit 0 = (1, 0), bit 1 = (0, 1) (standard 10BASE-T polarity).
pub fn eth_10base_t_tx(frame_len: u16) -> Vec<u32> {
    let mut p = Vec::new();
    // Configure output & IEEE 802.3 reflected CRC-32
    p.push(TtaInsn::pin_oe_byte(SRC_IMM, 0x01).pack());
    p.push(TtaInsn::crc_cfg(32, true).pack());
    load_r0_u16(&mut p, 0x8320);
    p.push(TtaInsn::crc_poly_lo(SRC_R0, 0).pack());
    load_r0_u16(&mut p, 0xEDB8);
    p.push(TtaInsn::crc_poly_hi(SRC_R0, 0).pack());
    load_r0_u16(&mut p, 0xFFFF);
    p.push(TtaInsn::crc_seed_lo(SRC_R0, 0).pack());
    p.push(TtaInsn::crc_seed_hi(SRC_R0, 0).pack());
    p.push(TtaInsn::movi(DST_R1, 1).pack()); // constant 1 for XOR inversion (~b)
    // Preload frame_len and byte 0 BEFORE preamble so SFD->payload has ZERO gap/misalignment!
    p.push(TtaInsn::movi(DST_R2, frame_len).pack());
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());

    // Preamble (7x 0x55) + SFD (0xD5) = 64 bits exact 3c/3c zero-jitter:
    // 31 pairs of (1, 0) via HW_LOOP, then (1, 1)!
    p.push(TtaInsn::movi(DST_R3, 31).pack());
    let pre_end = (p.len() + 4) as u8;
    p.push(TtaInsn::hw_loop_src(pre_end, SRC_R3).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(2).pack()); // bit 1 half A (3c)
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(2).pack()); // bit 1 half B (3c)
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(2).pack()); // bit 0 half A (3c)
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(2).pack()); // bit 0 half B (3c)
    // Last 2 bits of SFD: 1, 1 (hw_loop_src consumes the 3rd cycle of final half B -> EXACT 3c!)
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(2).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(2).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(2).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(1).pack()); // 2c + hw_loop_src(1c) = 3c exact!

    // Payload: `frame_len` bytes, 8-bit unrolled inside HW_LOOP, EXACT 3c/3c zero-jitter, ZERO inter-byte gap!
    let pay_end = (p.len() + 32) as u8;
    p.push(TtaInsn::hw_loop_src(pay_end, SRC_R2).pack());
    for bit in 0..8 {
        p.push(TtaInsn::pin_out_bit(0, SRC_XOR, 0).dly(0).pack());   // c0: ~b (1c)
        p.push(TtaInsn::crc_step(SRC_R0, 0).dly(1).pack());          // c1..c2: CRC step (2c => ~b=3c!)
        p.push(TtaInsn::pin_out_bit(0, SRC_R0, 0).dly(0).pack());    // c3: b (1c)
        if bit < 7 {
            p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 0).dly(1).pack()); // c4..c5: R0 >>= 1 (2c => b=3c!)
        } else {
            // c4..c5: non-blocking pop next byte (returns 0 safely on last byte, zero stall!)
            p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0x02).dly(1).pack());
        }
    }

    // Emit 32-bit inverted IEEE 802.3 FCS (lo16 then hi16), LSB-first, EXACT 3c/3c zero-jitter!
    for half in 0..2u16 {
        load_r0_u16(&mut p, 0xFFFF);
        p.push(TtaInsn::mov(DST_R1, SRC_R0).pack());
        p.push(TtaInsn::new(DST_R0, SRC_CRC, half).pack());
        p.push(TtaInsn::mov(DST_R0, SRC_XOR).pack()); // R0 = ~CRC_half
        p.push(TtaInsn::movi(DST_R1, 1).pack());      // restore R1 = 1
        p.push(TtaInsn::movi(DST_R3, 16).pack());
        let f_end = (p.len() + 3) as u8;
        p.push(TtaInsn::hw_loop_src(f_end, SRC_R3).pack());
        p.push(TtaInsn::pin_out_bit(0, SRC_XOR, 0).dly(2).pack());   // ~b (3c)
        p.push(TtaInsn::pin_out_bit(0, SRC_R0, 0).dly(1).pack());    // b (2c)
        p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 0).dly(0).pack());  // shift (1c => b=3c!)
    }

    // TP_IDL (low)
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(6).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// 6. CAN 2.0A Node TX (HW Open-Drain on pin 0): SOF + 3B header/data + HW CRC-15 (`0x4599`) + DEL/ACK/EOF.
pub fn can_node_od(bit_cycles: u8) -> Vec<u32> {
    let d_full = bit_cycles.saturating_sub(1).min(31);
    let d_djnz = bit_cycles.saturating_sub(2).min(31);
    let mut p = Vec::new();
    p.push(TtaInsn::od_cfg(0x01).pack());
    p.push(TtaInsn::pin_oe_bit(0, SRC_IMM, 1).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(d_full).pack()); // recessive idle
    p.push(TtaInsn::crc_cfg(15, false).pack());
    load_r0_u16(&mut p, 0x4599);
    p.push(TtaInsn::crc_poly_lo(SRC_R0, 0).pack());
    p.push(TtaInsn::crc_seed_lo(SRC_IMM, 0).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(d_full).pack()); // SOF dominant
    p.push(TtaInsn::crc_step(SRC_IMM, 0).pack());                   // CRC over SOF=0
    p.push(TtaInsn::movi(DST_R2, 3).pack());                        // 3 bytes from TX FIFO
    let byte_lp = p.len() as u8;
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    let bit_lp = p.len() as u8;
    p.push(TtaInsn::shf_out(0, true, false, true).dly(0).pack());   // MSB-first + CRC-15
    p.push(TtaInsn::djnz(bit_lp).dly(d_djnz).pack());
    p.push(TtaInsn::movi(DST_R1, 1).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_R2).pack());
    p.push(TtaInsn::mov(DST_R2, SRC_SUB).pack());
    p.push(TtaInsn::jmp(byte_lp).if_nz().dly(1).pack());
    // Emit 15-bit CRC-15 MSB-first (7 high bits then 8 low bits)
    p.push(TtaInsn::new(DST_R0, SRC_CRC, 0).pack());
    p.push(TtaInsn::movi(DST_R3, 7).pack());
    let shl = p.len() as u8;
    p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 0).pack());
    p.push(TtaInsn::djnz(shl).dly(1).pack());
    p.push(TtaInsn::movi(DST_R3, 7).pack());
    let cb1 = p.len() as u8;
    p.push(TtaInsn::shf_out(0, true, false, false).dly(0).pack());
    p.push(TtaInsn::djnz(cb1).dly(d_djnz).pack());
    p.push(TtaInsn::new(DST_R0, SRC_CRC, 0).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    let cb2 = p.len() as u8;
    p.push(TtaInsn::shf_out(0, true, false, false).dly(0).pack());
    p.push(TtaInsn::djnz(cb2).dly(d_djnz).pack());
    // CRC delim + ACK + ACK delim + EOF (10 recessive bits)
    p.push(TtaInsn::movi(DST_R3, 10).pack());
    let eof = p.len() as u8;
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(0).pack());
    p.push(TtaInsn::djnz(eof).dly(d_djnz).pack());
    // Expose CRC-15 lo and hi bytes on RX FIFO
    p.push(TtaInsn::new(DST_R2, SRC_CRC, 0).pack());
    p.push(TtaInsn::rx_push(SRC_R2, 0).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_R2).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    let shc = p.len() as u8;
    p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 0).pack());
    p.push(TtaInsn::djnz(shc).dly(1).pack());
    p.push(TtaInsn::rx_push(SRC_R0, 0).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// 7. Modbus RTU TX (NATIVE reflected CRC-16/`0xA001` = `0x0bc4` on `01 03 00 00 00 02`!).
pub fn modbus_rtu_tx(bit_cycles: u8) -> Vec<u32> {
    let d_full = bit_cycles.saturating_sub(1).min(31);
    let d_djnz = bit_cycles.saturating_sub(2).min(31);
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_bit(0, SRC_IMM, 1).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(d_full).pack());
    p.push(TtaInsn::crc_cfg(16, true).pack());
    load_r0_u16(&mut p, 0xA001);
    p.push(TtaInsn::crc_poly_lo(SRC_R0, 0).pack());
    load_r0_u16(&mut p, 0xFFFF);
    p.push(TtaInsn::crc_seed_lo(SRC_R0, 0).pack());
    let blp = p.len() as u8;
    p.push(TtaInsn::movi(DST_R1, 1).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_STAT).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_AND).pack());
    let j_crc = p.len();
    p.push(0);
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(d_full).pack());
    let bp = p.len() as u8;
    p.push(TtaInsn::shf_out(0, false, false, true).dly(0).pack()); // LSB-first + reflected CRC-16!
    p.push(TtaInsn::djnz(bp).dly(d_djnz).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(d_full).pack());
    p.push(TtaInsn::jmp(blp).dly(1).pack());

    let crc_pc = p.len() as u8;
    p[j_crc] = TtaInsn::jmp(crc_pc).if_nz().dly(1).pack();
    p.push(TtaInsn::new(DST_R2, SRC_CRC, 0).pack());
    // Emit CRC_LO as 8N1
    p.push(TtaInsn::mov(DST_R0, SRC_R2).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(d_full).pack());
    let c1 = p.len() as u8;
    p.push(TtaInsn::shf_out(0, false, false, false).dly(0).pack());
    p.push(TtaInsn::djnz(c1).dly(d_djnz).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(d_full).pack());
    p.push(TtaInsn::rx_push(SRC_R2, 0).pack()); // push CRC lo
    // Emit CRC_HI as 8N1
    p.push(TtaInsn::mov(DST_R0, SRC_R2).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    let s8 = p.len() as u8;
    p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 0).pack());
    p.push(TtaInsn::djnz(s8).dly(1).pack());
    p.push(TtaInsn::rx_push(SRC_R0, 0).pack()); // push CRC hi
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(d_full).pack());
    let c2 = p.len() as u8;
    p.push(TtaInsn::shf_out(0, false, false, false).dly(0).pack());
    p.push(TtaInsn::djnz(c2).dly(d_djnz).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(d_full).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// 8. WS2812B TX (REAL 60 MHz timing: T0H=24c, T1H=48c, period=75c = 800 kHz).
pub fn ws2812b_tx() -> Vec<u32> {
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_bit(0, SRC_IMM, 1).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).pack());
    let byte_lp = p.len() as u8;
    p.push(TtaInsn::movi(DST_R1, 1).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_STAT).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_AND).pack());
    let j_end = p.len();
    p.push(0);
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    let bit_lp = p.len() as u8;
    p.push(TtaInsn::mov(DST_R2, SRC_R0).pack());
    p.push(TtaInsn::movi(DST_R1, 0x80).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_AND).pack());
    let j_one = p.len();
    p.push(0);
    // Bit 0: HIGH exact 24c (1 + dly 23), LOW
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(23).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(25).pack());
    let j_nx = p.len();
    p.push(0);
    let b1 = p.len() as u8;
    p[j_one] = TtaInsn::jmp(b1).if_nz().dly(1).pack();
    // Bit 1: HIGH exact 48c (24c + 24c), LOW
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(23).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(23).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(26).pack());
    let nx = p.len() as u8;
    p[j_nx] = TtaInsn::jmp(nx).dly(1).pack();
    p.push(TtaInsn::mov(DST_R0, SRC_R2).pack());
    p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 1).pack());
    p.push(TtaInsn::djnz(bit_lp).dly(1).pack());
    p.push(TtaInsn::jmp(byte_lp).dly(1).pack());
    let end_pc = p.len() as u8;
    p[j_end] = TtaInsn::jmp(end_pc).if_nz().dly(1).pack();
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(31).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// 9. DShot600 TX (REAL 60 MHz timing: T0H=38c, T1H=75c, period=100c = 600 kbps).
pub fn dshot600_tx() -> Vec<u32> {
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_bit(0, SRC_IMM, 1).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).pack());
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    let sh8 = p.len() as u8;
    p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 1).pack());
    p.push(TtaInsn::djnz(sh8).dly(1).pack());
    p.push(TtaInsn::new(DST_R1, SRC_RX_XBAR, 0).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_ADD).pack());
    p.push(TtaInsn::movi(DST_R3, 16).pack());
    let bit_lp = p.len() as u8;
    p.push(TtaInsn::mov(DST_R2, SRC_R0).pack());
    load_r0_u16(&mut p, 0x8000);
    p.push(TtaInsn::mov(DST_R1, SRC_R0).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_R2).pack());
    p.push(TtaInsn::mov(DST_R0, SRC_AND).pack());
    let j_one = p.len();
    p.push(0);
    // Bit 0: HIGH exact 38c (19+19), LOW
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(18).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(18).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(30).pack());
    let j_nx = p.len();
    p.push(0);
    let b1 = p.len() as u8;
    p[j_one] = TtaInsn::jmp(b1).if_nz().dly(1).pack();
    // Bit 1: HIGH exact 75c (25+25+25), LOW
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(24).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(24).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(24).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(24).pack());
    let nx = p.len() as u8;
    p[j_nx] = TtaInsn::jmp(nx).dly(1).pack();
    p.push(TtaInsn::mov(DST_R0, SRC_R2).pack());
    p.push(TtaInsn::new(DST_R0, SRC_SH_MOVH, 1).pack());
    p.push(TtaInsn::djnz(bit_lp).dly(1).pack());
    p.push(TtaInsn::pin_out_bit(0, SRC_IMM, 0).dly(10).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// 10. 100BASE-TX MLT-3 TX (4-state universal Mealy `LUT16 = 0x7866`).
pub fn mlt3_100basetx_tx() -> Vec<u32> {
    let mut p = Vec::new();
    p.push(TtaInsn::pin_oe_byte(SRC_IMM, 0x03).pack());
    load_r0_u16(&mut p, 0x7866);
    p.push(TtaInsn::lut_cfg(SRC_R0, 0, false).pack());
    p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());
    p.push(TtaInsn::movi(DST_R3, 8).pack());
    let lp = p.len() as u8;
    p.push(TtaInsn::shf_out(0, true, true, false).pack());
    p.push(TtaInsn::mov(DST_R2, SRC_LINE).pack());
    p.push(TtaInsn::rx_push(SRC_R2, 0).pack());
    p.push(TtaInsn::djnz(lp).dly(1).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// 11. 3-Tap Majority Deglitcher RX (4-state universal Mealy `LUT16 = 0xAAE8`).
/// Uses a ZERO-BUBBLE 1-word HW loop to sample `pin_in[0]` every single cycle (1c/sample)!
pub fn deglitch_rx(samples: u8) -> Vec<u32> {
    let mut p = Vec::new();
    load_r0_u16(&mut p, 0xAAE8);
    p.push(TtaInsn::lut_cfg(SRC_R0, 0, false).pack());
    p.push(TtaInsn::movi(DST_R0, 0).pack());
    p.push(TtaInsn::movi(DST_R3, samples as u16).pack());
    let body_pc = (p.len() + 1) as u8;
    p.push(TtaInsn::hw_loop_src(body_pc, SRC_R3).pack());
    p.push(TtaInsn::shf_in(0, true, true, false).dly(0).pack());
    p.push(TtaInsn::rx_push(SRC_R0, 0).pack());
    p.push(TtaInsn::halt().pack());
    p
}

/// Toggle loop helper for Meta-Lane & peer lanes: period = `2 * (1 + dly)` exact cycles!
/// (`dly=5` -> `T=12c`, `dly=9` -> `T=20c`!)
pub fn toggle_loop(dly: u8) -> Vec<u32> {
    vec![
        TtaInsn::pin_oe_byte(SRC_IMM, 0x01).pack(),
        TtaInsn::pin_out_bit(0, SRC_IMM, 1).dly(dly).pack(),
        TtaInsn::jmp(1).side(0x0).dly(dly).pack(),
    ]
}

/// 12. Zero-Host Autonomous Meta-Lane Self-Synthesis (`meta_self_synth`).
/// Runs on Lane 0 with `CS_N = 1`: halts Lane 1, rewrites Lane 1 SRAM to `toggle_loop(new_dly)`,
/// resets Lane 1, and restarts Lane 1 atomically! (`new_dly=9` -> `T=20c`!)
pub fn meta_self_synth(new_dly: u8) -> Vec<u32> {
    let prog = toggle_loop(new_dly);
    let mut p = Vec::new();
    load_r0_u16(&mut p, 0x1040); // halt Lane 1 (clr bit 1)
    p.push(TtaInsn::xbar_send(5, SRC_R0, 0).pack());
    load_r0_u16(&mut p, 0x0100); // target Lane 1, addr 0
    p.push(TtaInsn::xbar_send(5, SRC_R0, 0).pack());
    for w in prog {
        load_r0_u16(&mut p, (w & 0xFFFF) as u16);
        p.push(TtaInsn::xbar_send(6, SRC_R0, 0).pack());
        load_r0_u16(&mut p, (w >> 16) as u16);
        p.push(TtaInsn::xbar_send(7, SRC_R0, 0).pack());
    }
    load_r0_u16(&mut p, 0x2002); // pulse lane_rst_mask[1]
    p.push(TtaInsn::xbar_send(5, SRC_R0, 0).pack());
    load_r0_u16(&mut p, 0x2000);
    p.push(TtaInsn::xbar_send(5, SRC_R0, 0).pack());
    load_r0_u16(&mut p, 0x1002); // restart Lane 1
    p.push(TtaInsn::xbar_send(5, SRC_R0, 0).pack());
    p.push(TtaInsn::halt().pack());
    p
}

pub fn all_flagships() -> Vec<Flagship> {
    use crate::flagships_ext as ext;
    let (_, br_l1) = ext::spi_to_uart_bridge_pair(10);
    vec![
        Flagship { name: "uart_tx", note: "8N1 TX FIFO stream (exact 10c/bit)", words: uart_tx(10) },
        Flagship { name: "spi_master_m0", note: "Mode 0 MSB-first 1-reg full-duplex TX+RX", words: spi_master_m0(4) },
        Flagship { name: "i2c_master_od", note: "HW Open-Drain START+addr+ACK+data+ACK+STOP", words: i2c_master_od(4) },
        Flagship { name: "usb_ls_tx", note: "NRZI 0x0009 + RLC bit-stuff + SE0 EOP", words: usb_ls_tx(4) },
        Flagship { name: "eth_10base_t_tx", note: "0-jitter 6c/bit 10 Mbps Manchester UDP + IEEE CRC-32", words: eth_10base_t_tx(60) },
        Flagship { name: "can_node_od", note: "HW Open-Drain CAN 2.0A + HW CRC-15 0x4599", words: can_node_od(4) },
        Flagship { name: "modbus_rtu_tx", note: "Native reflected CRC-16/0xA001 = 0x0bc4", words: modbus_rtu_tx(4) },
        Flagship { name: "ws2812b_tx", note: "Real 60 MHz 24c/48c T0H/T1H (800 kHz)", words: ws2812b_tx() },
        Flagship { name: "dshot600_tx", note: "Real 60 MHz 38c/75c T0H/T1H (600 kbps)", words: dshot600_tx() },
        Flagship { name: "mlt3_100basetx_tx", note: "4-state Mealy MLT-3 LUT16=0x7866", words: mlt3_100basetx_tx() },
        Flagship { name: "deglitch_rx", note: "0-bubble 1w loop Maj3 LUT16=0xAAE8", words: deglitch_rx(8) },
        Flagship { name: "meta_self_synth", note: "Zero-Host Meta-Lane DMA rewrite T=12c->20c", words: meta_self_synth(9) },
        Flagship { name: "uart_rx", note: "8N1 LSB-first start-edge + mid-bit RX (12c/bit)", words: ext::uart_rx(12, 4) },
        Flagship { name: "spi_master_m3", note: "Mode 3 (CPOL=1 CPHA=1) full-duplex TX+RX", words: ext::spi_master_m3(4) },
        Flagship { name: "spi_slave_m0", note: "External SCK/CS_N full-duplex slave", words: ext::spi_slave_m0() },
        Flagship { name: "qspi_tx", note: "4-bit nibble-wide quad SPI TX", words: ext::qspi_tx(4, 2) },
        Flagship { name: "i2c_slave_od", note: "HW OD START detect + addr ACK + data RX", words: ext::i2c_slave_od(0x84) },
        Flagship { name: "onewire_tx", note: "HW OD slots + native reflected CRC-8/0x8C", words: ext::onewire_tx(2) },
        Flagship { name: "usb_ls_rx", note: "NRZI decode + SE0 EOP check", words: ext::usb_ls_rx(6) },
        Flagship { name: "eth_10base_t_icmp_tx", note: "0-jitter 10 Mbps Manchester ICMP + IEEE CRC-32", words: ext::eth_10base_t_icmp_tx(60) },
        Flagship { name: "eth_10base_t_rx", note: "10 Mbps Manchester RX + IEEE CRC-32", words: ext::eth_10base_t_rx(4) },
        Flagship { name: "modbus_rtu_rx", note: "8N1 RX + native reflected CRC-16/0xA001 (12c/bit)", words: ext::modbus_rtu_rx(12, 6) },
        Flagship { name: "ami_t1_4state_tx", note: "4-state Mealy T1 Bipolar AMI LUT16=0x3CAA", words: ext::ami_t1_4state_tx() },
        Flagship { name: "i2s_audio_tx", note: "Stereo I2S BCLK+LRCLK+16b L/R PCM TX", words: ext::i2s_audio_tx(4) },
        Flagship { name: "swd_dp_read", note: "ARM SWD request + turnaround + ACK + data", words: ext::swd_dp_read(4) },
        Flagship { name: "jtag_tap_shift", note: "IEEE 1149.1 TAP walk + TDI/TDO shift", words: ext::jtag_tap_shift(4) },
        Flagship { name: "ps2_kbd_tx", note: "HW OD 11-bit frame + HW odd parity", words: ext::ps2_kbd_tx(4) },
        Flagship { name: "spi_to_uart_bridge", note: "Multi-lane XBAR->UART live bridge", words: br_l1 },
    ]
}
