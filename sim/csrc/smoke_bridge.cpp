#include "Vsmoke_lane.h"
#include "verilated.h"
#include <cstdint>

struct SimHandle {
    VerilatedContext ctx;
    Vsmoke_lane top;

    SimHandle() : ctx(), top(&ctx) {
        top.clk = 0;
        top.rst_n = 0;
        top.en = 0;
        top.in_bit = 0;
        top.od_mode = 0;
        top.tx_bit = 0;
        top.poly_cfg = 0;
        top.eval();
    }
};

struct SimOut {
    uint16_t cycle_cnt;
    uint16_t crc;
    uint8_t  pin_out;
    uint8_t  pin_oe;
};

static inline SimOut tick(Vsmoke_lane& top,
                          uint8_t rst_n,
                          uint8_t en,
                          uint8_t in_bit,
                          uint8_t od_mode,
                          uint8_t tx_bit,
                          uint16_t poly_cfg) {
    top.rst_n = rst_n;
    top.en = en;
    top.in_bit = in_bit;
    top.od_mode = od_mode;
    top.tx_bit = tx_bit;
    top.poly_cfg = poly_cfg;

    top.clk = 0;
    top.eval();
    top.clk = 1;
    top.eval();

    SimOut o;
    o.cycle_cnt = top.cycle_cnt;
    o.crc = top.crc;
    o.pin_out = top.pin_out;
    o.pin_oe = top.pin_oe;
    return o;
}

extern "C" {

SimHandle* sim_new() {
    return new SimHandle();
}

void sim_free(SimHandle* h) {
    delete h;
}

void sim_reset(SimHandle* h, uint32_t cycles) {
    for (uint32_t i = 0; i < cycles; ++i) {
        tick(h->top, 0, 0, 0, 0, 0, 0);
    }
}

SimOut sim_step(SimHandle* h,
                uint8_t en,
                uint8_t in_bit,
                uint8_t od_mode,
                uint8_t tx_bit,
                uint16_t poly_cfg) {
    return tick(h->top, 1, en, in_bit, od_mode, tx_bit, poly_cfg);
}

// High-throughput lockstep batch: runs Verilator + C++ reference oracle in-loop
// so Rust-FFI call overhead is amortized over millions of cycles.
// Returns 0 on pass, else (1-indexed failing cycle).
uint64_t sim_fuzz_batch(SimHandle* h, uint64_t seed, uint64_t cycles, uint16_t poly_cfg, uint64_t* out_crc_sink) {
    Vsmoke_lane& top = h->top;

    // Reset both DUT and oracle
    tick(top, 0, 0, 0, 0, 0, poly_cfg);
    uint16_t g_cnt = 0;
    uint16_t g_crc = 0xFFFF;
    uint8_t  g_out = 0;
    uint8_t  g_oe  = 0;

    uint64_t rng = seed ? seed : 0x9E3779B97F4A7C15ULL;
    for (uint64_t i = 1; i <= cycles; ++i) {
        // xorshift64*
        rng ^= rng >> 12;
        rng ^= rng << 25;
        rng ^= rng >> 27;
        uint64_t r = rng * 0x2545F4914F6CDD1DULL;

        uint8_t en      = (uint8_t)(r & 1);
        uint8_t in_bit  = (uint8_t)((r >> 1) & 1);
        uint8_t od_mode = (uint8_t)((r >> 2) & 1);
        uint8_t tx_bit  = (uint8_t)((r >> 3) & 1);

        SimOut o = tick(top, 1, en, in_bit, od_mode, tx_bit, poly_cfg);

        if (en) {
            uint8_t fb = ((g_crc >> 15) ^ in_bit) & 1;
            g_cnt = (uint16_t)(g_cnt + 1);
            g_crc = (uint16_t)((g_crc << 1) ^ (fb ? poly_cfg : 0));
            g_out = od_mode ? 0 : tx_bit;
            g_oe  = od_mode ? (uint8_t)(!tx_bit) : 1;
        } else {
            g_out = 0;
            g_oe  = 0;
        }

        if (o.cycle_cnt != g_cnt || o.crc != g_crc || o.pin_out != g_out || o.pin_oe != g_oe) {
            return i;
        }
    }
    *out_crc_sink = g_crc;
    return 0;
}

} // extern "C"
