// Verilator harness for full 5-lane `tt_um_chronos` (Meta-Lane DMA hot-swap + peer jitter test).
// Loads Lane 0 (meta_self_synth), Lane 1 (toggle dly=5 -> T=12c), Lane 2 & 3 (peer toggle dly=5 -> T=12c)
// via Host SPI, then holds CS_N=1 for the entire autonomous rewrite & verifies Lane 1 transitions 12c -> 20c
// with 0c jitter on peer Lanes 2 & 3!
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include "Vtt_um_chronos.h"
#include "verilated.h"

static void tick(Vtt_um_chronos& dut) {
    dut.clk = 1; dut.eval();
    dut.clk = 0; dut.eval();
}

static void spi_byte(Vtt_um_chronos& dut, uint8_t b) {
    for (int i = 7; i >= 0; --i) {
        dut.ui_in = (dut.ui_in & ~0x07u) | (((b >> i) & 1) ? 0x04u : 0x00u); // CS_N=0, SCK=0
        tick(dut); tick(dut);
        dut.ui_in |= 0x02u; // SCK=1
        tick(dut); tick(dut);
    }
}

static void spi_load_lane(Vtt_um_chronos& dut, uint8_t lane, const std::vector<uint32_t>& words) {
    dut.ui_in = 0x00; // CS_N=0
    tick(dut); tick(dut);
    spi_byte(dut, 0x01); // WRITE_SRAM
    spi_byte(dut, lane);
    spi_byte(dut, 0x00);
    for (uint32_t w : words) {
        spi_byte(dut, (w >> 0) & 0xFF);
        spi_byte(dut, (w >> 8) & 0xFF);
        spi_byte(dut, (w >> 16) & 0xFF);
        spi_byte(dut, (w >> 24) & 0xFF);
    }
    dut.ui_in = 0x01; // CS_N=1
    for (int i = 0; i < 4; ++i) tick(dut);
}

static void spi_write_csr(Vtt_um_chronos& dut, uint8_t addr, uint8_t val) {
    dut.ui_in = 0x00;
    tick(dut); tick(dut);
    spi_byte(dut, 0x03);
    spi_byte(dut, addr);
    spi_byte(dut, val);
    dut.ui_in = 0x01;
    for (int i = 0; i < 4; ++i) tick(dut);
}

static std::vector<uint32_t> read_hex_file(const char* path) {
    std::vector<uint32_t> out;
    FILE* f = std::fopen(path, "r");
    if (!f) { std::fprintf(stderr, "Cannot open %s\n", path); std::exit(2); }
    unsigned int w;
    while (std::fscanf(f, "%x", &w) == 1) out.push_back(w);
    std::fclose(f);
    return out;
}

int main(int argc, char** argv) {
    if (argc < 3) {
        std::fprintf(stderr, "Usage: %s <meta_lane0.hex> <toggle_dly5.hex>\n", argv[0]);
        return 2;
    }
    Verilated::commandArgs(argc, argv);
    auto meta_prog = read_hex_file(argv[1]);
    auto tog_prog = read_hex_file(argv[2]);

    Vtt_um_chronos dut;
    dut.ena = 1;
    dut.ui_in = 0x01; // CS_N=1
    dut.uio_in = 0;
    dut.rst_n = 0;
    for (int i = 0; i < 5; ++i) tick(dut);
    dut.rst_n = 1;
    for (int i = 0; i < 4; ++i) tick(dut);

    // Load Lane 0 (meta_self_synth), Lane 1/2/3 (toggle dly=5 -> T=12c)
    spi_load_lane(dut, 0, meta_prog);
    spi_load_lane(dut, 1, tog_prog);
    spi_load_lane(dut, 2, tog_prog);
    spi_load_lane(dut, 3, tog_prog);

    // Start Lanes 1, 2, 3 FIRST (verify initial T=12c on all 3)
    spi_write_csr(dut, 0x00, 0x0E); // lanes 1,2,3
    int prev1 = 0, prev2 = 0, prev3 = 0;
    int last_r1 = -1, last_r2 = -1, last_r3 = -1;
    std::vector<int> p1_before, p2_all, p3_all;
    for (int cyc = 0; cyc < 120; ++cyc) {
        tick(dut);
        int b1 = (dut.uo_out >> 3) & 1; // LANE1_OUT0
        int b2 = (dut.uo_out >> 4) & 1; // LANE2_OUT0
        int b3 = (dut.uo_out >> 5) & 1; // LANE3_OUT0
        if (b1 && !prev1) { if (last_r1 >= 0) p1_before.push_back(cyc - last_r1); last_r1 = cyc; }
        if (b2 && !prev2) { if (last_r2 >= 0) p2_all.push_back(cyc - last_r2); last_r2 = cyc; }
        if (b3 && !prev3) { if (last_r3 >= 0) p3_all.push_back(cyc - last_r3); last_r3 = cyc; }
        prev1 = b1; prev2 = b2; prev3 = b3;
    }

    // Now enable Lane 0 via Host SPI, then keep CS_N = 1 permanently!
    spi_write_csr(dut, 0x00, 0x0F);
    // Keep checking CS_N == 1 every single cycle during autonomous Meta-Lane DMA!
    bool cs_stayed_high = true;
    std::vector<int> p1_after;
    last_r1 = -1; last_r2 = -1; last_r3 = -1;
    for (int cyc = 0; cyc < 360; ++cyc) {
        if ((dut.ui_in & 1) == 0) cs_stayed_high = false;
        tick(dut);
        int b1 = (dut.uo_out >> 3) & 1;
        int b2 = (dut.uo_out >> 4) & 1;
        int b3 = (dut.uo_out >> 5) & 1;
        if (cyc > 120) {
            if (b1 && !prev1) { if (last_r1 >= 0) p1_after.push_back(cyc - last_r1); last_r1 = cyc; }
        }
        if (cyc > 20) {
            if (b2 && !prev2) { if (last_r2 >= 0) p2_all.push_back(cyc - last_r2); last_r2 = cyc; }
            if (b3 && !prev3) { if (last_r3 >= 0) p3_all.push_back(cyc - last_r3); last_r3 = cyc; }
        }
        prev1 = b1; prev2 = b2; prev3 = b3;
    }

    int t1_before = p1_before.empty() ? -1 : p1_before.back();
    int t1_after = p1_after.empty() ? -1 : p1_after.back();
    int jitter2 = 0, jitter3 = 0;
    for (int v : p2_all) if (v != 12) jitter2++;
    for (int v : p3_all) if (v != 12) jitter3++;

    std::printf("META_RESULT cs_high=%d t1_before=%d t1_after=%d p2_samples=%zu p2_bad=%d p3_samples=%zu p3_bad=%d\n",
                cs_stayed_high ? 1 : 0, t1_before, t1_after, p2_all.size(), jitter2, p3_all.size(), jitter3);
    if (!cs_stayed_high || t1_before != 12 || t1_after != 20 || jitter2 != 0 || jitter3 != 0 || p2_all.size() < 20 || p3_all.size() < 20) {
        return 1;
    }
    return 0;
}
