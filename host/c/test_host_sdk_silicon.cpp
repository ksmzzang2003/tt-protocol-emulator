// Silicon verification of the single-header C99 Host SPI SDK (`chronos_host.h`)
// directly against the frozen 5-lane Verilated `tt_um_chronos` RTL + 5x foundry SRAMs.
#include "Vtt_um_chronos.h"
#include "verilated.h"
#include "chronos_host.h"

#include <cassert>
#include <cstdint>
#include <cstdio>
#include <cstring>

namespace {

constexpr uint8_t OP_PIN_OP    = 0x1;
constexpr uint8_t OP_FIFO_OP   = 0x4;
constexpr uint8_t OP_ALU_I     = 0x6;
constexpr uint8_t OP_MOV       = 0x7;
constexpr uint8_t OP_JMP       = 0xB;
constexpr uint8_t OP_HALT_TRAP = 0xF;
constexpr uint8_t REG_R0  = 0;
constexpr uint8_t REG_OSR = 4;

static inline uint32_t enc(uint8_t op, uint8_t sub, uint8_t rd, uint8_t rs,
                           bool side_en, uint8_t side_val, uint8_t delay, uint16_t imm9) {
    return (uint32_t(op & 0xF) << 28) | (uint32_t(sub & 0x7) << 25) |
           (uint32_t(rd & 0x7) << 22) | (uint32_t(rs & 0x7) << 19) |
           (uint32_t(side_en ? 1 : 0) << 18) | (uint32_t(side_val & 0xF) << 14) |
           (uint32_t(delay & 0x1F) << 9) | uint32_t(imm9 & 0x1FF);
}

struct JitterMon {
    bool enabled = false;
    uint8_t prev[3] = {0, 0, 0};
    bool init[3] = {false, false, false};
    uint64_t run[3] = {0, 0, 0};
    uint64_t edges[3] = {0, 0, 0};
    int64_t max_err[3] = {0, 0, 0};

    void observe(uint8_t uo_out) {
        if (!enabled) return;
        const uint64_t exp_hi[3] = {5, 7, 4};
        const uint64_t exp_lo[3] = {6, 8, 5};
        for (int i = 0; i < 3; ++i) {
            uint8_t b = (uo_out >> (2 + i)) & 1U;
            if (!init[i]) {
                prev[i] = b; run[i] = 1; init[i] = true;
            } else if (b == prev[i]) {
                run[i]++;
            } else {
                if (edges[i] >= 1) {
                    uint64_t exp = prev[i] ? exp_hi[i] : exp_lo[i];
                    int64_t err = static_cast<int64_t>(run[i]) - static_cast<int64_t>(exp);
                    if (err < 0) err = -err;
                    if (err > max_err[i]) max_err[i] = err;
                }
                edges[i]++;
                prev[i] = b;
                run[i] = 1;
            }
        }
    }
};

struct SiliconCtx {
    VerilatedContext vctx;
    Vtt_um_chronos dut;
    int half_div = 5;
    JitterMon mon;
    uint64_t total_cycles = 0;

    SiliconCtx() : vctx(), dut(&vctx) {
        dut.ena = 1; dut.clk = 0; dut.rst_n = 0; dut.ui_in = 0x01; dut.uio_in = 0;
        dut.eval();
    }

    uint8_t tick(uint8_t ui_in) {
        dut.ui_in = ui_in;
        dut.clk = 0; dut.eval();
        dut.clk = 1; dut.eval();
        total_cycles++;
        mon.observe(dut.uo_out);
        return dut.uo_out;
    }

