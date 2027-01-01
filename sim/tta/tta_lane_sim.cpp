// Tiny binary-piped Verilator harness for `chronos_tta_lane` (1M lockstep + 11 flagships).
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <unistd.h>
#include "Vchronos_tta_lane.h"
#include "verilated.h"

#pragma pack(push, 1)
struct Cmd {
    uint8_t  op;       // 0=reset, 1=sram_wr, 2=tx_push, 3=rx_pop, 4=step, 5=quit
    uint8_t  u8_a;     // addr / tx_byte / run_en|(lane_rst<<1)|(xb_v<<2)
    uint8_t  pin_in;
    uint8_t  evt_in;
    uint16_t gcyc;
    uint16_t xb_data;
    uint32_t word;
};
struct Resp {
    uint8_t  pc;
    uint8_t  pin_out;
    uint8_t  pin_oe;
    uint8_t  od_mask;
    uint8_t  flags;    // halted|trapped<<1|tx_empty<<2|tx_full<<3|rx_empty<<4|rx_full<<5|xb_ack<<6|xb_ov<<7
    uint8_t  trap_code;
    uint8_t  evt_set;
    uint8_t  evt_clr;
    uint8_t  xb_dst;
    uint8_t  rx_byte;
    uint16_t xb_data;
};
#pragma pack(pop)

static inline void tick(Vchronos_tta_lane& dut) {
    dut.clk = 1;
    dut.eval();
    dut.clk = 0;
    dut.eval();
}

static inline void fill_resp(Vchronos_tta_lane& dut, Resp& r, uint8_t rx_byte) {
    r.pc = dut.pc_dbg;
    r.pin_out = dut.pin_out;
    r.pin_oe = dut.pin_oe;
    r.od_mask = dut.od_mask_out;
    r.flags = (dut.halted ? 1 : 0)
            | (dut.trapped ? 2 : 0)
            | (dut.tx_empty ? 4 : 0)
            | (dut.tx_full ? 8 : 0)
            | (dut.rx_empty ? 16 : 0)
            | (dut.rx_full ? 32 : 0)
            | (dut.xbar_in_ack ? 64 : 0)
            | (dut.xbar_out_valid ? 128 : 0);
    r.trap_code = dut.trap_code;
    r.evt_set = dut.evt_set;
    r.evt_clr = dut.evt_clr;
    r.xb_dst = dut.xbar_out_dst;
    r.rx_byte = rx_byte;
    r.xb_data = dut.xbar_out_data;
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vchronos_tta_lane dut;
    dut.clk = 0;
    dut.rst_n = 0;
    dut.lane_rst = 0;
    dut.run_en = 0;
    dut.global_cyc = 0;
    dut.host_sram_we = 0;
    dut.host_sram_re = 0;
    dut.host_sram_addr = 0;
    dut.host_sram_din = 0;
    dut.host_tx_we = 0;
    dut.host_tx_din = 0;
    dut.host_rx_re = 0;
    dut.evt_in = 0;
    dut.xbar_in_valid = 0;
    dut.xbar_in_data = 0;
    dut.pin_in = 0;
    dut.eval();

    // Unbuffered POSIX read() avoids stdio block-for-4096 deadlock!
    static uint8_t rawbuf[4096 * sizeof(Cmd)];
    static Resp outbuf[4096];
    size_t carry = 0;
    ssize_t got;
    while ((got = ::read(0, rawbuf + carry, sizeof(rawbuf) - carry)) > 0) {
        size_t total = carry + (size_t)got;
        size_t n = total / sizeof(Cmd);
        carry = total % sizeof(Cmd);
        const Cmd* inbuf = reinterpret_cast<const Cmd*>(rawbuf);
        size_t o = 0;
        for (size_t i = 0; i < n; ++i) {
            const Cmd& c = inbuf[i];
            if (c.op == 5) {
                if (o) {
                    const uint8_t* p = reinterpret_cast<const uint8_t*>(outbuf);
                    size_t rem = o * sizeof(Resp);
                    while (rem > 0) { ssize_t w = ::write(1, p, rem); if (w <= 0) break; p += w; rem -= (size_t)w; }
                }
                return 0;
            } else if (c.op == 0) { // hard reset
                dut.rst_n = 0;
                dut.run_en = 0;
                dut.lane_rst = 0;
                dut.host_sram_we = 0;
                dut.host_tx_we = 0;
                dut.host_rx_re = 0;
                dut.xbar_in_valid = 0;
                tick(dut); tick(dut);
                dut.rst_n = 1;
                tick(dut);
            } else if (c.op == 1) { // SRAM write
                dut.run_en = 0;
                dut.host_sram_we = 1;
                dut.host_sram_addr = c.u8_a;
                dut.host_sram_din = c.word;
                tick(dut);
                dut.host_sram_we = 0;
            } else if (c.op == 2) { // TX FIFO push
                dut.host_tx_we = 1;
                dut.host_tx_din = c.u8_a;
                tick(dut);
                dut.host_tx_we = 0;
            } else if (c.op == 3) { // RX FIFO pop (returns popped byte in Resp!)
                uint8_t b = dut.host_rx_dout;
                dut.host_rx_re = 1;
                tick(dut);
                dut.host_rx_re = 0;
                fill_resp(dut, outbuf[o++], b);
            } else if (c.op == 4 || c.op == 6) { // 1 cycle step (op=6 also pushes tx byte = word[7:0] concurrently!)
                dut.run_en = (c.u8_a & 1) ? 1 : 0;
                dut.lane_rst = (c.u8_a & 2) ? 1 : 0;
                dut.xbar_in_valid = (c.u8_a & 4) ? 1 : 0;
                dut.xbar_in_data = c.xb_data;
                dut.global_cyc = c.gcyc;
                dut.pin_in = c.pin_in;
                dut.evt_in = c.evt_in;
                if (c.op == 6) { dut.host_tx_we = 1; dut.host_tx_din = c.word & 0xFF; }
                tick(dut);
                dut.host_tx_we = 0;
                fill_resp(dut, outbuf[o++], dut.host_rx_dout);
            }
        }
        if (carry > 0) std::memmove(rawbuf, rawbuf + n * sizeof(Cmd), carry);
        if (o) {
            const uint8_t* p = reinterpret_cast<const uint8_t*>(outbuf);
            size_t rem = o * sizeof(Resp);
            while (rem > 0) { ssize_t w = ::write(1, p, rem); if (w <= 0) break; p += w; rem -= (size_t)w; }
        }
    }
    return 0;
}
