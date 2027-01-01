// Post-PnR Gate-Level Verification Harness for Chronos-Min (`tt_um_chronos.nl.v`).
// Runs 3 real full-chip tests through physical Host SPI & top-level pads:
//   1. `meta_self_synth`: Zero-Host Meta-Lane DMA rewrite (`CS_N=1`, Lane 1 T=12c->20c, peer Lanes 2 & 3 jitter=0c)
//   2. `uart_tx` (10c/bit): Decodes exact "ChronosTTA" from physical pad `uo_out[2]`
//   3. `i2c_master_od`: Verifies START, addr=0x42, data=0x9B, STOP, and 0 OD active-high violations on `uio[1:0]`
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include "Vtt_um_chronos.h"
#include "verilated.h"

static void tick(Vtt_um_chronos& dut) {
    dut.clk = 1; dut.eval();
    dut.clk = 0; dut.eval();
}

static void hard_reset(Vtt_um_chronos& dut) {
    dut.ena = 1;
    dut.ui_in = 0x01; // CS_N=1
    dut.uio_in = 0;
    dut.rst_n = 0;
    for (int i = 0; i < 6; ++i) tick(dut);
    dut.rst_n = 1;
    for (int i = 0; i < 4; ++i) tick(dut);
}

static void spi_byte(Vtt_um_chronos& dut, uint8_t b) {
    for (int i = 7; i >= 0; --i) {
        dut.ui_in = (dut.ui_in & ~0x07u) | (((b >> i) & 1) ? 0x04u : 0x00u);
        tick(dut); tick(dut);
        dut.ui_in |= 0x02u;
        tick(dut); tick(dut);
    }
}

static void spi_load_lane(Vtt_um_chronos& dut, uint8_t lane, const std::vector<uint32_t>& words) {
    dut.ui_in = 0x00; tick(dut); tick(dut);
    spi_byte(dut, 0x01); spi_byte(dut, lane); spi_byte(dut, 0x00);
    for (uint32_t w : words) {
        spi_byte(dut, (w >> 0) & 0xFF);
        spi_byte(dut, (w >> 8) & 0xFF);
        spi_byte(dut, (w >> 16) & 0xFF);
        spi_byte(dut, (w >> 24) & 0xFF);
    }
    dut.ui_in = 0x01; for (int i = 0; i < 4; ++i) tick(dut);
}

static void spi_push_tx(Vtt_um_chronos& dut, uint8_t lane, const std::vector<uint8_t>& bytes) {
    dut.ui_in = 0x00; tick(dut); tick(dut);
    spi_byte(dut, 0x05); spi_byte(dut, lane);
    for (uint8_t b : bytes) spi_byte(dut, b);
    dut.ui_in = 0x01; for (int i = 0; i < 4; ++i) tick(dut);
}

static void spi_write_csr(Vtt_um_chronos& dut, uint8_t addr, uint8_t val) {
    dut.ui_in = 0x00; tick(dut); tick(dut);
    spi_byte(dut, 0x03); spi_byte(dut, addr); spi_byte(dut, val);
    dut.ui_in = 0x01; for (int i = 0; i < 4; ++i) tick(dut);
}

static std::vector<uint32_t> read_hex(const char* path) {
    std::vector<uint32_t> out;
    FILE* f = std::fopen(path, "r");
    if (!f) { std::fprintf(stderr, "Cannot open %s\n", path); std::exit(2); }
    unsigned int w;
    while (std::fscanf(f, "%x", &w) == 1) out.push_back(w);
    std::fclose(f);
    return out;
}

