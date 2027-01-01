use chronos_tta::{flagships, TtaInsn, DST_HALT_TRAP, DST_PIN_OE, DST_PIN_OUT, DST_R0, DST_R1, SRC_ADD, SRC_IMM, SRC_R0, SRC_RX_XBAR};

fn dump(dir: &str, name: &str, words: &[u32]) {
    let s: String = words.iter().map(|w| format!("{:08x}\n", w)).collect();
    std::fs::write(format!("{dir}/{name}.hex"), s).unwrap();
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
