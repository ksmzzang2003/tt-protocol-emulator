// Generic Post-PnR Gate-Level Firmware Runner for Blind Agent Flexibility Trials.
// Loads ANY assembled Chronos-7 `.hex` into Lane 0 of the frozen 28,210-cell
// `tt_submission/tt_um_chronos.v` netlist via real Host SPI Mode 0, drives optional
// external stimulus on `uio_in[1:0]` and `ui_in[3]`, pops optional RX FIFO bytes,
// and records every cycle's physical pad outputs.
//
// Usage:
//   Vtt_um_chronos_run <prog.hex> <tx_hex_csv_or_-> <max_cycles> <stim_mode> <out_trace.bin> [rx_pop_n]
//   stim_mode: "none" | "dht22_host" | "biphase_mark_rx" | "ssi_encoder_rx" | "microwire_duplex_slave"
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

static std::vector<uint8_t> spi_pop_rx_burst(Vtt_um_chronos& dut, uint8_t lane, size_t n, int hdiv = 3) {
    std::vector<uint8_t> out;
    out.reserve(n);
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x06, hdiv); spi_byte(dut, lane, hdiv);
    for (size_t i = 0; i < n; ++i) out.push_back(spi_byte(dut, 0, hdiv));
    spi_cs_hi(dut, hdiv);
    return out;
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

// Precompute Bi-Phase Mark (BMC) waveform for [0xA5, 0x5E] LSB-first @ 16c/bit after 24c idle LOW
static std::vector<uint8_t> make_bmc_wave(int max_cyc) {
    const uint8_t pay[2] = {0xA5, 0x5E};
    std::vector<uint8_t> w((size_t)max_cyc, 0);
    uint8_t lvl = 0;
    int t = 24;
    for (int bi = 0; bi < 2; ++bi) {
        for (int k = 0; k < 8; ++k) {
            uint8_t bit = (pay[bi] >> k) & 1;
            lvl ^= 1; // guaranteed start-of-cell edge
            for (int j = 0; j < 8 && t < max_cyc; ++j, ++t) w[(size_t)t] = lvl;
            if (bit) lvl ^= 1; // mid-cell edge iff bit==1
            for (int j = 0; j < 8 && t < max_cyc; ++j, ++t) w[(size_t)t] = lvl;
        }
    }
    for (; t < max_cyc; ++t) w[(size_t)t] = lvl;
    return w;
}

