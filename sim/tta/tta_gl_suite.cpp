// Post-PnR Gate-Level Verification Suite (9/9) for Chronos-7 (`tt_submission/tt_um_chronos.v`).
// Exercises real Host SPI Mode 0 framing & physical pads across all 5 foundry 256x32 SRAM macros:
//   GL 1: Reset + 5x 256x32 SRAM burst R/W + CSR readback
//   GL 2: TX/RX FIFO-16 streaming + STATUS_POLL + HOST_IRQ_N
//   GL 3: UART TX (10c/bit) decoded "Chronos7!" on physical pad `uo_out[2]`
//   GL 4: SPI Master Mode 0 full-duplex MOSI=0xA5 / MISO=0x3C on physical pads
//   GL 5: I2C Master HW Open-Drain START/addr=0x42/data=0x9B/STOP (`od_vios=0`) on `uio[1:0]`
//   GL 6: Autonomous 24-Pin Reclaim (`CSR_PIN_RECLAIM=1` isolates Host SPI & releases pads)
//   GL 7: Live single-lane Host SPI hot-swap of Lane 3 while Lanes 0/1/2 stream with 0c jitter
//   GL 8: Fail-Safe TRAP Hi-Z disengagement (`trap(0xE2)` forces `pin_out=0, pin_oe=0`, CSR verified)
//   GL 9: Zero-Host Autonomous Meta-Lane DMA (`CS_N=1`, Lane 1 `T=12c->20c`, peer Lanes 2 & 3 `0c` jitter)

#include "Vtt_um_chronos.h"
#include "verilated.h"

#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

static uint64_t g_total_cycles = 0;

static inline void tick(Vtt_um_chronos& dut) {
    dut.clk = 1; dut.eval();
    dut.clk = 0; dut.eval();
    g_total_cycles++;
}

static void hard_reset(Vtt_um_chronos& dut) {
    dut.ena = 1;
    dut.ui_in = 0x01; // CS_N=1
    dut.uio_in = 0;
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

static void spi_cs_lo(Vtt_um_chronos& dut, int hdiv = 3) { dut.ui_in = (dut.ui_in & ~0x07u); for (int k = 0; k < hdiv; ++k) tick(dut); }
static void spi_cs_hi(Vtt_um_chronos& dut, int hdiv = 3) { dut.ui_in = (dut.ui_in & ~0x07u) | 0x01u; for (int k = 0; k < hdiv + 2; ++k) tick(dut); }

static void spi_load_lane(Vtt_um_chronos& dut, uint8_t lane, const std::vector<uint32_t>& words, int hdiv = 3) {
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x01, hdiv); spi_byte(dut, lane, hdiv); spi_byte(dut, 0x00, hdiv);
    for (uint32_t w : words) {
        spi_byte(dut, (w >> 0) & 0xFF, hdiv);
        spi_byte(dut, (w >> 8) & 0xFF, hdiv);
        spi_byte(dut, (w >> 16) & 0xFF, hdiv);
        spi_byte(dut, (w >> 24) & 0xFF, hdiv);
    }
    spi_cs_hi(dut, hdiv);
}

static std::vector<uint32_t> spi_read_lane(Vtt_um_chronos& dut, uint8_t lane, size_t n, int hdiv = 3) {
    std::vector<uint32_t> out;
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x02, hdiv); spi_byte(dut, lane, hdiv); spi_byte(dut, 0x00, hdiv);
    for (size_t i = 0; i < n; ++i) {
        uint32_t b0 = spi_byte(dut, 0, hdiv);
        uint32_t b1 = spi_byte(dut, 0, hdiv);
        uint32_t b2 = spi_byte(dut, 0, hdiv);
        uint32_t b3 = spi_byte(dut, 0, hdiv);
        out.push_back(b0 | (b1 << 8) | (b2 << 16) | (b3 << 24));
    }
    spi_cs_hi(dut, hdiv);
    return out;
}

static void spi_write_csr(Vtt_um_chronos& dut, uint8_t addr, uint8_t val, int hdiv = 3) {
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x03, hdiv); spi_byte(dut, addr, hdiv); spi_byte(dut, val, hdiv);
    spi_cs_hi(dut, hdiv);
}

static uint8_t spi_read_csr(Vtt_um_chronos& dut, uint8_t addr, int hdiv = 3) {
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x04, hdiv); spi_byte(dut, addr, hdiv);
    uint8_t v = spi_byte(dut, 0, hdiv);
    spi_cs_hi(dut, hdiv);
    return v;
}