int main(int argc, char** argv) {
    if (argc < 5) {
        std::fprintf(stderr, "Usage: %s <meta.hex> <toggle5.hex> <uart.hex> <i2c.hex>\n", argv[0]);
        return 2;
    }
    Verilated::commandArgs(argc, argv);
    auto meta_prog = read_hex(argv[1]);
    auto tog_prog  = read_hex(argv[2]);
    auto uart_prog = read_hex(argv[3]);
    auto i2c_prog  = read_hex(argv[4]);

    Vtt_um_chronos dut;

    // ---- GL Test 1: Zero-Host Autonomous Meta-Lane DMA ----
    hard_reset(dut);
    spi_load_lane(dut, 0, meta_prog);
    spi_load_lane(dut, 1, tog_prog);
    spi_load_lane(dut, 2, tog_prog);
    spi_load_lane(dut, 3, tog_prog);
    spi_write_csr(dut, 0x00, 0x0E);
    int prev1 = 0, prev2 = 0, prev3 = 0, last1 = -1, last2 = -1, last3 = -1;
    std::vector<int> p1_before, p1_after, p2_all, p3_all;
    for (int cyc = 0; cyc < 120; ++cyc) {
        tick(dut);
        int b1 = (dut.uo_out >> 3) & 1, b2 = (dut.uo_out >> 4) & 1, b3 = (dut.uo_out >> 5) & 1;
        if (b1 && !prev1) { if (last1 >= 0) p1_before.push_back(cyc - last1); last1 = cyc; }
        if (b2 && !prev2) { if (last2 >= 0) p2_all.push_back(cyc - last2); last2 = cyc; }
        if (b3 && !prev3) { if (last3 >= 0) p3_all.push_back(cyc - last3); last3 = cyc; }
        prev1 = b1; prev2 = b2; prev3 = b3;
    }
    spi_write_csr(dut, 0x00, 0x0F);
    bool cs_high = true;
    last1 = -1; last2 = -1; last3 = -1;
    for (int cyc = 0; cyc < 360; ++cyc) {
        if ((dut.ui_in & 1) == 0) cs_high = false;
        tick(dut);
        int b1 = (dut.uo_out >> 3) & 1, b2 = (dut.uo_out >> 4) & 1, b3 = (dut.uo_out >> 5) & 1;
        if (cyc > 120 && b1 && !prev1) { if (last1 >= 0) p1_after.push_back(cyc - last1); last1 = cyc; }
        if (cyc > 20 && b2 && !prev2)  { if (last2 >= 0) p2_all.push_back(cyc - last2); last2 = cyc; }
        if (cyc > 20 && b3 && !prev3)  { if (last3 >= 0) p3_all.push_back(cyc - last3); last3 = cyc; }
        prev1 = b1; prev2 = b2; prev3 = b3;
    }
    int t1_b = p1_before.empty() ? -1 : p1_before.back();
    int t1_a = p1_after.empty() ? -1 : p1_after.back();
    int j2 = 0, j3 = 0;
    for (int v : p2_all) if (v != 12) j2++;
    for (int v : p3_all) if (v != 12) j3++;
    std::printf("[GL 1] meta_self_synth: cs_high=%d t1_before=%d t1_after=%d p2=%zu(bad=%d) p3=%zu(bad=%d)\n",
                cs_high ? 1 : 0, t1_b, t1_a, p2_all.size(), j2, p3_all.size(), j3);
    if (!cs_high || t1_b != 12 || t1_a != 20 || j2 != 0 || j3 != 0 || p2_all.size() < 20 || p3_all.size() < 20) return 1;

    // ---- GL Test 2: UART TX on physical pad uo_out[2] ----
    hard_reset(dut);
    spi_load_lane(dut, 0, uart_prog);
    const char* msg = "ChronosTTA";
    std::vector<uint8_t> mbytes(msg, msg + std::strlen(msg));
    spi_push_tx(dut, 0, mbytes);
    spi_write_csr(dut, 0x00, 0x01);
    std::vector<int> tx_trace;
    tx_trace.reserve(1600);
    for (int cyc = 0; cyc < 1600; ++cyc) {
        tick(dut);
        tx_trace.push_back((dut.uo_out >> 2) & 1);
    }
    std::string decoded;
    bool seen_idle = false;
    for (size_t i = 0; i < tx_trace.size(); ) {
        if (!seen_idle) {
            if (tx_trace[i] == 1) seen_idle = true;
            i++; continue;
        }
        if (tx_trace[i] == 0) {
            uint8_t b = 0;
            for (int bit = 0; bit < 8; ++bit) {
                size_t s = i + 10 + bit * 10 + 5;
                if (s < tx_trace.size() && tx_trace[s]) b |= (1u << bit);
            }
            decoded.push_back((char)b);
            i += 95;
            seen_idle = false;
        } else i++;
    }
    std::printf("[GL 2] uart_tx (uo_out[2]): decoded=\"%s\" (expected=\"%s\")\n", decoded.c_str(), msg);
    if (decoded != msg) return 1;

    // ---- GL Test 3: I2C Master HW Open-Drain on physical pads uio[1:0] ----
    hard_reset(dut);
    spi_load_lane(dut, 0, i2c_prog);
    spi_push_tx(dut, 0, {0x42, 0x9B});
    spi_write_csr(dut, 0x00, 0x01);
    int od_vios = 0;
    bool saw_start = false, saw_stop = false;
    int prev_sda = 1, prev_scl = 1;
    std::vector<int> bits;
    for (int cyc = 0; cyc < 800; ++cyc) {
        tick(dut);
        if ((dut.uio_out & dut.uio_oe & 0x03) != 0) od_vios++;
        int sda = (dut.uio_oe & 1) ? (dut.uio_out & 1) : 1;
        int scl = (dut.uio_oe & 2) ? ((dut.uio_out >> 1) & 1) : 1;
        if (scl == 1 && prev_scl == 1 && prev_sda == 1 && sda == 0) saw_start = true;
        if (scl == 1 && prev_scl == 1 && prev_sda == 0 && sda == 1) saw_stop = true;
        if (saw_start && scl == 1 && prev_scl == 0) bits.push_back(sda);
        prev_sda = sda; prev_scl = scl;
    }
    int b0 = 0, b1 = 0;
    if (bits.size() >= 17) {
        for (int k = 0; k < 8; ++k) b0 = (b0 << 1) | bits[k];
        for (int k = 9; k < 17; ++k) b1 = (b1 << 1) | bits[k];
    }
    std::printf("[GL 3] i2c_master_od (uio[1:0]): start=%d stop=%d od_vios=%d addr=0x%02X data=0x%02X\n",
                saw_start ? 1 : 0, saw_stop ? 1 : 0, od_vios, b0, b1);
    if (od_vios != 0 || !saw_start || !saw_stop || b0 != 0x42 || b1 != 0x9B) return 1;

    std::printf("GL_SMOKE_ALL_PASS (3/3)\n");
    return 0;
}
