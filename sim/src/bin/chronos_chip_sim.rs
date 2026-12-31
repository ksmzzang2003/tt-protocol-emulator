use chronos_asm::assemble;
use isa_spec::*;
use std::time::Instant;

#[repr(C)]
#[derive(Clone, Copy, Debug)]
struct ChipOut {
    uo_out: u8,
    uio_out: u8,
    uio_oe: u8,
}

enum ChipHandle {}

unsafe extern "C" {
    fn chip_new() -> *mut ChipHandle;
    fn chip_free(h: *mut ChipHandle);
    fn chip_reset(h: *mut ChipHandle, cycles: u32);
    fn chip_step(h: *mut ChipHandle, ui_in: u8, uio_in: u8) -> ChipOut;
    fn chip_bench_cycles(h: *mut ChipHandle, cycles: u64) -> u64;
}

/// Bit-banged SPI Mode 0 Master BFM driving real `tt_um_chronos` physical pins.
/// ui_in[0]=CS_N, ui_in[1]=SCK, ui_in[2]=MOSI | uo_out[0]=MISO, uo_out[1]=IRQ_N.
struct HostSpiBfm {
    h: *mut ChipHandle,
    uio_in: u8,
    half_div: usize,
    total_cycles: u64,
    od_violations: u64,
    last_out: ChipOut,
}

impl HostSpiBfm {
    fn new(half_div: usize) -> Self {
        let h = unsafe { chip_new() };
        unsafe { chip_reset(h, 6) };
        Self {
            h,
            uio_in: 0,
            half_div,
            total_cycles: 0,
            od_violations: 0,
            last_out: ChipOut { uo_out: 0, uio_out: 0, uio_oe: 0 },
        }
    }

    fn tick(&mut self, ui_in: u8) -> ChipOut {
        let o = unsafe { chip_step(self.h, ui_in, self.uio_in) };
        self.total_cycles += 1;
        self.last_out = o;
        o
    }

    fn cs_low(&mut self) {
        for _ in 0..self.half_div {
            self.tick(0x00);
        }
    }

    fn cs_high(&mut self) {
        for _ in 0..self.half_div {
            self.tick(0x01);
        }
    }

    /// Transfer 1 byte MSB-first (Mode 0: sample MISO on rising SCK edge).
    fn xfer_byte(&mut self, tx: u8) -> u8 {
        let mut rx = 0u8;
        for b in (0..8).rev() {
            let mosi = ((tx >> b) & 1) << 2;
            // SCK low
            for _ in 0..self.half_div {
                self.tick(mosi);
            }
            // SCK high (sample MISO after 2-FF sync settles cleanly)
            let mut o = ChipOut { uo_out: 0, uio_out: 0, uio_oe: 0 };
            for _ in 0..self.half_div {
                o = self.tick(mosi | 0x02);
            }
            rx = (rx << 1) | (o.uo_out & 1);
        }
        rx
    }

    fn write_sram(&mut self, lane: u8, start_addr: u8, words: &[u32]) {
        self.cs_low();
        self.xfer_byte(HOST_CMD_WRITE_SRAM);
        self.xfer_byte(lane);
        self.xfer_byte(start_addr);
        for &w in words {
            for s in 0..4 {
                self.xfer_byte(((w >> (s * 8)) & 0xFF) as u8);
            }
        }
        self.cs_high();
    }

    fn read_sram(&mut self, lane: u8, start_addr: u8, count: usize) -> Vec<u32> {
        let mut out = Vec::with_capacity(count);
        self.cs_low();
        self.xfer_byte(HOST_CMD_READ_SRAM);
        self.xfer_byte(lane);
        self.xfer_byte(start_addr);
        for _ in 0..count {
            let b0 = self.xfer_byte(0);
            let b1 = self.xfer_byte(0);
            let b2 = self.xfer_byte(0);
            let b3 = self.xfer_byte(0);
            out.push((b0 as u32) | ((b1 as u32) << 8) | ((b2 as u32) << 16) | ((b3 as u32) << 24));
        }
        self.cs_high();
        out
    }

