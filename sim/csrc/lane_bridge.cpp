#include "Vchronos_lane.h"
#include "verilated.h"
#include <cstdint>

struct LaneHandle {
    VerilatedContext ctx;
    Vchronos_lane top;

    LaneHandle() : ctx(), top(&ctx) {
        top.clk = 0;
        top.rst_n = 0;
        top.lane_rst = 0;
        top.run_en = 0;
        top.global_cyc = 0;
        top.host_sram_we = 0;
        top.host_sram_re = 0;
        top.host_sram_addr = 0;
        top.host_sram_din = 0;
        top.host_tx_we = 0;
        top.host_tx_din = 0;
        top.host_rx_re = 0;
        top.evt_in = 0;
        top.xbar_in_valid = 0;
        top.xbar_in_data = 0;
        top.pin_in = 0;
        top.eval();
    }
};

struct LaneSnapC {
    uint32_t osr;
    uint32_t isr;
    uint32_t lfsr;
    uint16_t r0;
    uint16_t r1;
    uint16_t r2;
    uint16_t r3;
    uint8_t  pc;
    uint8_t  rlc_cnt;
    uint8_t  rlc_hit;
    uint8_t  pin_out;
    uint8_t  pin_oe;
    uint8_t  halted;
    uint8_t  trapped;
    uint8_t  trap_code;
    uint8_t  tx_empty;
    uint8_t  rx_empty;
    uint8_t  host_rx_dout;
    uint8_t  evt_set;
    uint8_t  evt_clr;
    uint8_t  xbar_out_valid;
    uint8_t  xbar_out_dst;
    uint16_t xbar_out_data;
    uint8_t  xbar_in_ack;
};

static inline void pulse_clk(Vchronos_lane& top) {
    top.clk = 0;
    top.eval();
    top.clk = 1;
    top.eval();
}

static inline LaneSnapC snap(Vchronos_lane& top) {
    LaneSnapC s;
    s.osr = top.osr_dbg;
    s.isr = top.isr_dbg;
    s.lfsr = top.lfsr_dbg;
    s.r0 = top.r0_dbg;
    s.r1 = top.r1_dbg;
    s.r2 = top.r2_dbg;
    s.r3 = top.r3_dbg;
    s.pc = top.pc_dbg;
    s.rlc_cnt = top.rlc_cnt_dbg;
    s.rlc_hit = top.rlc_hit_dbg;
    s.pin_out = top.pin_out;
    s.pin_oe = top.pin_oe;
    s.halted = top.halted;
    s.trapped = top.trapped;
    s.trap_code = top.trap_code;
    s.tx_empty = top.tx_empty;
    s.rx_empty = top.rx_empty;
    s.host_rx_dout = top.host_rx_dout;
    s.evt_set = top.evt_set;
    s.evt_clr = top.evt_clr;
    s.xbar_out_valid = top.xbar_out_valid;
    s.xbar_out_dst = top.xbar_out_dst;
    s.xbar_out_data = top.xbar_out_data;
    s.xbar_in_ack = top.xbar_in_ack;
    return s;
}

extern "C" {

LaneHandle* lane_new() { return new LaneHandle(); }
void lane_free(LaneHandle* h) { delete h; }

void lane_reset(LaneHandle* h, uint32_t cycles) {
    h->top.rst_n = 0;
    h->top.run_en = 0;
    h->top.host_sram_we = 0;
    h->top.host_sram_re = 0;
    h->top.host_tx_we = 0;
    h->top.host_rx_re = 0;
    for (uint32_t i = 0; i < cycles; ++i) pulse_clk(h->top);
    h->top.rst_n = 1;
}

void lane_write_sram(LaneHandle* h, uint8_t addr, uint32_t word) {
    h->top.run_en = 0;
    h->top.host_sram_we = 1;
    h->top.host_sram_re = 0;
    h->top.host_sram_addr = addr;
    h->top.host_sram_din = word;
    pulse_clk(h->top);
    h->top.host_sram_we = 0;
}

LaneSnapC lane_step(LaneHandle* h,
                    uint8_t  run_en,
                    uint16_t global_cyc,
                    uint8_t  pin_in,
                    uint8_t  evt_in,
                    uint8_t  xbar_in_valid,
                    uint16_t xbar_in_data,
                    uint8_t  host_tx_we,
                    uint8_t  host_tx_din,
                    uint8_t  host_rx_re) {
    h->top.run_en = run_en;
    h->top.global_cyc = global_cyc;
    h->top.pin_in = pin_in;
    h->top.evt_in = evt_in;
    h->top.xbar_in_valid = xbar_in_valid;
    h->top.xbar_in_data = xbar_in_data;
    h->top.host_tx_we = host_tx_we;
    h->top.host_tx_din = host_tx_din;
    h->top.host_rx_re = host_rx_re;
    pulse_clk(h->top);
    return snap(h->top);
}

} // extern "C"