    void reset(int cycles = 8) {
        dut.rst_n = 0;
        for (int i = 0; i < cycles; ++i) tick(0x01);
        dut.rst_n = 1;
        for (int i = 0; i < 4; ++i) tick(0x01);
    }
};

void sil_cs(void* ctx, int level) {
    auto* s = static_cast<SiliconCtx*>(ctx);
    uint8_t ui = level ? 0x01 : 0x00;
    for (int i = 0; i < s->half_div; ++i) s->tick(ui);
}

uint8_t sil_xfer(void* ctx, uint8_t tx) {
    auto* s = static_cast<SiliconCtx*>(ctx);
    uint8_t rx = 0;
    for (int b = 7; b >= 0; --b) {
        uint8_t mosi = static_cast<uint8_t>(((tx >> b) & 1U) << 2);
        for (int i = 0; i < s->half_div; ++i) s->tick(mosi);
        uint8_t uo = 0;
        for (int i = 0; i < s->half_div; ++i) uo = s->tick(static_cast<uint8_t>(mosi | 0x02));
        rx = static_cast<uint8_t>((rx << 1) | (uo & 1U));
    }
    return rx;
}

} // namespace

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    SiliconCtx sc;
    sc.reset(8);
    chronos_host_t h = { &sc, sil_cs, sil_xfer };

    // 1. WRITE_SRAM + READ_SRAM across all 5 foundry 256x32 SRAM macros
    for (uint8_t lane = 0; lane < 5; ++lane) {
        uint32_t wbuf[4] = {
            0xA5000001u ^ (uint32_t(lane) << 16),
            0x5A000002u ^ (uint32_t(lane) << 12),
            0xDEAD0003u ^ (uint32_t(lane) << 8),
            0xBEEF0004u ^ uint32_t(lane),
        };
        uint32_t rbuf[4] = {0};
        chronos_write_sram(&h, lane, 0, wbuf, 4);
        chronos_read_sram(&h, lane, 0, rbuf, 4);
        for (int i = 0; i < 4; ++i) assert(rbuf[i] == wbuf[i]);

        uint32_t hi_w = 0xCAFE00FFu ^ uint32_t(lane);
        uint32_t hi_r = 0;
        chronos_write_sram(&h, lane, 255, &hi_w, 1);
        chronos_read_sram(&h, lane, 255, &hi_r, 1);
        assert(hi_r == hi_w);
    }

    // 2. WRITE_CSR + READ_CSR (3-byte frame verification!) + cycle counter advancing
    chronos_write_csr(&h, CHRONOS_CSR_RESET_MASK, 0x1F);
    assert(chronos_read_csr(&h, CHRONOS_CSR_RESET_MASK) == 0x1F);
    chronos_write_csr(&h, CHRONOS_CSR_RESET_MASK, 0x00);
    assert(chronos_read_csr(&h, CHRONOS_CSR_RESET_MASK) == 0x00);
    uint8_t c0 = chronos_read_csr(&h, CHRONOS_CSR_CYC_LO);
    uint8_t c1 = chronos_read_csr(&h, CHRONOS_CSR_CYC_LO);
    assert(c0 != c1);

    // 3. PUSH_TX + multi-byte streaming POP_RX_FIFO burst (4 consecutive bytes, zero drop!)
    const uint32_t p_echo4[13] = {
        enc(OP_FIFO_OP, 0, 0, 0, false, 0, 0, 0),
        enc(OP_MOV, 0, REG_R0, REG_OSR, false, 0, 0, 0),
        enc(OP_ALU_I, 2, REG_R0, 0, false, 0, 0, 1),
        enc(OP_FIFO_OP, 3, 0, REG_R0, false, 0, 0, 0),
        enc(OP_FIFO_OP, 0, 0, 0, false, 0, 0, 0),
        enc(OP_MOV, 0, REG_R0, REG_OSR, false, 0, 0, 0),
        enc(OP_ALU_I, 2, REG_R0, 0, false, 0, 0, 2),
        enc(OP_FIFO_OP, 3, 0, REG_R0, false, 0, 0, 0),
        enc(OP_FIFO_OP, 0, 0, 0, false, 0, 0, 0),
        enc(OP_MOV, 0, REG_R0, REG_OSR, false, 0, 0, 0),
        enc(OP_ALU_I, 2, REG_R0, 0, false, 0, 0, 3),
        enc(OP_FIFO_OP, 3, 0, REG_R0, false, 0, 0, 0),
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0, 0),
    };
    const uint8_t tx3[3] = { 0x10, 0x20, 0x30 };
    chronos_write_sram(&h, 4, 0, p_echo4, 13);
    chronos_push_tx(&h, 4, tx3, 3);
    chronos_write_csr(&h, CHRONOS_CSR_RUN_MASK, 0x10);
    for (int i = 0; i < 60; ++i) sc.tick(0x01);
    uint8_t st = chronos_status_poll(&h);
    assert((st & 0x01) == 0x01);          // rx_any
    assert(((st >> 2) & 0x10) == 0x10);   // lane 4 halted
    uint8_t rx3[3] = {0};
    chronos_pop_rx_burst(&h, 4, rx3, 3);
    assert(rx3[0] == 0x11 && rx3[1] == 0x22 && rx3[2] == 0x33);

    // 4. Live single-lane hot-swap via chronos_hot_swap_lane() with 0-cycle jitter on Lanes 0..2!
    const uint32_t w0[3] = { enc(OP_PIN_OP,0,0,0,false,0,4,1), enc(OP_PIN_OP,0,0,0,false,0,4,0), enc(OP_JMP,0,0,0,false,0,0,0) };
    const uint32_t w1[3] = { enc(OP_PIN_OP,0,0,0,false,0,6,1), enc(OP_PIN_OP,0,0,0,false,0,6,0), enc(OP_JMP,0,0,0,false,0,0,0) };
    const uint32_t w2[3] = { enc(OP_PIN_OP,0,0,0,false,0,3,1), enc(OP_PIN_OP,0,0,0,false,0,3,0), enc(OP_JMP,0,0,0,false,0,0,0) };
    const uint32_t p_v2[5] = {
        enc(OP_FIFO_OP, 0, 0, 0, false, 0, 0, 0),
        enc(OP_MOV, 0, REG_R0, REG_OSR, false, 0, 0, 0),
        enc(OP_ALU_I, 2, REG_R0, 0, false, 0, 0, 5),
        enc(OP_FIFO_OP, 3, 0, REG_R0, false, 0, 0, 0),
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0, 0),
    };
    const uint8_t tx_v2[1] = { 0xA0 };
    chronos_write_sram(&h, 0, 0, w0, 3);
    chronos_write_sram(&h, 1, 0, w1, 3);
    chronos_write_sram(&h, 2, 0, w2, 3);
    chronos_write_csr(&h, CHRONOS_CSR_RUN_MASK, 0x07);
    for (int i = 0; i < 60; ++i) sc.tick(0x01);

    sc.mon = JitterMon{};
    sc.mon.enabled = true;
    chronos_hot_swap_lane(&h, 4, p_v2, 5, tx_v2, 1);
    for (int i = 0; i < 120; ++i) sc.tick(0x01);
    uint8_t rx_v2 = 0;
    chronos_pop_rx_burst(&h, 4, &rx_v2, 1);
    sc.mon.enabled = false;

    assert(rx_v2 == 0xA5);
    for (int l = 0; l < 3; ++l) {
        assert(sc.mon.edges[l] >= 40);
        assert(sc.mon.max_err[l] == 0);
    }

    std::printf(
        "OK [test_host_sdk_silicon] ALL C99 SDK calls verified on real 5-lane Verilated tt_um_chronos!\n"
        "   - 5x 256x32 SRAM write+readback (addr 0..3 & 255): PASS\n"
        "   - 3-byte READ_CSR / WRITE_CSR / CYC_LO: PASS\n"
        "   - Streaming burst POP_RX_FIFO [0x11, 0x22, 0x33]: PASS\n"
        "   - Live chronos_hot_swap_lane() -> 0xA5 with 0-cycle jitter across Lanes 0..2 (%llu/%llu/%llu edges)!\n",
        static_cast<unsigned long long>(sc.mon.edges[0]),
        static_cast<unsigned long long>(sc.mon.edges[1]),
        static_cast<unsigned long long>(sc.mon.edges[2]));
    return 0;
}