    fn write_csr(&mut self, addr: u8, val: u8) {
        self.cs_low();
        self.xfer_byte(HOST_CMD_WRITE_CSR);
        self.xfer_byte(addr);
        self.xfer_byte(val);
        self.cs_high();
    }

    fn read_csr(&mut self, addr: u8) -> u8 {
        self.cs_low();
        self.xfer_byte(HOST_CMD_READ_CSR);
        self.xfer_byte(addr);
        let v = self.xfer_byte(0);
        self.cs_high();
        v
    }

    fn push_tx_fifo(&mut self, lane: u8, bytes: &[u8]) {
        self.cs_low();
        self.xfer_byte(HOST_CMD_PUSH_TX_FIFO);
        self.xfer_byte(lane);
        for &b in bytes {
            self.xfer_byte(b);
        }
        self.cs_high();
    }

    fn pop_rx_fifo(&mut self, lane: u8) -> u8 {
        self.cs_low();
        self.xfer_byte(HOST_CMD_POP_RX_FIFO);
        self.xfer_byte(lane);
        let b = self.xfer_byte(0);
        self.cs_high();
        b
    }

    fn status_poll(&mut self) -> u8 {
        self.cs_low();
        self.xfer_byte(HOST_CMD_STATUS_POLL);
        let st = self.xfer_byte(0);
        self.cs_high();
        st
    }
}

impl Drop for HostSpiBfm {
    fn drop(&mut self) {
        unsafe { chip_free(self.h) };
    }
}

