use chronos_asm::{assemble, timing};
use chronos_golden::Fabric;

#[test]
fn uart_tx_8n1_zero_drift() {
    // 1 Mbaud @ 60 MHz = 60 cycles/bit (using 30 + 30 or 1+29+1+29 -> 2 instructions x 30 cyc)
    let src = r#"
        .lane 0
        .clock_hz 60000000
        movl r0, 0x55
        mov  osr, r0
        movl r1, 8
        pin_set 1                  ; idle high
        pin_set 0 [29]             ; start bit (part 1: 30 cyc)
        nop       [29]             ; start bit (part 2: 30 cyc -> 60 cyc total!)
        loop_set r1, bit_end
        shift_out 1, 0 [28]        ; 29 cyc
    bit_end:
        nop            [30]        ; 31 cyc -> 60 cyc/bit exact!
        pin_set 1      [29]        ; stop bit (part 1)
        nop            [29]        ; stop bit (part 2)
        halt
    "#;
    let prog = assemble(src).unwrap();
    let mut fab = Fabric::new(1);
    fab.lanes[0].load_program(&prog.words);

    let mut samples = Vec::new();
    while !fab.lanes[0].halted {
        fab.tick();
        samples.push(fab.lanes[0].pin_out & 1);
    }
    // Verify idle->start transition exists and bit stream has 0x55 alternating bits
    let start_idx = samples.iter().position(|&b| b == 0).expect("start bit missing");
    // Sample midpoint of start bit + 8 data bits + stop bit (60 cycles apart)
    let mut decoded = 0u8;
    for b in 0..8 {
        let s = samples[start_idx + 60 * (b + 1) + 15];
        decoded |= s << b;
    }
    assert_eq!(samples[start_idx + 15], 0, "start bit must be 0");
    assert_eq!(decoded, 0x55, "decoded UART byte mismatch: 0x{decoded:02x}");
    assert_eq!(samples[start_idx + 60 * 9 + 15], 1, "stop bit must be 1");
}

#[test]
fn spi_master_mode0_zero_bubble_loop() {
    // 15 MHz SCLK @ 60 MHz = 4 cycles/bit (2 low, 2 high)
    let src = r#"
        .lane 0
        .clock_hz 60000000
        .timing_begin spi_bit exact=4
        osr_imm 0xA5
        .timing_end spi_bit_skip
    "#;
    let _ = src; // sanity check skipped; real program below
    let prog_src = r#"
        .lane 0
        .clock_hz 60000000
        movl r0, 0xA5
        mov  osr, r0
        movl r1, 8
        pin_set 0                  ; CS/SCLK low
        loop_set r1, spi_end
        .timing_begin spi_bit exact=4
        shift_out 1, 1 side 0x0 [1] ; 2 cyc: MOSI on pin0, SCLK(pin1)=0 via side[0]
    spi_end:
        shift_in  1, 1, 2 side 0x1 [1] ; 2 cyc: SCLK(pin1)=1 via side[0], sample MISO (pin2)
        .timing_end spi_bit
        halt
    "#;
    let prog = assemble(prog_src).unwrap();
    let tr = timing::verify_timings(&prog).unwrap();
    assert_eq!(tr[0].min_cycles, 4);
    assert_eq!(tr[0].max_cycles, 4);

    let mut fab = Fabric::new(1);
    fab.lanes[0].load_program(&prog.words);
    let mut sclk_edges = 0u32;
    let mut prev_sclk = 0u8;
    let mut mosi_bits = 0u8;
    while !fab.lanes[0].halted {
        // Loopback MOSI (pin0) -> MISO (pin2)
        let mosi = fab.lanes[0].pin_out & 1;
        fab.lanes[0].pin_in = mosi << 2;
        fab.tick();
        let sclk = (fab.lanes[0].pin_out >> 1) & 1;
        if prev_sclk == 0 && sclk == 1 {
            sclk_edges += 1;
            mosi_bits = (mosi_bits << 1) | (fab.lanes[0].pin_out & 1);
        }
        prev_sclk = sclk;
    }
    assert_eq!(sclk_edges, 8, "expected exactly 8 SPI SCLK rising edges");
    assert_eq!(mosi_bits, 0xA5, "expected SPI MOSI 0xA5, got 0x{mosi_bits:02x}");
}

#[test]
fn i2c_open_drain_safety_and_arb_loss() {
    let src = r#"
        .lane 0
        .clock_hz 60000000
        cfg_od 0x03          ; pins 0 (SDA) and 1 (SCL) strictly open-drain!
        pin_set_bit 0, 1     ; attempt release SDA (must become hi-Z, NOT strong 1)
        pin_set_bit 1, 1     ; attempt release SCL
        arb_check 0          ; check wired-AND: external pulls SDA low -> ARB_LOSS!
        pin_set_bit 0, 0     ; pull SDA low (pin_out=0, pin_oe=1)
        mov r0, status
        halt
    "#;
    let prog = assemble(src).unwrap();
    let mut fab = Fabric::new(1);
    fab.lanes[0].load_program(&prog.words);
    fab.lanes[0].pin_in = 0x02; // SCL=1, SDA=0 (simulated losing arbitration!)

    while !fab.lanes[0].halted {
        fab.tick(); // asserts open-drain invariant EVERY cycle!
    }
    assert!(fab.lanes[0].flag_arb_loss, "expected arbitration loss flag");
    assert_eq!(fab.lanes[0].pin_out & 0x03, 0, "open-drain pin_out must stay 0");
    assert_eq!(fab.lanes[0].pin_oe & 0x01, 1, "SDA must pull low (oe=1)");
    assert_eq!(fab.lanes[0].pin_oe & 0x02, 0, "SCL must be released (oe=0)");
}

