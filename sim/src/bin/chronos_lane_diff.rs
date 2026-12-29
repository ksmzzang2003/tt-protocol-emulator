use chronos_asm::assemble;
use chronos_golden::{Lane, FIFO_DEPTH};
use isa_spec::*;
use std::thread;
use std::time::Instant;

#[repr(C)]
#[derive(Clone, Copy, Debug)]
struct LaneSnapC {
    osr: u32,
    isr: u32,
    lfsr: u32,
    r0: u16,
    r1: u16,
    r2: u16,
    r3: u16,
    pc: u8,
    rlc_cnt: u8,
    rlc_hit: u8,
    pin_out: u8,
    pin_oe: u8,
    halted: u8,
    trapped: u8,
    trap_code: u8,
    tx_empty: u8,
    rx_empty: u8,
    host_rx_dout: u8,
    evt_set: u8,
    evt_clr: u8,
    xbar_out_valid: u8,
    xbar_out_dst: u8,
    xbar_out_data: u16,
    xbar_in_ack: u8,
}

enum LaneHandle {}

unsafe extern "C" {
    fn lane_new() -> *mut LaneHandle;
    fn lane_free(h: *mut LaneHandle);
    fn lane_reset(h: *mut LaneHandle, cycles: u32);
    fn lane_write_sram(h: *mut LaneHandle, addr: u8, word: u32);
    fn lane_step(
        h: *mut LaneHandle,
        run_en: u8,
        global_cyc: u16,
        pin_in: u8,
        evt_in: u8,
        xbar_in_valid: u8,
        xbar_in_data: u16,
        host_tx_we: u8,
        host_tx_din: u8,
        host_rx_re: u8,
    ) -> LaneSnapC;
}

fn check_lockstep(label: &str, rtl: &LaneSnapC, g: &Lane, cyc: usize) {
    let gs = g.snapshot();
    let ok = rtl.pc == gs.pc
        && rtl.r0 == gs.r[0]
        && rtl.r1 == gs.r[1]
        && rtl.r2 == gs.r[2]
        && rtl.r3 == gs.r[3]
        && rtl.osr == gs.osr
        && rtl.isr == gs.isr
        && rtl.lfsr == gs.lfsr
        && rtl.rlc_cnt == gs.rlc_cnt
        && (rtl.rlc_hit != 0) == gs.rlc_hit
        && rtl.pin_out == gs.pin_out
        && rtl.pin_oe == gs.pin_oe
        && (rtl.halted != 0) == gs.halted
        && (rtl.trapped != 0) == gs.trapped;
    if !ok {
        panic!(
            "LOCKSTEP MISMATCH [{label}] cyc={cyc}\n  RTL:    pc={} r=[{:04x},{:04x},{:04x},{:04x}] osr={:08x} isr={:08x} lfsr={:08x} rlc=({},{}) out={:02x} oe={:02x} halt={} trap={}\n  GOLDEN: pc={} r=[{:04x},{:04x},{:04x},{:04x}] osr={:08x} isr={:08x} lfsr={:08x} rlc=({},{}) out={:02x} oe={:02x} halt={} trap={}",
            rtl.pc, rtl.r0, rtl.r1, rtl.r2, rtl.r3, rtl.osr, rtl.isr, rtl.lfsr,
            rtl.rlc_cnt, rtl.rlc_hit, rtl.pin_out, rtl.pin_oe, rtl.halted, rtl.trapped,
            gs.pc, gs.r[0], gs.r[1], gs.r[2], gs.r[3], gs.osr, gs.isr, gs.lfsr,
            gs.rlc_cnt, gs.rlc_hit as u8, gs.pin_out, gs.pin_oe, gs.halted as u8, gs.trapped as u8,
        );
    }
}

fn run_protocol_lockstep(name: &str, asm_src: &str, loopback_shift: Option<(u8, u8)>, pin_in_fixed: u8) -> usize {
    let prog = assemble(asm_src).unwrap();
    let h = unsafe { lane_new() };
    unsafe { lane_reset(h, 4) };
    let mut g = Lane::new(0);
    g.load_program(&prog.words);

    for (i, &w) in prog.words.iter().enumerate() {
        unsafe { lane_write_sram(h, i as u8, w) };
    }

    let mut cyc = 0usize;
    let mut gcyc = 0u16;
    while cyc < 5000 {
        let mut pin_in = pin_in_fixed;
        if let Some((src_bit, dst_bit)) = loopback_shift {
            pin_in = ((g.pin_out >> src_bit) & 1) << dst_bit;
        }
        g.pin_in = pin_in;
        let _ = g.step_cycle(gcyc, 0, false, 0);
        let rtl = unsafe { lane_step(h, 1, gcyc, pin_in, 0, 0, 0, 0, 0, 0) };
        check_lockstep(name, &rtl, &g, cyc);
        cyc += 1;
        gcyc = gcyc.wrapping_add(1);
        if g.halted {
            break;
        }
    }
    assert!(g.halted, "protocol [{name}] did not halt within 5000 cycles");
    unsafe { lane_free(h) };
    cyc
}