fn main() {
    let mut bfm = HostSpiBfm::new(6); // SCK = clk / 12 (plenty of sync margin)

    // Test 1: Burst SRAM write & readback across ALL 5 real foundry 256x32 SRAM macros
    for lane in 0u8..5 {
        let pattern: Vec<u32> = (0..8u32)
            .map(|i| 0xA500_0000 ^ ((lane as u32) << 16) ^ (i * 0x0103))
            .collect();
        bfm.write_sram(lane, 0, &pattern);
        let got = bfm.read_sram(lane, 0, pattern.len());
        assert_eq!(got, pattern, "SRAM readback mismatch on lane {lane}");
    }
    println!("OK [chip test 1] 5x foundry 256x32 SRAM burst write/readback verified!");

    // Test 2: CSR read/write sanity
    bfm.write_csr(CSR_LANE_RESET_MASK, 0x1F);
    assert_eq!(bfm.read_csr(CSR_LANE_RESET_MASK), 0x1F);
    bfm.write_csr(CSR_LANE_RESET_MASK, 0x00);
    assert_eq!(bfm.read_csr(CSR_LANE_RESET_MASK), 0x00);
    println!("OK [chip test 2] CSR bank read/write verified!");

    // Test 3: Full 5-lane concurrent execution via real physical pins + Host SPI
    let p_lane0 = assemble(
        r#"
        movl r0, 0x3C
        xbar_send 1, r0
        evt_trig 0x01
        pin_set 1
        halt
    "#,
    )
    .unwrap();
    let p_lane1 = assemble(
        r#"
        wait_evt 0x01
        xbar_recv r2
        push_rs r2
        evt_clr 0x01
        halt
    "#,
    )
    .unwrap();
    let p_lane2 = assemble(
        r#"
        movl r0, 0xB7
        movh r0, 0x1D
        crc_poly_lo r0
        movl r0, 0xC1
        movh r0, 0x04
        crc_poly_hi r0
        movl r0, 0x55
        mov  osr, r0
        movl r1, 8
        loop_set r1, e_end
        shift_out_lut_crc 1, 0 side 0x1 [2]
    e_end:
        nop side 0x2 [2]
        halt
    "#,
    )
    .unwrap();
    let p_lane3 = assemble(
        r#"
        cfg_od 0x03
        pin_set_bit 0, 1
        pin_set_bit 1, 1
        pin_set_bit 0, 0
        halt
    "#,
    )
    .unwrap();
    let p_lane4 = assemble(
        r#"
        pull
        mov r0, osr
        addi r0, 1
        push_rs r0
        halt
    "#,
    )
    .unwrap();

    bfm.write_sram(0, 0, &p_lane0.words);
    bfm.write_sram(1, 0, &p_lane1.words);
    bfm.write_sram(2, 0, &p_lane2.words);
    bfm.write_sram(3, 0, &p_lane3.words);
    bfm.write_sram(4, 0, &p_lane4.words);

    bfm.push_tx_fifo(4, &[0x41]);

    // Atomically start ALL 5 lanes!
    bfm.write_csr(CSR_LANE_RUN_MASK, 0x1F);

    let mut seen_uo_toggle = false;
    for _ in 0..400 {
        let o = bfm.tick(0x01);
        // Lane 3 pins 0..1 map to uio[7:6] — strictly open-drain!
        let od_bits = (o.uio_out >> 6) & (o.uio_oe >> 6);
        if od_bits != 0 {
            bfm.od_violations += 1;
        }
        if (o.uo_out & 0xFC) != 0 {
            seen_uo_toggle = true;
        }
    }
    assert_eq!(bfm.od_violations, 0, "open-drain violation on uio[7:6]!");
    assert!(seen_uo_toggle, "expected physical uo_out lane pin activity");

    let st = bfm.status_poll();
    assert_eq!((st >> 2) & 0x1F, 0x1F, "expected all 5 lanes halted, status=0x{st:02x}");

    let l1_byte = bfm.pop_rx_fifo(1);
    let l4_byte = bfm.pop_rx_fifo(4);
    assert_eq!(l1_byte, 0x3C, "lane0->xbar->lane1 mismatch: got 0x{l1_byte:02x}");
    assert_eq!(l4_byte, 0x42, "lane4 FIFO add1 mismatch: got 0x{l4_byte:02x}");
    println!("OK [chip test 3] 5-lane concurrent execution + xbar + FIFO DMA + OD safety verified!");

    // Test 5: Zero-Host Autonomous On-Chip Meta-Lane Self-Synthesis & Live Hot-Swap!
    // Lane 0 runs `meta_self_synth` (measures ui_in[3], dynamically writes 3-word program
    // to Lane 1 SRAM via XBAR dst=5/6/7, atomically restarts Lane 1 with CS_N=1 forever!).
    // Peer Lanes 2 & 3 run periodic oscillators — verify 0-cycle jitter throughout!
    let mut bfm5 = HostSpiBfm::new(4);
    let p_meta = assemble(include_str!("../../../firmware/meta_self_synth.asm")).unwrap();
    // Lane 2 osc: pin_set 1 [4] (5c high), pin_set 0 [4] (5c) + jmp 0 (1c) = 6c low
    let p_osc2 = assemble("pin_set 1 [4]\npin_set 0 [4]\njmp 0\n").unwrap();
    // Lane 3 osc: pin_set 1 [6] (7c high), pin_set 0 [6] (7c) + jmp 0 (1c) = 8c low
    let p_osc3 = assemble("pin_set 1 [6]\npin_set 0 [6]\njmp 0\n").unwrap();
    bfm5.write_sram(0, 0, &p_meta.words);
    bfm5.write_sram(2, 0, &p_osc2.words);
    bfm5.write_sram(3, 0, &p_osc3.words);
    // Start Lanes 0, 2, 3 (Lane 1 stays completely blank & halted!)
    bfm5.write_csr(CSR_LANE_RUN_MASK, 0x0D);

    let measure_runs = |trace: &[u8]| -> Vec<(u8, usize)> {
        let mut r: Vec<(u8, usize)> = Vec::new();
        for &b in trace {
            if let Some(last) = r.last_mut() {
                if last.0 == b { last.1 += 1; continue; }
            }
            r.push((b, 1));
        }
        r
    };

    // Keep Host SPI CS_N = 1 (ui_in[0] = 1, SCK=0, MOSI=0) for ENTIRE test!
    let mut l1_a = Vec::new();
    let mut l2_tr = Vec::new();
    let mut l3_tr = Vec::new();
    for c in 0..320usize {
        let ext_bit = if (c % 12) < 6 { 1u8 } else { 0u8 };
        let o = bfm5.tick(0x01 | (ext_bit << 3));
        l1_a.push((o.uo_out >> 3) & 1);
        l2_tr.push((o.uo_out >> 4) & 1);
        l3_tr.push((o.uo_out >> 5) & 1);
    }
    let runs1_a = measure_runs(&l1_a);
    let has_6_6 = runs1_a.windows(4).any(|w| w[0].0 == 1 && w[0].1 == 6 && w[1].0 == 0 && w[1].1 == 6 && w[2].0 == 1 && w[2].1 == 6 && w[3].0 == 0 && w[3].1 == 6);
    assert!(has_6_6, "Meta-Lane Phase A (T=12c) did not emit exact 6c/6c on Lane 1: {runs1_a:?}");

    // Phase B: Switch external stimulus to T=20c (10c high, 10c low) with ZERO SPI activity!
    let mut l1_b = Vec::new();
    for c in 0..400usize {
        let ext_bit = if (c % 20) < 10 { 1u8 } else { 0u8 };
        let o = bfm5.tick(0x01 | (ext_bit << 3));
        l1_b.push((o.uo_out >> 3) & 1);
        l2_tr.push((o.uo_out >> 4) & 1);
        l3_tr.push((o.uo_out >> 5) & 1);
    }
    let runs1_b = measure_runs(&l1_b);
    let has_10_10 = runs1_b.windows(4).any(|w| w[0].0 == 1 && w[0].1 == 10 && w[1].0 == 0 && w[1].1 == 10 && w[2].0 == 1 && w[2].1 == 10 && w[3].0 == 0 && w[3].1 == 10);
    assert!(has_10_10, "Meta-Lane Phase B (T=20c) did not hot-swap Lane 1 to exact 10c/10c: {runs1_b:?}");

    // Assert 0-cycle jitter on BOTH peer Lanes 2 (5c H / 6c L) & 3 (7c H / 8c L) across entire run!
    let r2 = measure_runs(&l2_tr);
    let r3 = measure_runs(&l3_tr);
    for &(v, w) in r2.iter().skip(2).take(r2.len().saturating_sub(3)) {
        let exp = if v == 1 { 5 } else { 6 };
        assert_eq!(w, exp, "Peer Lane 2 jitter during Meta-Lane hot-swap! got {w}c exp {exp}c (val={v})");
    }
    for &(v, w) in r3.iter().skip(2).take(r3.len().saturating_sub(3)) {
        let exp = if v == 1 { 7 } else { 8 };
        assert_eq!(w, exp, "Peer Lane 3 jitter during Meta-Lane hot-swap! got {w}c exp {exp}c (val={v})");
    }
    println!("OK [chip test 5] Zero-Host Autonomous Meta-Lane Self-Synthesis (T=12c->20c, CS_N=1, Lane 2/3 jitter=0c)!");

    // Test 4: Full-chip 5-lane Verilator throughput benchmark
    const BENCH_CYC: u64 = 500_000;
    let t0 = Instant::now();
    let sink = unsafe { chip_bench_cycles(bfm.h, BENCH_CYC) };
    let dt = t0.elapsed().as_secs_f64();
    println!(
        "OK [chip bench] {BENCH_CYC} full 5-lane cycles in {:.3}s = {:.2} Mcycles/s (sink=0x{sink:02x})",
        dt,
        (BENCH_CYC as f64) / dt / 1e6
    );
}
