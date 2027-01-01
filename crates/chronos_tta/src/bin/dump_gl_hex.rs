use chronos_tta::flagships;
fn dump(path: &str, words: &[u32]) {
    let s: String = words.iter().map(|w| format!("{:08x}\n", w)).collect();
    std::fs::write(path, s).unwrap();
}
fn main() {
    let out = std::env::args().nth(1).unwrap_or_else(|| "build/tta_verilator".into());
    dump(&format!("{out}/meta_lane0.hex"), &flagships::meta_self_synth(9));
    dump(&format!("{out}/toggle_dly5.hex"), &flagships::toggle_loop(5));
    dump(&format!("{out}/uart_tx.hex"), &flagships::uart_tx(10));
    dump(&format!("{out}/i2c_master_od.hex"), &flagships::i2c_master_od(4));
    println!("DUMPED_GL_HEXES");
}