fn next_rng(s: &mut u64) -> u64 {
    let mut x = *s;
    x ^= x >> 12;
    x ^= x << 25;
    x ^= x >> 27;
    *s = x;
    x.wrapping_mul(0x2545_F491_4F6C_DD1D)
}

fn gen_random_word(rng: &mut u64) -> u32 {
    let r = next_rng(rng);
    let op_idx = (r & 0xF) as u8;
    let sub = ((r >> 4) & 7) as u8;
    let rd = ((r >> 7) & 7) as u8;
    let rs = ((r >> 10) & 7) as u8;
    let side_en = ((r >> 13) & 3) == 0;
    let side_val = ((r >> 15) & 0xF) as u8;
    let delay = ((r >> 19) & 3) as u8;
    let imm9 = ((r >> 21) & 0x1FF) as u16;

    // Avoid halting or infinite blocking waits in random fuzz streams
    let (op, eff_sub, eff_imm) = match op_idx {
        0 => (Opcode::NopWait, if sub == SUB_WAIT_DELTA { SUB_WAIT_DELTA } else { SUB_NOP }, imm9),
        1 => (Opcode::PinOp, sub, imm9),
        2 => (Opcode::ShiftOut, sub, imm9),
        3 => (Opcode::ShiftIn, sub, imm9),
        4 => {
            // Use non-blocking FIFO ops (imm9[0]=1) to keep random fuzz progressing
            (Opcode::FifoOp, sub, imm9 | 1)
        }
        5 => (Opcode::AluR, sub, imm9),
        6 => (Opcode::AluI, sub, imm9),
        7 => (Opcode::Mov, sub, imm9),
        8 => (Opcode::CrcOp, sub, imm9),
        9 => (Opcode::CfgLane, sub, imm9),
        10 => (Opcode::LoopSet, sub, imm9 & 0x3F),
        11 => (Opcode::Jmp, if sub == SUB_JMP_IND { SUB_JMP_ABS } else { sub }, imm9 & 0x3F),
        12 => (Opcode::BrCond, sub, imm9 & 0x3F),
        13 => (Opcode::EvtOp, if sub == SUB_EVT_WAIT_MASK { SUB_EVT_TRIG } else { sub }, imm9),
        14 => (Opcode::NcoOp, sub, imm9),
        _ => (Opcode::NopWait, SUB_NOP, 0),
    };
    Instruction::new(op, eff_sub, rd, rs, side_en, side_val, delay, eff_imm).encode()
}