int main(int argc, char** argv) {
    if (argc < 6) {
        std::fprintf(stderr, "usage: %s <prog.hex> <tx_csv|-> <max_cycles> <stim_mode> <out_trace.bin> [rx_pop_n]\n", argv[0]);
        return 2;
    }
    auto prog = read_hex(argv[1]);
    auto tx_bytes = parse_csv_hex(argv[2]);
    int max_cyc = std::atoi(argv[3]);
    std::string stim = argv[4];
    std::string out_path = argv[5];
    int rx_pop_n = (argc >= 7) ? std::atoi(argv[6]) : 0;

    Verilated::commandArgs(argc, argv);
    Vtt_um_chronos dut;
    hard_reset(dut);
    if (stim == "biphase_mark_rx" || stim == "microwire_duplex_slave") {
        dut.uio_in = 0x00;
        dut.ui_in = 0x01; // CS_N=1, MOSI(ui_in[3])=0
    } else {
        dut.uio_in = 0xFF;
        dut.ui_in = 0x01;
    }
    spi_load_lane(dut, 0, prog);
    spi_push_tx(dut, 0, tx_bytes);
    spi_write_csr(dut, 0x00, 0x01); // enable Lane 0

    auto bmc_wave = (stim == "biphase_mark_rx") ? make_bmc_wave(max_cyc) : std::vector<uint8_t>();

    // SSI reactive rotary encoder state (0xD42B MSB-first)
    const uint16_t ssi_word = 0xD42Bu;
    bool ssi_seen_hi = false, ssi_started = false;
    int ssi_bit = 0;
    uint8_t ssi_prev_clk = 1;
    uint8_t ssi_data = 1;

    // Microwire master payload [0xCA, 0xFE] MSB-first
    const uint16_t mw_mosi_word = 0xCAFEu;

    std::vector<uint8_t> trace;
    trace.reserve((size_t)max_cyc * 4);
    int od_vios = 0;
    for (int c = 0; c < max_cyc; ++c) {
        if (stim == "dht22_host") {
            if (c < 20) {
                dut.uio_in = 0xFF;
            } else if (c < 50) {
                dut.uio_in = 0xFE; // host pulls pin 0 LOW for 30 cycles
            } else {
                bool chip_lo = ((dut.uio_oe & 1) != 0 && (dut.uio_out & 1) == 0);
                dut.uio_in = chip_lo ? 0xFEu : 0xFFu;
            }
        } else if (stim == "biphase_mark_rx") {
            dut.uio_in = bmc_wave[(size_t)c] ? 0x01u : 0x00u;
        } else if (stim == "ssi_encoder_rx") {
            uint8_t clk_line = ((dut.uio_oe & 2) != 0) ? ((dut.uio_out >> 1) & 1) : 1;
            if (!ssi_seen_hi) {
                if ((dut.uio_oe & 2) != 0 && clk_line == 1) ssi_seen_hi = true;
            } else if (ssi_prev_clk == 1 && clk_line == 0) {
                ssi_started = true;
            } else if (ssi_started && ssi_prev_clk == 0 && clk_line == 1) {
                if (ssi_bit < 16) {
                    ssi_data = (uint8_t)((ssi_word >> (15 - ssi_bit)) & 1);
                    ssi_bit++;
                } else {
                    ssi_data = 0;
                }
            }
            ssi_prev_clk = clk_line;
            dut.uio_in = (uint8_t)(0xFEu | (ssi_data & 1u));
        } else if (stim == "microwire_duplex_slave") {
            uint8_t sclk = 0, mosi = 0;
            if (c < 30) {
                sclk = 0; mosi = 0;
            } else if (c < 40) {
                sclk = 0; mosi = (uint8_t)((mw_mosi_word >> 15) & 1);
            } else if (c < 40 + 8 * 24) {
                int rel = c - 40;
                int k = rel / 24;
                int ph = rel % 24;
                if (ph < 12) {
                    sclk = 1; mosi = (uint8_t)((mw_mosi_word >> (15 - k)) & 1);
                } else {
                    sclk = 0; mosi = (uint8_t)((mw_mosi_word >> (15 - (k + 1))) & 1);
                }
            } else if (c < 248) {
                sclk = 0; mosi = (uint8_t)((mw_mosi_word >> 7) & 1);
            } else if (c < 248 + 8 * 24) {
                int rel = c - 248;
                int k = 8 + rel / 24;
                int ph = rel % 24;
                if (ph < 12) {
                    sclk = 1; mosi = (uint8_t)((mw_mosi_word >> (15 - k)) & 1);
                } else {
                    sclk = 0; mosi = (k < 15) ? (uint8_t)((mw_mosi_word >> (15 - (k + 1))) & 1) : 0;
                }
            } else {
                sclk = 0; mosi = 0;
            }
            dut.uio_in = (uint8_t)(sclk ? 0x02u : 0x00u);
            dut.ui_in  = (uint8_t)(0x01u | (mosi ? 0x08u : 0x00u)); // CS_N=1, ui_in[3]=MOSI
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
    std::vector<uint8_t> rx_got;
    if (rx_pop_n > 0 && (l0_stat & 0x04u)) {
        rx_got = spi_pop_rx_burst(dut, 0, (size_t)rx_pop_n);
    }
    FILE* f = std::fopen(out_path.c_str(), "wb");
    if (!f) { std::fprintf(stderr, "Cannot write %s\n", out_path.c_str()); return 2; }
    std::fwrite(trace.data(), 1, trace.size(), f);
    std::fclose(f);
    std::printf("OK cycles=%d od_vios=%d l0_stat=0x%02X rx=", max_cyc, od_vios, l0_stat);
    if (rx_got.empty()) {
        std::printf("-");
    } else {
        for (size_t i = 0; i < rx_got.size(); ++i) {
            std::printf("%s%02X", i ? "," : "", rx_got[i]);
        }
    }
    std::printf("\n");
    return 0;
}
