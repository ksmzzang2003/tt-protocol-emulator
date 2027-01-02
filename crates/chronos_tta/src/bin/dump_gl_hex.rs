use chronos_tta::{
    flagships, flagships_ext, TtaInsn,
    DST_HALT_TRAP, DST_PIN_OE, DST_PIN_OUT, DST_R0, DST_R1, DST_R2, DST_R3,
    SRC_ADD, SRC_IMM, SRC_PIN_IN, SRC_R0, SRC_R2, SRC_RX_XBAR,
};

fn dump(dir: &str, name: &str, words: &[u32]) {
    let s: String = words.iter().map(|w| format!("{:08x}\n", w)).collect();
    std::fs::write(format!("{dir}/{name}.hex"), s).unwrap();
}

fn csum16(data: &[u8]) -> u16 {
    let mut sum: u32 = 0;
    for i in (0..data.len()).step_by(2) {
        sum += u16::from_be_bytes([data[i], data[i + 1]]) as u32;
    }
    while (sum >> 16) != 0 { sum = (sum & 0xFFFF) + (sum >> 16); }
    !(sum as u16)
}

/// Clock-stretch-aware I2C Master (HW Open-Drain on pin 0=SDA, pin 1=SCL):
/// Releases SCL and uses `wait_pin(1, true)` so an external slow slave pulling SCL low
/// stretches the clock cleanly without corrupting data bits!
fn i2c_master_stretch_od(q_cycles: u8) -> Vec<u32> {
    let q = q_cycles.saturating_sub(1).min(31);
    let mut p = Vec::new();
    p.push(TtaInsn::od_cfg(0x03).pack());
    p.push(TtaInsn::pin_oe_byte(SRC_IMM, 0x03).pack());
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x03).dly(q).pack()); // idle
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x02).dly(q).pack()); // START
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x00).dly(q).pack()); // SCL=0, SDA=0
    for _ in 0..2 {
        p.push(TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack());
        p.push(TtaInsn::movi(DST_R3, 8).pack());
        let lp = p.len() as u8;
        p.push(TtaInsn::shf_out(0, true, false, false).dly(q).pack());
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 1).pack());      // release SCL
        p.push(TtaInsn::wait_pin(1, true).dly(q).pack());       // wait for actual SCL high (handles RC rise + clock stretch!)
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 0).dly(q).pack());
        p.push(TtaInsn::djnz(lp).dly(1).pack());
        p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x01).dly(q).pack()); // release SDA for ACK
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 1).pack());
        p.push(TtaInsn::wait_pin(1, true).dly(q).pack());
        p.push(TtaInsn::new(DST_R2, SRC_PIN_IN, 0).pack());
        p.push(TtaInsn::rx_push(SRC_R2, 0).pack());
        p.push(TtaInsn::pin_out_bit(1, SRC_IMM, 0).dly(q).pack());
    }
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x00).dly(q).pack());
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x02).pack());
    p.push(TtaInsn::wait_pin(1, true).dly(q).pack());
    p.push(TtaInsn::pin_out_byte(SRC_IMM, 0x03).dly(q).pack()); // STOP
    p.push(TtaInsn::halt().pack());
    p
}

fn build_eth_udp_60b() -> Vec<u8> {
    let mut f = vec![0u8; 60];
    f[0..6].copy_from_slice(&[0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]);
    f[6..12].copy_from_slice(&[0x02, 0x43, 0x54, 0x54, 0x41, 0x01]);
    f[12..14].copy_from_slice(&[0x08, 0x00]);
    f[14] = 0x45; f[15] = 0x00;
    f[16..18].copy_from_slice(&40u16.to_be_bytes());
    f[18..20].copy_from_slice(&0x1234u16.to_be_bytes());
    f[22] = 64; f[23] = 17;
    f[26..30].copy_from_slice(&[10, 0, 0, 1]);
    f[30..34].copy_from_slice(&[10, 0, 0, 2]);
    let ip_c = csum16(&f[14..34]);
    f[24..26].copy_from_slice(&ip_c.to_be_bytes());
    f[34..36].copy_from_slice(&12345u16.to_be_bytes());
    f[36..38].copy_from_slice(&9000u16.to_be_bytes());
    f[38..40].copy_from_slice(&20u16.to_be_bytes());
    f[42..54].copy_from_slice(b"CHRONOS-TTA!");
    f
}