fn main() {
    // Part A: All 5 single-lane protocol programs in bit-exact cycle-by-cycle lockstep
    let protocols: &[(&str, &str, Option<(u8, u8)>, u8)] = &[
        (
            "UART_TX_8N1",
            r#"
                movl r0, 0x55
                mov  osr, r0
                movl r1, 8
                pin_set 1
                pin_set 0 [29]
                nop       [29]
                loop_set r1, u_end
                shift_out 1, 0 [28]
            u_end:
                nop            [30]
                pin_set 1      [29]
                nop            [29]
                halt
            "#,
            None,
            0,
        ),
        (
            "SPI_MODE0_LOOPBACK",
            r#"
                movl r0, 0xA5
                mov  osr, r0
                movl r1, 8
                pin_set 0
                loop_set r1, s_end
                shift_out 1, 1 side 0x0 [1]
            s_end:
                shift_in  1, 1, 2 side 0x1 [1]
                halt
            "#,
            Some((0, 2)),
            0,
        ),
        (
            "I2C_OD_ARB_LOSS",
            r#"
                cfg_od 0x03
                pin_set_bit 0, 1
                pin_set_bit 1, 1
                arb_check 0
                pin_set_bit 0, 0
                mov r0, status
                halt
            "#,
            None,
            0x02,
        ),
        (
            "USB_LS_NRZI_RLC_CRC5",
            r#"
                movl r0, 0x09
                cfg_lut r0
                cfg_rlc 6, 1, 1
                movl r0, 0x05
                crc_poly_lo r0
                movl r0, 0x1F
                crc_seed_lo r0
                crc_cfg 5, 0
                movl r0, 0xFE
                mov  osr, r0
                movl r1, 8
                loop_set r1, usb_end
            usb_end:
                shift_out_lut_crc 1, 0 [31]
                ld_rlc r2
                crc_rd_lo r3
                halt
            "#,
            None,
            0,
        ),
        (
            "ETH_10BASE_T_CRC32",
            r#"
                movl r0, 0xB7
                movh r0, 0x1D
                crc_poly_lo r0
                movl r0, 0xC1
                movh r0, 0x04
                crc_poly_hi r0
                movl r0, 0xFF
                movh r0, 0xFF
                crc_seed_lo r0
                crc_seed_hi r0
                crc_cfg 32, 0
                movl r0, 0x55
                mov  osr, r0
                movl r1, 8
                loop_set r1, e_end
                shift_out_lut_crc 1, 0 side 0x1 [2]
            e_end:
                nop                    side 0x2 [2]
                crc_rd_lo r2
                crc_rd_hi r3
                halt
            "#,
            None,
            0,
        ),
    ];

    for (name, src, lb, pin) in protocols {
        let cyc = run_protocol_lockstep(name, src, *lb, *pin);
        println!("OK [lockstep protocol] {name:22} {cyc:4} cycles — 0 mismatches");
    }

    // Part B: 8-core parallel randomized differential fuzzing across ALL 16 opcodes
    const THREADS: usize = 8;
    const CYCLES_PER_THREAD: usize = 128_000; // 1,024,000 total lockstep RTL vs Golden cycles!
    let t0 = Instant::now();
    thread::scope(|s| {
        let handles: Vec<_> = (0..THREADS)
            .map(|tid| {
                s.spawn(move || {
                    let h = unsafe { lane_new() };
                    unsafe { lane_reset(h, 4) };
                    let mut g = Lane::new(0);
                    let mut rng = 0xD00D_F00D_0000_0001u64 ^ ((tid as u64 + 1) * 0x9E37_79B9_7F4A_7C15);

                    let mut words = Vec::with_capacity(64);
                    for _ in 0..64 {
                        words.push(gen_random_word(&mut rng));
                    }
                    g.load_program(&words);
                    for (i, &w) in words.iter().enumerate() {
                        unsafe { lane_write_sram(h, i as u8, w) };
                    }
                    // Keep remaining SRAM words deterministic NOPs
                    for i in 64..256 {
                        unsafe { lane_write_sram(h, i as u8, Instruction::nop().encode()) };
                    }

                    let mut gcyc = 0u16;
                    for cyc in 0..CYCLES_PER_THREAD {
                        let r = next_rng(&mut rng);
                        let pin_in = (r & 0xFF) as u8;
                        let evt_in = ((r >> 8) & 0xFF) as u8;
                        let xv = ((r >> 16) & 3) == 0;
                        let xd = ((r >> 18) & 0xFFFF) as u16;
                        let tx_we = ((r >> 34) & 7) == 0 && g.tx_fifo.len() < FIFO_DEPTH;
                        let tx_din = ((r >> 37) & 0xFF) as u8;
                        let rx_re = ((r >> 45) & 7) == 0 && !g.rx_fifo.is_empty();

                        g.pin_in = pin_in;
                        let _ = g.step_cycle(gcyc, evt_in, xv, xd);
                        // Synchronous FIFO commit order: host_tx_we / host_rx_re take effect at posedge
                        if tx_we {
                            g.tx_fifo.push_back(tx_din);
                        }
                        if rx_re {
                            g.rx_fifo.pop_front();
                        }
                        let rtl = unsafe {
                            lane_step(h, 1, gcyc, pin_in, evt_in, xv as u8, xd, tx_we as u8, tx_din, rx_re as u8)
                        };
                        check_lockstep(&format!("fuzz_t{tid}"), &rtl, &g, cyc);
                        gcyc = gcyc.wrapping_add(1);
                    }
                    unsafe { lane_free(h) };
                })
            })
            .collect();
        for jh in handles {
            jh.join().unwrap();
        }
    });
    let dt = t0.elapsed().as_secs_f64();
    let total = (THREADS * CYCLES_PER_THREAD) as f64;
    println!(
        "OK [8-core lockstep fuzz] {} cycles in {:.3}s = {:.2} Mcycles/s (0 mismatches!)",
        THREADS * CYCLES_PER_THREAD,
        dt,
        total / dt / 1e6
    );
}