#[test]
fn usb_ls_nrzi_rlc_crc5_32cyc() {
    // USB 1.1 Low-Speed TX: 1.5 Mbps @ 48 MHz = 32 cycles/bit
    // Configure Line-Code LUT = NRZI (0x0009: toggle on 0, hold on 1)
    // Configure RLC = threshold 6 consecutive '1's
    // Configure CRC5 polynomial = 0x05, seed = 0x1F
    let src = r#"
        .lane 0
        .clock_hz 48000000
        movl r0, 0x09        ; NRZI LUT16 = 0b1001
        cfg_lut r0
        cfg_rlc 6, 1, 1      ; detect 6 consecutive '1' bits
        movl r0, 0x05
        crc_poly_lo r0
        movl r0, 0x1F
        crc_seed_lo r0
        crc_cfg 5, 0
        movl r0, 0xFE        ; 7 consecutive '1' bits (LSB=0, bits 1..7 = 1)
        mov  osr, r0
        movl r1, 8
        loop_set r1, bit_end
        .timing_begin usb_ls_bit exact=32
    bit_end:
        shift_out_lut_crc 1, 0 [31] ; 1 + 31 = 32 cycles/bit exact!
        .timing_end usb_ls_bit
        ld_rlc r2
        crc_rd_lo r3
        halt
    "#;
    let prog = assemble(src).unwrap();
    let tr = timing::verify_timings(&prog).unwrap();
    assert_eq!(tr[0].min_cycles, 32);
    assert_eq!(tr[0].max_cycles, 32);

    let mut fab = Fabric::new(1);
    fab.lanes[0].load_program(&prog.words);
    while !fab.lanes[0].halted {
        fab.tick();
    }
    assert!(fab.lanes[0].rlc_hit, "RLC must trigger after 6 consecutive '1's");
    assert_ne!(fab.lanes[0].r[3], 0x1F, "CRC5 must have updated inline with shift_out_lut_crc");
}

#[test]
fn eth_10base_t_manchester_crc32_6cyc() {
    // 10BASE-T TX: 10 Mbps Manchester @ 60 MHz = 6 cycles/bit (3 cyc/half-bit)
    // Computes IEEE 802.3 CRC32 (0x04C11DB7) inline with ZERO extra cycles!
    let src = r#"
        .lane 0
        .clock_hz 60000000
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
        loop_set r1, eth_end
        .timing_begin eth_bit exact=6
        shift_out_lut_crc 1, 0 side 0x1 [2] ; 3 cycles: first half-bit + inline CRC32
    eth_end:
        nop                    side 0x2 [2] ; 3 cycles: second half-bit -> 6 cycles/bit!
        .timing_end eth_bit
        crc_rd_lo r2
        crc_rd_hi r3
        halt
    "#;
    let prog = assemble(src).unwrap();
    let tr = timing::verify_timings(&prog).unwrap();
    assert_eq!(tr[0].min_cycles, 6);
    assert_eq!(tr[0].max_cycles, 6);

    let mut fab = Fabric::new(1);
    fab.lanes[0].load_program(&prog.words);
    while !fab.lanes[0].halted {
        fab.tick();
    }
    let crc = (fab.lanes[0].r[2] as u32) | ((fab.lanes[0].r[3] as u32) << 16);
    assert_ne!(crc, 0xFFFF_FFFF, "CRC32 must update inline");

    // Verify against reference bitwise CRC32 of 0x55 MSB-first
    let mut ref_crc = 0xFFFF_FFFFu32;
    let byte = 0x55u8;
    for i in (0..8).rev() {
        let bit = (byte >> i) & 1;
        let fb = ((ref_crc >> 31) as u8) ^ bit;
        ref_crc <<= 1;
        if fb != 0 {
            ref_crc ^= 0x04C1_1DB7;
        }
    }
    assert_eq!(crc, ref_crc, "inline IEEE CRC32 mismatch: got 0x{crc:08x}, exp 0x{ref_crc:08x}");
}

#[test]
fn concurrent_two_lane_xbar_bridge() {
    // Lane 0 sends 0x3C over zero-latency crossbar to Lane 1; Lane 1 receives and pushes to RX FIFO
    let src0 = r#"
        .lane 0
        movl r0, 0x3C
        xbar_send 1, r0
        evt_trig 0x01
        halt
    "#;
    let src1 = r#"
        .lane 1
        wait_evt 0x01
        xbar_recv r2
        push_rs r2
        evt_clr 0x01
        halt
    "#;
    let p0 = assemble(src0).unwrap();
    let p1 = assemble(src1).unwrap();
    let mut fab = Fabric::new(2);
    fab.lanes[0].load_program(&p0.words);
    fab.lanes[1].load_program(&p1.words);

    for _ in 0..32 {
        fab.tick();
        if fab.lanes[0].halted && fab.lanes[1].halted {
            break;
        }
    }
    assert!(fab.lanes[0].halted && fab.lanes[1].halted, "both lanes should halt");
    assert_eq!(fab.lanes[1].rx_fifo.pop_front(), Some(0x3C), "crossbar bridge byte mismatch");
}
