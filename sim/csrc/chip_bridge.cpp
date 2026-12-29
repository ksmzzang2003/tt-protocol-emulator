#include "Vtt_um_chronos.h"
#include "verilated.h"
#include <cstdint>

struct ChipHandle {
    VerilatedContext ctx;
    Vtt_um_chronos top;

    ChipHandle() : ctx(), top(&ctx) {
        top.ena = 1;
        top.clk = 0;
        top.rst_n = 0;
        top.ui_in = 0x01; // CS_N = 1 (deasserted)
        top.uio_in = 0;
        top.eval();
    }
};

struct ChipOut {
    uint8_t uo_out;
    uint8_t uio_out;
    uint8_t uio_oe;
};

static inline ChipOut tick_chip(Vtt_um_chronos& top, uint8_t rst_n, uint8_t ui_in, uint8_t uio_in) {
    top.rst_n = rst_n;
    top.ui_in = ui_in;
    top.uio_in = uio_in;
    top.clk = 0;
    top.eval();
    top.clk = 1;
    top.eval();
    ChipOut o;
    o.uo_out = top.uo_out;
    o.uio_out = top.uio_out;
    o.uio_oe = top.uio_oe;
    return o;
}

extern "C" {

ChipHandle* chip_new() { return new ChipHandle(); }
void chip_free(ChipHandle* h) { delete h; }

void chip_reset(ChipHandle* h, uint32_t cycles) {
    for (uint32_t i = 0; i < cycles; ++i) {
        tick_chip(h->top, 0, 0x01, 0);
    }
}

ChipOut chip_step(ChipHandle* h, uint8_t ui_in, uint8_t uio_in) {
    return tick_chip(h->top, 1, ui_in, uio_in);
}

uint64_t chip_bench_cycles(ChipHandle* h, uint64_t cycles) {
    uint64_t acc = 0;
    for (uint64_t i = 0; i < cycles; ++i) {
        ChipOut o = tick_chip(h->top, 1, 0x01, (uint8_t)(i & 0xFF));
        acc ^= o.uo_out ^ o.uio_out;
    }
    return acc;
}

} // extern "C"