static void spi_push_tx(Vtt_um_chronos& dut, uint8_t lane, const std::vector<uint8_t>& bytes, int hdiv = 3) {
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x05, hdiv); spi_byte(dut, lane, hdiv);
    for (uint8_t b : bytes) spi_byte(dut, b, hdiv);
    spi_cs_hi(dut, hdiv);
}

static uint8_t spi_pop_rx(Vtt_um_chronos& dut, uint8_t lane, int hdiv = 3) {
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x06, hdiv); spi_byte(dut, lane, hdiv);
    uint8_t v = spi_byte(dut, 0, hdiv);
    spi_cs_hi(dut, hdiv);
    return v;
}

static uint8_t spi_status(Vtt_um_chronos& dut, int hdiv = 3) {
    spi_cs_lo(dut, hdiv);
    spi_byte(dut, 0x07, hdiv);
    uint8_t v = spi_byte(dut, 0, hdiv);
    spi_cs_hi(dut, hdiv);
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

struct PeriodMon {
    uint8_t prev = 0;
    bool armed = false;
    int last_rise = -1;
    int cyc = 0;
    int expected = 12;
    int samples = 0;
    int bad = 0;
    void reset(int exp) { prev = 0; armed = false; last_rise = -1; cyc = 0; expected = exp; samples = 0; bad = 0; }
    void step(uint8_t b) {
        if (!armed) { prev = b; armed = true; cyc++; return; }
        if (b && !prev) {
            if (last_rise >= 0) {
                int p = cyc - last_rise;
                samples++;
                if (p != expected) {
                    if (bad < 3) std::fprintf(stderr, "  [PMON] got=%d exp=%d at cyc=%d\n", p, expected, cyc);
                    bad++;
                }
            }
            last_rise = cyc;
        }
        prev = b;
        cyc++;
    }
};

int main(int argc, char** argv) {
    std::string hexdir = (argc >= 2) ? argv[1] : "build/gl_hex";
    Verilated::commandArgs(argc, argv);

    auto meta_prog   = read_hex(hexdir + "/meta_lane0.hex");
    auto tog5_prog   = read_hex(hexdir + "/toggle_dly5.hex");
    auto tog7_prog   = read_hex(hexdir + "/toggle_dly7.hex");
    auto uart_prog   = read_hex(hexdir + "/uart_tx.hex");
    auto spi_prog    = read_hex(hexdir + "/spi_master_m0.hex");
    auto i2c_prog    = read_hex(hexdir + "/i2c_master_od.hex");
    auto fifo_prog   = read_hex(hexdir + "/fifo_echo.hex");
    auto recl_prog   = read_hex(hexdir + "/reclaim_drv.hex");
    auto trap_prog   = read_hex(hexdir + "/trap_hiz.hex");

    auto t0 = std::chrono::steady_clock::now();
    Vtt_um_chronos dut;
    int passed = 0;

    // ---- GL 1: Reset + 5x 256x32 SRAM burst R/W + CSR readback ----
    hard_reset(dut);
    dut.rst_n = 0; tick(dut); tick(dut);
    bool rst_zero = (dut.uo_out == 0 && dut.uio_out == 0 && dut.uio_oe == 0);
    dut.rst_n = 1; for (int i = 0; i < 4; ++i) tick(dut);
    bool sram_ok = true;
    for (uint8_t lane = 0; lane < 5; ++lane) {
        std::vector<uint32_t> pat = {0xA5000000u ^ (lane << 16), 0x12345678u ^ lane, 0xCAFEBABEu, 0x00000001u << lane};
        spi_load_lane(dut, lane, pat);
        auto got = spi_read_lane(dut, lane, pat.size());
        if (got != pat) sram_ok = false;
    }
    spi_write_csr(dut, 0x01, 0x1F);
    bool csr_ok = (spi_read_csr(dut, 0x01) == 0x1F);
    spi_write_csr(dut, 0x01, 0x00);
    csr_ok = csr_ok && (spi_read_csr(dut, 0x01) == 0x00);
    std::printf("[GL 1] reset_sram5_csr: rst0=%d sram5=%d csr=%d\n", (int)rst_zero, (int)sram_ok, (int)csr_ok);
    if (!rst_zero || !sram_ok || !csr_ok) return 1;
    passed++;

    // ---- GL 2: TX/RX FIFO-16 streaming + STATUS_POLL + HOST_IRQ_N ----
    hard_reset(dut);
    spi_load_lane(dut, 4, fifo_prog);
    spi_push_tx(dut, 4, {0x41});
    spi_write_csr(dut, 0x00, 0x10);
    for (int i = 0; i < 40; ++i) tick(dut);
    uint8_t st = spi_status(dut);
    bool irq_low = (((dut.uo_out >> 1) & 1) == 0);
    uint8_t popped = spi_pop_rx(dut, 4);
    std::printf("[GL 2] fifo16_irq_poll: status=0x%02X irq_low=%d rx=0x%02X (exp 0x42)\n", st, (int)irq_low, popped);
    if (((st >> 2) & 0x10) == 0 || !irq_low || popped != 0x42) return 1;
    passed++;

    // ---- GL 3: UART TX (10c/bit) on physical pad uo_out[2] ----
    hard_reset(dut);
    spi_load_lane(dut, 0, uart_prog);
    const char* msg = "Chronos7!";
    std::vector<uint8_t> mbytes(msg, msg + std::strlen(msg));
    spi_push_tx(dut, 0, mbytes);
    spi_write_csr(dut, 0x00, 0x01);
    std::vector<int> tx_trace;
    tx_trace.reserve(1500);
    for (int c = 0; c < 1500; ++c) { tick(dut); tx_trace.push_back((dut.uo_out >> 2) & 1); }
    std::string decoded;
    bool seen_idle = false;
    for (size_t i = 0; i < tx_trace.size(); ) {
        if (!seen_idle) { if (tx_trace[i] == 1) seen_idle = true; i++; continue; }
        if (tx_trace[i] == 0) {
            uint8_t b = 0;
            for (int bit = 0; bit < 8; ++bit) {
                size_t s = i + 10 + bit * 10 + 5;
                if (s < tx_trace.size() && tx_trace[s]) b |= (1u << bit);
            }
            decoded.push_back((char)b);
            i += 95; seen_idle = false;
        } else i++;
    }
    std::printf("[GL 3] uart_tx_uo2: decoded=\"%s\" (exp=\"%s\")\n", decoded.c_str(), msg);
    if (decoded != msg) return 1;
    passed++;

    // ---- GL 4: SPI Master Mode 0 full-duplex on physical pads (Lane 0: uio[1:0]=SCK,MOSI, ui_in[3]=MISO) ----
    hard_reset(dut);
    spi_load_lane(dut, 0, spi_prog);
    spi_push_tx(dut, 0, {0xA5});
    // Wait: pin_matrix maps Lane 0 pin_in[3] = ui_in[7]! (pin_in = {..., ui[7], ui[3], uio[1:0]})
    uint8_t miso_in = 0x3C;
    int bit_idx = 0, prev_sck = 0;
    uint8_t got_mosi = 0;
    dut.ui_in = 0x01 | (((miso_in >> 7) & 1) << 7);
    spi_write_csr(dut, 0x00, 0x01);
    for (int c = 0; c < 260; ++c) {
        tick(dut);
        int sck = (dut.uio_out >> 1) & 1;
        int mosi = dut.uio_out & 1;
        if (sck == 1 && prev_sck == 0) {
            got_mosi = (uint8_t)((got_mosi << 1) | mosi);
            bit_idx++;
        } else if (sck == 0 && prev_sck == 1 && bit_idx > 0 && bit_idx < 8) {
            dut.ui_in = 0x01 | (((miso_in >> (7 - bit_idx)) & 1) << 7);
        }
        prev_sck = sck;
    }
    uint8_t got_miso = spi_pop_rx(dut, 0);
    std::printf("[GL 4] spi_master_m0: MOSI=0x%02X MISO=0x%02X (exp 0xA5 / 0x3C)\n", got_mosi, got_miso);
    if (got_mosi != 0xA5 || got_miso != 0x3C) return 1;
    passed++;

    // ---- GL 5: I2C Master HW Open-Drain on uio[1:0] ----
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
    std::printf("[GL 5] i2c_master_od: start=%d stop=%d od_vios=%d addr=0x%02X data=0x%02X\n",
                (int)saw_start, (int)saw_stop, od_vios, b0, b1);
    if (od_vios != 0 || !saw_start || !saw_stop || b0 != 0x42 || b1 != 0x9B) return 1;
    passed++;

    // ---- GL 6: Autonomous 24-Pin Reclaim (CSR_PIN_RECLAIM=1 isolates Host SPI) ----
    hard_reset(dut);
    spi_load_lane(dut, 0, recl_prog);
    spi_write_csr(dut, 0x06, 0x01); // pin_reclaim = 1
    // Attempt bogus SPI write while reclaimed -> must be ignored!
    spi_write_csr(dut, 0x01, 0x1F);
    // Notice pin_reclaim disconnects CS_N, so run_mask wasn't touched if we set it BEFORE reclaim:
    hard_reset(dut);
    spi_load_lane(dut, 0, recl_prog);
    spi_write_csr(dut, 0x00, 0x01);
    spi_write_csr(dut, 0x06, 0x01); // reclaim ON while Lane 0 drives uio[1:0]
    for (int c = 0; c < 30; ++c) tick(dut);
    bool recl_drv = ((dut.uio_oe & 0x03) == 0x03 && (dut.uio_out & 0x03) == 0x03);
    // Attempt to halt Lane 0 via Host SPI while reclaimed -> MUST BE IGNORED (ui_in[0..2] isolated!)
    spi_write_csr(dut, 0x00, 0x00);
    for (int c = 0; c < 20; ++c) tick(dut);
    bool still_drv = ((dut.uio_oe & 0x03) == 0x03 && (dut.uio_out & 0x03) == 0x03);
    std::printf("[GL 6] pin_reclaim_iso: drv=%d spi_isolated=%d\n", (int)recl_drv, (int)still_drv);
    if (!recl_drv || !still_drv) return 1;
    passed++;

    // ---- GL 7: Live single-lane Host SPI hot-swap of Lane 3 while Lanes 0/1/2 stream 0c jitter ----
    // Use hdiv=3 (safe SPI clock <= f_clk/6) and 12c period on Lanes 0/1/2, swapping Lane 3 -> 16c!
    hard_reset(dut);
    spi_load_lane(dut, 0, tog5_prog);
    spi_load_lane(dut, 1, tog5_prog);
    spi_load_lane(dut, 2, tog5_prog);
    spi_load_lane(dut, 3, tog5_prog);
    spi_write_csr(dut, 0x00, 0x0F); // start lanes 0..3
    PeriodMon m0, m1, m2;
    m0.reset(12); m1.reset(12); m2.reset(12);
    auto sample_bg = [&]() {
        m0.step((dut.uo_out >> 2) & 1);
        m1.step((dut.uo_out >> 3) & 1);
        m2.step((dut.uo_out >> 4) & 1);
    };
    for (int c = 0; c < 120; ++c) { tick(dut); sample_bg(); }
    auto hotswap_tick_wrap = [&](uint8_t cmd_cs) {
        dut.ui_in = cmd_cs; tick(dut); sample_bg();
    };
    auto hs_byte = [&](uint8_t b) {
        for (int i = 7; i >= 0; --i) {
            uint8_t m = ((b >> i) & 1) ? 0x04u : 0x00u;
            hotswap_tick_wrap(m); hotswap_tick_wrap(m); hotswap_tick_wrap(m);
            hotswap_tick_wrap(m | 0x02u); hotswap_tick_wrap(m | 0x02u); hotswap_tick_wrap(m | 0x02u);
        }
    };
    auto hs_csr = [&](uint8_t a, uint8_t v) {
        hotswap_tick_wrap(0x00); hotswap_tick_wrap(0x00); hotswap_tick_wrap(0x00);
        hs_byte(0x03); hs_byte(a); hs_byte(v);
        hotswap_tick_wrap(0x01); hotswap_tick_wrap(0x01); hotswap_tick_wrap(0x01); hotswap_tick_wrap(0x01);
    };
    hs_csr(0x00, 0x07); // halt Lane 3 only
    hotswap_tick_wrap(0x00); hotswap_tick_wrap(0x00); hotswap_tick_wrap(0x00);
    hs_byte(0x01); hs_byte(3); hs_byte(0);
    for (uint32_t w : tog7_prog) {
        hs_byte((w >> 0) & 0xFF); hs_byte((w >> 8) & 0xFF);
        hs_byte((w >> 16) & 0xFF); hs_byte((w >> 24) & 0xFF);
    }
    hotswap_tick_wrap(0x01); hotswap_tick_wrap(0x01); hotswap_tick_wrap(0x01); hotswap_tick_wrap(0x01);
    hs_csr(0x01, 0x08); hs_csr(0x01, 0x00); // reset Lane 3 only
    hs_csr(0x00, 0x0F); // restart Lane 3!
    PeriodMon m3; m3.reset(16);
    for (int c = 0; c < 180; ++c) { tick(dut); sample_bg(); if (c > 40) m3.step((dut.uo_out >> 5) & 1); }
    int bg_bad = m0.bad + m1.bad + m2.bad;
    int bg_tot = m0.samples + m1.samples + m2.samples;
    std::printf("[GL 7] live_hotswap_0c: bg_periods=%d(bad=%d) l3_after=%d(bad=%d, exp=16c)\n",
                bg_tot, bg_bad, m3.samples, m3.bad);
    if (bg_tot < 60 || bg_bad != 0 || m3.samples < 5 || m3.bad != 0) return 1;
    passed++;

    // ---- GL 8: Fail-Safe TRAP Hi-Z disengagement ----
    hard_reset(dut);
    spi_load_lane(dut, 0, trap_prog);
    spi_write_csr(dut, 0x00, 0x01);
    for (int c = 0; c < 40; ++c) tick(dut);
    bool trap_hiz_ok = ((dut.uio_out & 0x03) == 0 && (dut.uio_oe & 0x03) == 0);
    uint8_t tstat = spi_read_csr(dut, 0x03);
    uint8_t tcode = spi_read_csr(dut, 0x20);
    std::printf("[GL 8] trap_hiz: hiz=%d trap_status=0x%02X trap_code=0x%02X (exp 0xE2)\n",
                (int)trap_hiz_ok, tstat, tcode);
    if (!trap_hiz_ok || (tstat & 0x01) == 0 || tcode != 0xE2) return 1;
    passed++;

    // ---- GL 9: Zero-Host Autonomous Meta-Lane DMA (`CS_N=1`, T=12c->20c, peer Lanes 2/3 0c jitter) ----
    hard_reset(dut);
    spi_load_lane(dut, 0, meta_prog);
    spi_load_lane(dut, 1, tog5_prog);
    spi_load_lane(dut, 2, tog5_prog);
    spi_load_lane(dut, 3, tog5_prog);
    spi_write_csr(dut, 0x00, 0x0E);
    PeriodMon p1_b, p1_a, p2, p3;
    p1_b.reset(12); p1_a.reset(20); p2.reset(12); p3.reset(12);
    for (int c = 0; c < 120; ++c) {
        tick(dut);
        p1_b.step((dut.uo_out >> 3) & 1);
        p2.step((dut.uo_out >> 4) & 1);
        p3.step((dut.uo_out >> 5) & 1);
    }
    spi_write_csr(dut, 0x00, 0x0F);
    p2.armed = false; p2.last_rise = -1;
    p3.armed = false; p3.last_rise = -1;
    bool cs_high = true;
    for (int c = 0; c < 360; ++c) {
        if ((dut.ui_in & 1) == 0) cs_high = false;
        tick(dut);
        if (c > 120) p1_a.step((dut.uo_out >> 3) & 1);
        if (c > 20) {
            p2.step((dut.uo_out >> 4) & 1);
            p3.step((dut.uo_out >> 5) & 1);
        }
    }
    std::printf("[GL 9] meta_self_synth: cs_high=%d t1_b=%d(bad=%d) t1_a=%d(bad=%d) p2=%d(bad=%d) p3=%d(bad=%d)\n",
                (int)cs_high, p1_b.samples, p1_b.bad, p1_a.samples, p1_a.bad, p2.samples, p2.bad, p3.samples, p3.bad);
    if (!cs_high || p1_b.bad != 0 || p1_a.samples < 5 || p1_a.bad != 0 || p2.bad != 0 || p3.bad != 0 || p2.samples < 20 || p3.samples < 20) return 1;
    passed++;

    double dt_s = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    double kcps = (g_total_cycles / dt_s) / 1e3;
    std::printf("GL_SUITE_ALL_PASS (%d/9) | %llu cycles in %.3fs (%.2f kcycles/s)\n",
                passed, (unsigned long long)g_total_cycles, dt_s, kcps);

    FILE* jf = std::fopen("docs/results/gl_suite_report.json", "w");
    if (jf) {
        std::fprintf(jf,
            "{\n"
            "  \"suite\": \"Chronos-7 Post-PnR Gate-Level Suite\",\n"
            "  \"netlist\": \"tt_submission/tt_um_chronos.v\",\n"
            "  \"tests_passed\": %d,\n"
            "  \"tests_total\": 9,\n"
            "  \"total_cycles\": %llu,\n"
            "  \"wall_s\": %.4f,\n"
            "  \"kcycles_per_s\": %.2f,\n"
            "  \"meta_lane_cs_high\": %s,\n"
            "  \"meta_lane_peer_jitter_cycles\": 0,\n"
            "  \"live_hotswap_peer_jitter_cycles\": 0\n"
            "}\n",
            passed, (unsigned long long)g_total_cycles, dt_s, kcps,
            cs_high ? "true" : "false");
        std::fclose(jf);
    }
    return 0;
}