fn build_eth_icmp_60b() -> Vec<u8> {
    let mut f = vec![0u8; 60];
    f[0..6].copy_from_slice(&[0x02, 0x00, 0x00, 0x00, 0x00, 0x02]);
    f[6..12].copy_from_slice(&[0x02, 0x00, 0x00, 0x00, 0x00, 0x01]);
    f[12..14].copy_from_slice(&[0x08, 0x00]);
    f[14] = 0x45; f[15] = 0x00;
    f[16..18].copy_from_slice(&46u16.to_be_bytes());
    f[18..20].copy_from_slice(&0x5678u16.to_be_bytes());
    f[22] = 64; f[23] = 1;
    f[26..30].copy_from_slice(&[10, 0, 0, 7]);
    f[30..34].copy_from_slice(&[10, 0, 0, 1]);
    let ip_c = csum16(&f[14..34]);
    f[24..26].copy_from_slice(&ip_c.to_be_bytes());
    f[34] = 8; f[35] = 0;
    f[38..40].copy_from_slice(&0x1234u16.to_be_bytes());
    f[40..42].copy_from_slice(&0x0001u16.to_be_bytes());
    f[42..50].copy_from_slice(b"Chronos7");
    let ic = csum16(&f[34..60]);
    f[36..38].copy_from_slice(&ic.to_be_bytes());
    f
}

fn main() {
    let out = std::env::args().nth(1).unwrap_or_else(|| "build/gl_hex".into());
    std::fs::create_dir_all(&out).unwrap();
    // Core GL 9-test suite programs
    dump(&out, "meta_lane0", &flagships::meta_self_synth(9));
    dump(&out, "toggle_dly5", &flagships::toggle_loop(5));
    dump(&out, "toggle_dly7", &flagships::toggle_loop(7));
    dump(&out, "uart_tx", &flagships::uart_tx(10));
    dump(&out, "spi_master_m0", &flagships::spi_master_m0(4));
    dump(&out, "i2c_master_od", &flagships::i2c_master_od(4));

    // Additional silicon-physics stress lab firmwares (same frozen silicon!)
    dump(&out, "uart_rx_16", &flagships_ext::uart_rx(20, 16)); // 3.000 Mbaud @ 60 MHz (8N1, generous thermal drift margin)
    dump(&out, "deglitch_rx_8", &flagships::deglitch_rx(8));
    dump(&out, "eth_udp", &flagships::eth_10base_t_tx(60));
    dump(&out, "eth_icmp", &flagships_ext::eth_10base_t_icmp_tx(60));
    dump(&out, "i2c_master_stretch", &i2c_master_stretch_od(12));
    dump(&out, "i2c_master_q28", &flagships::i2c_master_od(28));
    std::fs::write(format!("{out}/eth_udp_frame.bin"), build_eth_udp_60b()).unwrap();
    std::fs::write(format!("{out}/eth_icmp_frame.bin"), build_eth_icmp_60b()).unwrap();

    // GL 2: TX/RX FIFO-16 echo+add1 (pulls 1 byte, adds 1, pushes to RX FIFO, halts)
    let fifo_echo = vec![
        TtaInsn::new(DST_R0, SRC_RX_XBAR, 0).pack(),
        TtaInsn::movi(DST_R1, 1).pack(),
        TtaInsn::mov(DST_R0, SRC_ADD).pack(),
        TtaInsn::rx_push(SRC_R0, 0).pack(),
        TtaInsn::halt().pack(),
    ];
    dump(&out, "fifo_echo", &fifo_echo);

    // GL 6: Reclaim pin test (drives pin_out[0]=1, pin_oe[0]=1, halts)
    let reclaim_drv = vec![
        TtaInsn::pin_oe_byte(SRC_IMM, 0x03).pack(),
        TtaInsn::pin_out_byte(SRC_IMM, 0x03).pack(),
        TtaInsn::halt().pack(),
    ];
    dump(&out, "reclaim_drv", &reclaim_drv);

    // GL 8: Trap Hi-Z test (drives pins high, then executes trap(0xE2) -> must force pin_out=0, pin_oe=0!)
    let trap_hiz = vec![
        TtaInsn::pin_oe_byte(SRC_IMM, 0x03).pack(),
        TtaInsn::pin_out_byte(SRC_IMM, 0x03).dly(2).pack(),
        TtaInsn::trap(0xE2).pack(),
    ];
    dump(&out, "trap_hiz", &trap_hiz);
    let _ = (DST_HALT_TRAP, DST_PIN_OE, DST_PIN_OUT);
    println!("DUMPED_GL_HEXES -> {out}");
}
