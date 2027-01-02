// Generic Post-PnR Gate-Level Firmware Runner for Blind Agent Flexibility Trials.
// Loads ANY assembled Chronos-7 `.hex` into Lane 0 of the frozen 28,210-cell
// `tt_submission/tt_um_chronos.v` netlist via real Host SPI Mode 0, drives optional
// external stimulus on `uio_in[0]`, and records every cycle's physical pad outputs.
//
// Usage:
//   Vtt_um_chronos_run <prog.hex> <tx_hex_csv_or_-> <max_cycles> <stim_mode> <out_trace.bin>
//   stim_mode: "none" | "dht22_host"
//   out_trace.bin: 4 bytes/cycle = [uio_out, uio_oe, uo_out, flags]

#include "Vtt_um_chronos.h"
#include "verilated.h"

#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <sstream>
#include <string>
#include <vector>

static inline void tick(Vtt_um_chronos& dut) {
    dut.clk = 1; dut.eval();
    dut.clk = 0; dut.eval();
}

static void hard_reset(Vtt_um_chronos& dut) {
    dut.ena = 1;
    dut.ui_in = 0x01; // CS_N=1
    dut.uio_in = 0xFF;
    dut.rst_n = 0;
    for (int i = 0; i < 8; ++i) tick(dut);
    dut.rst_n = 1;
    for (int i = 0; i < 4; ++i) tick(dut);
}

static uint8_t spi_byte(Vtt_um_chronos& dut, uint8_t b, int hdiv = 3) {
    uint8_t rx = 0;
    for (int i = 7; i >= 0; --i) {
        dut.ui_in = (dut.ui_in & ~0x07u) | (((b >> i) & 1) ? 0x04u : 0x00u);
        for (int k = 0; k < hdiv; ++k) tick(dut);
        dut.ui_in |= 0x02u;
        for (int k = 0; k < hdiv; ++k) tick(dut);
        rx = (uint8_t)((rx << 1) | (dut.uo_out & 1));
    }
    return rx;
}

static void spi_cs_lo(Vtt_um_chronos& dut, int hdiv = 3) {
    dut.ui_in = (dut.ui_in & ~0x07u);
    for (int k = 0; k < hdiv; ++k) tick(dut);
}
static void spi_cs_hi(Vtt_um_chronos& dut, int hdiv = 3) {
    dut.ui_in = (dut.ui_in & ~0x07u) | 0x01u;
    for (int k = 0; k < hdiv + 2; ++k) tick(dut);
}

static void spi_load_lane(Vtt_um_chronos& dut, uint8_t lane, const std::vector<uint32_t>& words) {
    spi_cs_lo(dut);
    spi_byte(dut, 0x01); spi_byte(dut, lane); spi_byte(dut, 0x00);
    for (uint32_t w : words) {
        spi_byte(dut, (w >> 0) & 0xFF);
        spi_byte(dut, (w >> 8) & 0xFF);
        spi_byte(dut, (w >> 16) & 0xFF);
        spi_byte(dut, (w >> 24) & 0xFF);
    }
    spi_cs_hi(dut);
}

static void spi_push_tx(Vtt_um_chronos& dut, uint8_t lane, const std::vector<uint8_t>& bytes) {
    if (bytes.empty()) return;
    spi_cs_lo(dut);
    spi_byte(dut, 0x05); spi_byte(dut, lane);
    for (uint8_t b : bytes) spi_byte(dut, b);
    spi_cs_hi(dut);
}

static void spi_write_csr(Vtt_um_chronos& dut, uint8_t addr, uint8_t val) {
    spi_cs_lo(dut);
    spi_byte(dut, 0x03); spi_byte(dut, addr); spi_byte(dut, val);
    spi_cs_hi(dut);
}

static uint8_t spi_read_csr(Vtt_um_chronos& dut, uint8_t addr) {
    spi_cs_lo(dut);
    spi_byte(dut, 0x04); spi_byte(dut, addr);
    uint8_t v = spi_byte(dut, 0);
    spi_cs_hi(dut);
    return v;
}

static std::vector<uint32_t> read_hex(const std::string& path) {
    std::vector<uint32_t> out;
    FILE* f = std::fopen(path.c_str(), "r");
    if (!f) { std::fprintf(stderr, "Cannot open %s\n", path.c_str()); std::exit(2); }
    unsigned int w;
    while (std::fscanf(f, "%x", &w) == 1) out.push_back(w);
    std::fclose(f);
    return out;
}

static std::vector<uint8_t> parse_csv_hex(const std::string& s) {
    std::vector<uint8_t> out;
    if (s == "-" || s.empty()) return out;
    std::stringstream ss(s);
    std::string tok;
    while (std::getline(ss, tok, ',')) {
        if (!tok.empty()) out.push_back((uint8_t)std::stoul(tok, nullptr, 16));
    }
    return out;
}

int main(int argc, char** argv) {
    if (argc < 6) {
        std::fprintf(stderr, "usage: %s <prog.hex> <tx_csv|-> <max_cycles> <stim_mode> <out_trace.bin>\n", argv[0]);
        return 2;
    }
    auto prog = read_hex(argv[1]);
    auto tx_bytes = parse_csv_hex(argv[2]);
    int max_cyc = std::atoi(argv[3]);
    std::string stim = argv[4];
    std::string out_path = argv[5];

    Verilated::commandArgs(argc, argv);
    Vtt_um_chronos dut;
    hard_reset(dut);
    if (stim == "dht22_host") {
        dut.uio_in = 0xFF; // idle pulled HIGH
    } else {
        dut.uio_in = 0xFF;
    }
    spi_load_lane(dut, 0, prog);
    spi_push_tx(dut, 0, tx_bytes);
    spi_write_csr(dut, 0x00, 0x01); // enable Lane 0

    std::vector<uint8_t> trace;
    trace.reserve((size_t)max_cyc * 4);
    int od_vios = 0;
    for (int c = 0; c < max_cyc; ++c) {
        if (stim == "dht22_host") {
            if (c < 20) {
                dut.uio_in = 0xFF;
            } else if (c < 50) {
                dut.uio_in = 0xFE; // host pulls pin 0 LOW for 30 cycles!
            } else {
                // Open-drain bus physics: line is LOW iff chip actively pulls LOW, else pull-up HIGH!
                bool chip_lo = ((dut.uio_oe & 1) != 0 && (dut.uio_out & 1) == 0);
                dut.uio_in = chip_lo ? 0xFEu : 0xFFu;
            }
        }
        tick(dut);
        if (stim == "dht22_host" && ((dut.uio_out & 1) != 0) && ((dut.uio_oe & 1) != 0)) {
            od_vios++;
        }
        trace.push_back(dut.uio_out);
        trace.push_back(dut.uio_oe);
        trace.push_back(dut.uo_out);
        trace.push_back(0);
    }
    uint8_t l0_stat = spi_read_csr(dut, 0x30);
    FILE* f = std::fopen(out_path.c_str(), "wb");
    if (!f) { std::fprintf(stderr, "Cannot write %s\n", out_path.c_str()); return 2; }
    std::fwrite(trace.data(), 1, trace.size(), f);
    std::fclose(f);
    std::printf("OK cycles=%d od_vios=%d l0_stat=0x%02X\n", max_cyc, od_vios, l0_stat);
    return 0;
}
