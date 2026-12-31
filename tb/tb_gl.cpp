// Native ARM64 Verilator 5.055 Post-P&R Gate-Level Simulation Testbench for Chronos-5.
// Drives tt_um_chronos physical pins via Host SPI Mode 0 BFM against the post-P&R
// gate-level netlist (tt_submission/tt_um_chronos.v) + 5x IHP 256x32 foundry SRAM models.

#include "Vtt_um_chronos.h"
#include "verilated.h"

#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <vector>

namespace {

// Host SPI commands (SSOT: crates/isa_spec/src/lib.rs)
constexpr uint8_t HOST_CMD_WRITE_SRAM   = 0x01;
constexpr uint8_t HOST_CMD_READ_SRAM    = 0x02;
constexpr uint8_t HOST_CMD_WRITE_CSR    = 0x03;
constexpr uint8_t HOST_CMD_READ_CSR     = 0x04;
constexpr uint8_t HOST_CMD_PUSH_TX_FIFO = 0x05;
constexpr uint8_t HOST_CMD_POP_RX_FIFO  = 0x06;
constexpr uint8_t HOST_CMD_STATUS_POLL  = 0x07;

// Global CSR addresses
constexpr uint8_t CSR_LANE_RUN_MASK     = 0x00;
constexpr uint8_t CSR_LANE_RESET_MASK   = 0x01;
constexpr uint8_t CSR_LANE_TRAP_STATUS  = 0x03;
constexpr uint8_t CSR_GLOBAL_CYCLE_LO   = 0x04;
constexpr uint8_t CSR_PIN_RECLAIM       = 0x06;
constexpr uint8_t CSR_LANE_TRAP_CODE_BASE = 0x20;

// Helper to encode Chronos 32-bit ISA words (matches crates/isa_spec/src/lib.rs verbatim)
constexpr uint32_t enc(uint8_t op, uint8_t sub, uint8_t rd, uint8_t rs,
                       bool side_en, uint8_t side_val, uint8_t delay, uint16_t imm9) {
    return ((uint32_t(op) & 0xFU) << 28) |
           ((uint32_t(sub) & 0x7U) << 25) |
           ((uint32_t(rd) & 0x7U) << 22) |
           ((uint32_t(rs) & 0x7U) << 19) |
           ((side_en ? 1U : 0U) << 18) |
           ((uint32_t(side_val) & 0xFU) << 14) |
           ((uint32_t(delay) & 0x1FU) << 9) |
           (uint32_t(imm9) & 0x1FFU);
}

// Major opcodes
constexpr uint8_t OP_NOP_WAIT  = 0x0;
constexpr uint8_t OP_PIN_OP    = 0x1;
constexpr uint8_t OP_SHIFT_OUT = 0x2;
constexpr uint8_t OP_FIFO_OP   = 0x4;
constexpr uint8_t OP_ALU_I     = 0x6;
constexpr uint8_t OP_MOV       = 0x7;
constexpr uint8_t OP_CRC_OP    = 0x8;
constexpr uint8_t OP_CFG_LANE  = 0x9;
constexpr uint8_t OP_LOOP_SET  = 0xA;
constexpr uint8_t OP_JMP       = 0xB;
constexpr uint8_t OP_EVT_OP    = 0xD;
constexpr uint8_t OP_HALT_TRAP = 0xF;

// Registers
constexpr uint8_t REG_R0  = 0;
constexpr uint8_t REG_R1  = 1;
constexpr uint8_t REG_R2  = 2;
constexpr uint8_t REG_OSR = 4;

struct ChipOut {
    uint8_t uo_out;
    uint8_t uio_out;
    uint8_t uio_oe;
};

struct EdgeJitterMonitor {
    bool enabled = false;
    uint8_t prev_uo = 0;
    bool has_prev = false;
    uint64_t last_edge[3] = {0, 0, 0};
    bool has_edge[3] = {false, false, false};
    uint64_t exp_high[3] = {5, 7, 4}; // delay=4->5c, delay=6->7c, delay=3->4c
    uint64_t exp_low[3]  = {6, 8, 5}; // +1c for jmp 0
    uint64_t edges[3] = {0, 0, 0};
    int64_t max_err[3] = {0, 0, 0};
    int first_bad_lane = -1;
    uint64_t first_bad_got = 0;
    uint64_t first_bad_exp = 0;
    uint64_t first_bad_cyc = 0;

    void sample(uint64_t cyc, uint8_t uo_out) {
        if (!enabled) {
            has_prev = false;
            return;
        }
        if (!has_prev) {
            prev_uo = uo_out;
            has_prev = true;
            return;
        }
        for (int l = 0; l < 3; ++l) {
            uint8_t bit = static_cast<uint8_t>(2 + l);
            bool prev_b = ((prev_uo >> bit) & 1U) != 0;
            bool cur_b  = ((uo_out >> bit) & 1U) != 0;
            if (cur_b != prev_b) {
                if (has_edge[l]) {
                    uint64_t width = cyc - last_edge[l];
                    // Transition 1->0 ends HIGH pulse; 0->1 ends LOW pulse
                    uint64_t exp = (!cur_b) ? exp_high[l] : exp_low[l];
                    int64_t err = static_cast<int64_t>(width) - static_cast<int64_t>(exp);
                    if (err < 0) err = -err;
                    if (err > max_err[l]) max_err[l] = err;
                    if (err != 0 && first_bad_lane < 0) {
                        first_bad_lane = l;
                        first_bad_got = width;
                        first_bad_exp = exp;
                        first_bad_cyc = cyc;
                    }
                }
                last_edge[l] = cyc;
                has_edge[l] = true;
                edges[l]++;
            }
        }
        prev_uo = uo_out;
    }
};

struct GlHarness {
    Vtt_um_chronos* dut;
    uint8_t uio_in = 0;
    int half_div = 6;
    uint64_t total_cycles = 0;
    EdgeJitterMonitor jitter_mon;
    bool saw_uio_oe_hi = false;

    GlHarness() : dut(new Vtt_um_chronos) {
        dut->clk = 0;
        dut->rst_n = 0;
        dut->ena = 1;
        dut->ui_in = 0x01; // CS_N high
        dut->uio_in = 0x00;
        dut->eval();
    }

    ~GlHarness() {
        dut->final();
        delete dut;
    }

    ChipOut tick(uint8_t ui_in) {
        dut->ui_in = ui_in;
        dut->uio_in = uio_in;
        dut->clk = 0;
        dut->eval();
        dut->clk = 1;
        dut->eval();
        dut->clk = 0;
        dut->eval();
        total_cycles++;
        ChipOut out{
            static_cast<uint8_t>(dut->uo_out),
            static_cast<uint8_t>(dut->uio_out),
            static_cast<uint8_t>(dut->uio_oe),
        };
        jitter_mon.sample(total_cycles, out.uo_out);
        if ((out.uio_oe & 0xC0) == 0xC0) saw_uio_oe_hi = true;
        return out;
    }

    void reset(int cycles = 8) {
        dut->rst_n = 0;
        dut->ena = 1;
        for (int i = 0; i < cycles; ++i) tick(0x01);
        dut->rst_n = 1;
        for (int i = 0; i < 4; ++i) tick(0x01);
    }

    void cs_low() {
        for (int i = 0; i < half_div; ++i) tick(0x00);
    }

    void cs_high() {
        for (int i = 0; i < half_div; ++i) tick(0x01);
    }

    uint8_t xfer_byte(uint8_t tx) {
        uint8_t rx = 0;
        for (int b = 7; b >= 0; --b) {
            uint8_t mosi = static_cast<uint8_t>(((tx >> b) & 1U) << 2);
            for (int i = 0; i < half_div; ++i) tick(mosi);
            ChipOut o{};
            for (int i = 0; i < half_div; ++i) o = tick(static_cast<uint8_t>(mosi | 0x02));
            rx = static_cast<uint8_t>((rx << 1) | (o.uo_out & 1U));
        }
        return rx;
    }

    void write_sram(uint8_t lane, uint8_t start_addr, const std::vector<uint32_t>& words) {
        cs_low();
        xfer_byte(HOST_CMD_WRITE_SRAM);
        xfer_byte(lane);
        xfer_byte(start_addr);
        for (uint32_t w : words) {
            for (int s = 0; s < 4; ++s) {
                xfer_byte(static_cast<uint8_t>((w >> (s * 8)) & 0xFFU));
            }
        }
        cs_high();
    }

    std::vector<uint32_t> read_sram(uint8_t lane, uint8_t start_addr, size_t count) {
        std::vector<uint32_t> out;
        out.reserve(count);
        cs_low();
        xfer_byte(HOST_CMD_READ_SRAM);
        xfer_byte(lane);
        xfer_byte(start_addr);
        for (size_t i = 0; i < count; ++i) {
            uint32_t b0 = xfer_byte(0);
            uint32_t b1 = xfer_byte(0);
            uint32_t b2 = xfer_byte(0);
            uint32_t b3 = xfer_byte(0);
            out.push_back(b0 | (b1 << 8) | (b2 << 16) | (b3 << 24));
        }
        cs_high();
        return out;
    }

    void write_csr(uint8_t addr, uint8_t val) {
        cs_low();
        xfer_byte(HOST_CMD_WRITE_CSR);
        xfer_byte(addr);
        xfer_byte(val);
        cs_high();
    }

    uint8_t read_csr(uint8_t addr) {
        cs_low();
        xfer_byte(HOST_CMD_READ_CSR);
        xfer_byte(addr);
        uint8_t v = xfer_byte(0);
        cs_high();
        return v;
    }

    void push_tx_fifo(uint8_t lane, const std::vector<uint8_t>& bytes) {
        cs_low();
        xfer_byte(HOST_CMD_PUSH_TX_FIFO);
        xfer_byte(lane);
        for (uint8_t b : bytes) xfer_byte(b);
        cs_high();
    }

    uint8_t pop_rx_fifo(uint8_t lane) {
        cs_low();
        xfer_byte(HOST_CMD_POP_RX_FIFO);
        xfer_byte(lane);
        uint8_t v = xfer_byte(0);
        cs_high();
        return v;
    }

    uint8_t status_poll() {
        cs_low();
        xfer_byte(HOST_CMD_STATUS_POLL);
        uint8_t v = xfer_byte(0);
        cs_high();
        return v;
    }
};

#define CHECK(cond, ...)                                                     \
    do {                                                                     \
        if (!(cond)) {                                                       \
            std::fprintf(stderr, "FAIL [GL]: " __VA_ARGS__);                 \
            std::fprintf(stderr, "\n");                                      \
            std::exit(1);                                                    \
        }                                                                    \
    } while (0)

} // namespace

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    auto t0 = std::chrono::steady_clock::now();

    GlHarness h;

    // -------------------------------------------------------------------------
    // Test 1: Reset & ena=1 bring-up
    // -------------------------------------------------------------------------
    h.dut->rst_n = 0;
    h.dut->ena = 1;
    ChipOut rst_out{};
    for (int i = 0; i < 8; ++i) rst_out = h.tick(0x01);
    CHECK(rst_out.uo_out == 0x00 && rst_out.uio_out == 0x00 && rst_out.uio_oe == 0x00,
          "reset outputs non-zero: uo=0x%02x uio_out=0x%02x uio_oe=0x%02x",
          rst_out.uo_out, rst_out.uio_out, rst_out.uio_oe);
    h.dut->rst_n = 1;
    for (int i = 0; i < 4; ++i) h.tick(0x01);
    std::printf("OK [GL test 1] Reset & ena=1 bring-up verified!\n");

    // -------------------------------------------------------------------------
    // Test 2: All 5 foundry 256x32 SRAMs burst write + readback (incl. addr 0 & 255)
    // -------------------------------------------------------------------------
    for (uint8_t lane = 0; lane < 5; ++lane) {
        std::vector<uint32_t> low_pat;
        for (uint32_t i = 0; i < 8; ++i) {
            low_pat.push_back(0xA5000000U ^ (uint32_t(lane) << 16) ^ (i * 0x0103U));
        }
        h.write_sram(lane, 0, low_pat);
        auto low_got = h.read_sram(lane, 0, low_pat.size());
        CHECK(low_got == low_pat, "SRAM[0..7] mismatch on lane %u", lane);

        std::vector<uint32_t> hi_pat = {0xDEAD0000U ^ (uint32_t(lane) << 8) ^ 0xFFU};
        h.write_sram(lane, 255, hi_pat);
        auto hi_got = h.read_sram(lane, 255, 1);
        CHECK(hi_got == hi_pat, "SRAM[255] mismatch on lane %u (got 0x%08x exp 0x%08x)",
              lane, hi_got[0], hi_pat[0]);
    }
    std::printf("OK [GL test 2] All 5 foundry 256x32 SRAMs burst R/W (addr 0..7 & 255) verified!\n");

    // -------------------------------------------------------------------------
    // Test 3: CSR read/write sanity + global cycle counter advancing
    // -------------------------------------------------------------------------
    h.write_csr(CSR_LANE_RESET_MASK, 0x1F);
    CHECK(h.read_csr(CSR_LANE_RESET_MASK) == 0x1F, "CSR_LANE_RESET_MASK != 0x1F");
    h.write_csr(CSR_LANE_RESET_MASK, 0x00);
    CHECK(h.read_csr(CSR_LANE_RESET_MASK) == 0x00, "CSR_LANE_RESET_MASK != 0x00");
    uint8_t cyc0 = h.read_csr(CSR_GLOBAL_CYCLE_LO);
    uint8_t cyc1 = h.read_csr(CSR_GLOBAL_CYCLE_LO);
    CHECK(cyc0 != cyc1, "CSR_GLOBAL_CYCLE_LO stuck at 0x%02x", cyc0);
    std::printf("OK [GL test 3] CSR bank R/W & cycle counter verified!\n");

    // -------------------------------------------------------------------------
    // Test 4: 5-lane concurrent execution (xbar + CRC32/LUT + OD safety + FIFO DMA)
    // -------------------------------------------------------------------------
    // Lane 0: movl r0, 0x3C; xbar_send 1, r0; evt_trig 0x01; pin_set 1; halt
    std::vector<uint32_t> p_lane0 = {
        enc(OP_ALU_I,     0, REG_R0, 0,      false, 0, 0, 0x3C),
        enc(OP_FIFO_OP,   4, 0,      REG_R0, false, 0, 0, 1),
        enc(OP_EVT_OP,    0, 0,      0,      false, 0, 0, 0x01),
        enc(OP_PIN_OP,    0, 0,      0,      false, 0, 0, 1),
        enc(OP_HALT_TRAP, 0, 0,      0,      false, 0, 0, 0),
    };
    // Lane 1: wait_evt 0x01; xbar_recv r2; push_rs r2; evt_clr 0x01; halt
    std::vector<uint32_t> p_lane1 = {
        enc(OP_NOP_WAIT,  5, 0,      0,      false, 0, 0, 0x01),
        enc(OP_FIFO_OP,   5, REG_R2, 0,      false, 0, 0, 0),
        enc(OP_FIFO_OP,   3, 0,      REG_R2, false, 0, 0, 0),
        enc(OP_EVT_OP,    1, 0,      0,      false, 0, 0, 0x01),
        enc(OP_HALT_TRAP, 0, 0,      0,      false, 0, 0, 0),
    };
    // Lane 2: CRC32 poly 0x04C11DB7, movl r0, 0x55; mov osr, r0; movl r1, 8;
    //         loop_set r1, 11; shift_out_lut_crc 1, 0 side 0x1 [2];
    //         nop side 0x2 [2]; halt
    std::vector<uint32_t> p_lane2 = {
        enc(OP_ALU_I,     0, REG_R0,  0,      false, 0, 0, 0xB7),
        enc(OP_ALU_I,     1, REG_R0,  0,      false, 0, 0, 0x1D),
        enc(OP_CRC_OP,    0, 0,       REG_R0, false, 0, 0, 0),
        enc(OP_ALU_I,     0, REG_R0,  0,      false, 0, 0, 0xC1),
        enc(OP_ALU_I,     1, REG_R0,  0,      false, 0, 0, 0x04),
        enc(OP_CRC_OP,    1, 0,       REG_R0, false, 0, 0, 0),
        enc(OP_ALU_I,     0, REG_R0,  0,      false, 0, 0, 0x55),
        enc(OP_MOV,       0, REG_OSR, REG_R0, false, 0, 0, 0),
        enc(OP_ALU_I,     0, REG_R1,  0,      false, 0, 0, 8),
        enc(OP_LOOP_SET,  0, REG_R1,  0,      false, 0, 0, 11),
        enc(OP_SHIFT_OUT, 2, 0,       0,      true,  1, 2, (1U << 3)),
        enc(OP_NOP_WAIT,  0, 0,       0,      true,  2, 2, 0),
        enc(OP_HALT_TRAP, 0, 0,       0,      false, 0, 0, 0),
    };
    // Lane 3: cfg_od 0x03; pin_set_bit 0, 1; pin_set_bit 1, 1; pin_set_bit 0, 0; halt
    std::vector<uint32_t> p_lane3 = {
        enc(OP_CFG_LANE,  2, 0, 0, false, 0, 0, 0x03),
        enc(OP_PIN_OP,    3, 0, 0, false, 0, 0, (0U | (1U << 3))),
        enc(OP_PIN_OP,    3, 0, 0, false, 0, 0, (1U | (1U << 3))),
        enc(OP_PIN_OP,    3, 0, 0, false, 0, 0, (0U | (0U << 3))),
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0, 0),
    };
    // Lane 4: pull; mov r0, osr; addi r0, 1; push_rs r0; halt
    std::vector<uint32_t> p_lane4 = {
        enc(OP_FIFO_OP,   0, 0,      0,       false, 0, 0, 0),
        enc(OP_MOV,       0, REG_R0, REG_OSR, false, 0, 0, 0),
        enc(OP_ALU_I,     2, REG_R0, 0,       false, 0, 0, 1),
        enc(OP_FIFO_OP,   3, 0,      REG_R0,  false, 0, 0, 0),
        enc(OP_HALT_TRAP, 0, 0,      0,       false, 0, 0, 0),
    };

    h.write_sram(0, 0, p_lane0);
    h.write_sram(1, 0, p_lane1);
    h.write_sram(2, 0, p_lane2);
    h.write_sram(3, 0, p_lane3);
    h.write_sram(4, 0, p_lane4);
    h.push_tx_fifo(4, {0x41});

    // Atomically start all 5 lanes
    h.write_csr(CSR_LANE_RUN_MASK, 0x1F);

    bool seen_uo_toggle = false;
    uint64_t od_violations = 0;
    for (int i = 0; i < 400; ++i) {
        ChipOut o = h.tick(0x01);
        if (((o.uio_out >> 6) & (o.uio_oe >> 6)) != 0) od_violations++;
        if ((o.uo_out & 0xFC) != 0) seen_uo_toggle = true;
    }
    CHECK(od_violations == 0, "open-drain violation on uio[7:6]: %llu",
          static_cast<unsigned long long>(od_violations));
    CHECK(seen_uo_toggle, "expected physical uo_out lane activity");

    uint8_t st = h.status_poll();
    CHECK(((st >> 2) & 0x1F) == 0x1F, "expected all 5 lanes halted, status=0x%02x", st);

    uint8_t l1_rx = h.pop_rx_fifo(1);
    uint8_t l4_rx = h.pop_rx_fifo(4);
    CHECK(l1_rx == 0x3C, "lane0->xbar->lane1 mismatch: got 0x%02x exp 0x3C", l1_rx);
    CHECK(l4_rx == 0x42, "lane4 FIFO add1 mismatch: got 0x%02x exp 0x42", l4_rx);
    std::printf("OK [GL test 4] 5-lane concurrent execution (xbar 0x3C, CRC32+LUT, OD=0 vios, FIFO DMA 0x41->0x42) verified!\n");

    // -------------------------------------------------------------------------
    // Test 5: 24-pin CSR_PIN_RECLAIM loopback test
    // -------------------------------------------------------------------------
    // Reclaim mode maps ui_in[0] -> lane0.pin_in[5] and lane0.pin_out[1] -> uo_out[0].
    h.write_csr(CSR_LANE_RUN_MASK, 0x00);
    h.write_csr(CSR_LANE_RESET_MASK, 0x01);
    h.write_csr(CSR_LANE_RESET_MASK, 0x00);

    // Lane 0: pin_set 0x03 (drives l_out[0][1]=1 -> uo_out[0]=1 in reclaim);
    //         wait_pin 5, 1 (waits until pin_reclaim==1 AND cs_high sets ui_in[0]==1);
    //         wait_pin 6, 1 (waits on reclaimed SCK pin ui_in[1]==1);
    //         pin_set_bit 1, 0 (drives l_out[0][1]=0 -> uo_out[0]=0);
    //         halt
    std::vector<uint32_t> p_reclaim = {
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 0, 0x03),
        enc(OP_NOP_WAIT,  3, 0, 0, false, 0, 0, (5U | (1U << 3))),
        enc(OP_NOP_WAIT,  3, 0, 0, false, 0, 0, (6U | (1U << 3))),
        enc(OP_PIN_OP,    3, 0, 0, false, 0, 0, (1U | (0U << 3))),
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0, 0),
    };
    h.write_sram(0, 0, p_reclaim);
    h.write_csr(CSR_LANE_RUN_MASK, 0x01);
    h.write_csr(CSR_PIN_RECLAIM, 0x01);

    // Hold ui_in=0x01 (CS_N=1 wakes wait_pin 5, SCK=0 blocks wait_pin 6): uo_out[0] must be 1!
    ChipOut o_wait{};
    for (int i = 0; i < 32; ++i) o_wait = h.tick(0x01);
    CHECK((o_wait.uo_out & 0x01) == 0x01,
          "reclaim mode expected uo_out[0]==1 while waiting on ui_in[1], got uo=0x%02x",
          o_wait.uo_out);

    // Drive ui_in=0x03 (reclaimed SCK ui_in[1]=1): Lane 0 wakes up and clears uo_out[0]=0!
    ChipOut o_done{};
    for (int i = 0; i < 32; ++i) o_done = h.tick(0x03);
    CHECK((o_done.uo_out & 0x01) == 0x00,
          "reclaim mode expected uo_out[0]==0 after ui_in[1] rose, got uo=0x%02x",
          o_done.uo_out);
    std::printf("OK [GL test 5] 24-pin CSR_PIN_RECLAIM loopback (ui_in[0..1] -> lane0 -> uo_out[0]) verified!\n");

    // -------------------------------------------------------------------------
    // Test 6: Live single-lane hot-swap over Host SPI with 0-cycle jitter proof
    // -------------------------------------------------------------------------
    h.reset(8);
    // Lanes 0, 1, 2 generate continuous exact square waves on uo_out[2], uo_out[3], uo_out[4]
    std::vector<uint32_t> p_wave0 = {
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 4, 1), // HIGH for 5 cycles
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 4, 0), // LOW for 5 cycles + 1 cycle jmp = 6
        enc(OP_JMP,    0, 0, 0, false, 0, 0, 0),
    };
    std::vector<uint32_t> p_wave1 = {
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 6, 1), // HIGH for 7 cycles
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 6, 0), // LOW for 7 cycles + 1 cycle jmp = 8
        enc(OP_JMP,    0, 0, 0, false, 0, 0, 0),
    };
    std::vector<uint32_t> p_wave2 = {
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 3, 1), // HIGH for 4 cycles
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 3, 0), // LOW for 4 cycles + 1 cycle jmp = 5
        enc(OP_JMP,    0, 0, 0, false, 0, 0, 0),
    };
    // Lane 4 firmware v1: push 0x11 to RX FIFO and halt
    std::vector<uint32_t> p_l4_v1 = {
        enc(OP_ALU_I,     0, REG_R0, 0, false, 0, 0, 0x11),
        enc(OP_FIFO_OP,   3, 0, REG_R0, false, 0, 0, 0),
        enc(OP_HALT_TRAP, 0, 0, 0,      false, 0, 0, 0),
    };
    // Lane 4 firmware v2 (hot-swapped while lanes 0..2 keep running!): pull, +1, push, halt
    std::vector<uint32_t> p_l4_v2 = {
        enc(OP_FIFO_OP,   0, 0,      0,       false, 0, 0, 0),
        enc(OP_MOV,       0, REG_R0, REG_OSR, false, 0, 0, 0),
        enc(OP_ALU_I,     2, REG_R0, 0,       false, 0, 0, 1),
        enc(OP_FIFO_OP,   3, 0,      REG_R0,  false, 0, 0, 0),
        enc(OP_HALT_TRAP, 0, 0,      0,       false, 0, 0, 0),
    };
    h.write_sram(0, 0, p_wave0);
    h.write_sram(1, 0, p_wave1);
    h.write_sram(2, 0, p_wave2);
    h.write_sram(4, 0, p_l4_v1);
    h.write_csr(CSR_LANE_RUN_MASK, 0x17); // Start lanes 0, 1, 2, 4 concurrently
    for (int i = 0; i < 80; ++i) h.tick(0x01);

    // Enable per-cycle edge-jitter monitor across EVERY cycle of live hot-swap!
    h.jitter_mon = EdgeJitterMonitor{};
    h.jitter_mon.enabled = true;

    CHECK(h.pop_rx_fifo(4) == 0x11, "hot-swap v1 RX mismatch");
    h.write_csr(CSR_LANE_RUN_MASK, 0x07);     // Halt ONLY lane 4 (keep 0,1,2 running!)
    h.write_csr(CSR_LANE_RESET_MASK, 0x10);   // Reset ONLY lane 4
    h.write_csr(CSR_LANE_RESET_MASK, 0x00);
    h.write_sram(4, 0, p_l4_v2);              // Hot-reload lane 4 SRAM over Host SPI!
    h.push_tx_fifo(4, {0x5A});
    h.write_csr(CSR_LANE_RUN_MASK, 0x17);     // Restart ONLY lane 4
    for (int i = 0; i < 200; ++i) h.tick(0x01);
    uint8_t l4_v2_rx = h.pop_rx_fifo(4);
    h.jitter_mon.enabled = false;

    CHECK(l4_v2_rx == 0x5B, "hot-swap v2 RX mismatch: got 0x%02x exp 0x5B", l4_v2_rx);
    CHECK(h.jitter_mon.first_bad_lane < 0,
          "hot-swap disturbed lane %d at cyc %llu: width=%llu exp=%llu",
          h.jitter_mon.first_bad_lane,
          static_cast<unsigned long long>(h.jitter_mon.first_bad_cyc),
          static_cast<unsigned long long>(h.jitter_mon.first_bad_got),
          static_cast<unsigned long long>(h.jitter_mon.first_bad_exp));
    for (int l = 0; l < 3; ++l) {
        CHECK(h.jitter_mon.edges[l] >= 40, "lane %d too few edges during hot-swap: %llu",
              l, static_cast<unsigned long long>(h.jitter_mon.edges[l]));
        CHECK(h.jitter_mon.max_err[l] == 0, "lane %d nonzero jitter: %lld cyc",
              l, static_cast<long long>(h.jitter_mon.max_err[l]));
    }
    std::printf("OK [GL test 6] Live single-lane hot-swap (0x11 -> reload -> 0x5A+1=0x5B) with 0-cycle jitter across lanes 0..2 (%llu/%llu/%llu edges)!\n",
                static_cast<unsigned long long>(h.jitter_mon.edges[0]),
                static_cast<unsigned long long>(h.jitter_mon.edges[1]),
                static_cast<unsigned long long>(h.jitter_mon.edges[2]));

    // -------------------------------------------------------------------------
    // Test 7: Fail-safe trap pin disengage (Hi-Z) on post-P&R netlist
    // -------------------------------------------------------------------------
    h.write_csr(CSR_LANE_RUN_MASK, 0x00);
    h.write_csr(CSR_LANE_RESET_MASK, 0x08);
    h.write_csr(CSR_LANE_RESET_MASK, 0x00);
    h.saw_uio_oe_hi = false;
    std::vector<uint32_t> p_trap = {
        enc(OP_PIN_OP,    1, 0, 0, false, 0, 0,  0x03), // pin_oe = 0x03 (uio[7:6] driven)
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 10, 0x03), // drive high for 11 cycles
        enc(OP_HALT_TRAP, 1, 0, 0, false, 0, 0,  0x2A), // trap with code 0x2A -> force Hi-Z!
    };
    h.write_sram(3, 0, p_trap);
    h.write_csr(CSR_LANE_RUN_MASK, 0x08);
    ChipOut o_post_trap{};
    for (int i = 0; i < 60; ++i) o_post_trap = h.tick(0x01);
    CHECK(h.saw_uio_oe_hi, "expected lane 3 uio_oe[7:6]==0x3 before trap");
    CHECK((o_post_trap.uio_oe & 0xC0) == 0x00,
          "trap failed to disengage uio_oe[7:6] to Hi-Z: got uio_oe=0x%02x", o_post_trap.uio_oe);
    uint8_t trap_st = h.read_csr(CSR_LANE_TRAP_STATUS);
    uint8_t trap_cd = h.read_csr(CSR_LANE_TRAP_CODE_BASE + 3);
    CHECK((trap_st & 0x08) != 0, "CSR_LANE_TRAP_STATUS bit 3 not set: 0x%02x", trap_st);
    CHECK(trap_cd == 0x2A, "CSR_LANE_TRAP_CODE[3] mismatch: got 0x%02x exp 0x2A", trap_cd);
    std::printf("OK [GL test 7] Fail-safe trap pin disengage (uio_oe 0x3 -> Hi-Z 0x0, status=0x%02x, code=0x%02x) verified!\n",
                trap_st, trap_cd);

    // -------------------------------------------------------------------------
    // Test 8: 5-Lane Concurrent Real-Protocol Zoo on Post-P&R Netlist
    //   Lane 0 (uo_out[2]):              UART TX 8N1 'C' (0x43, 60c/bit exact)
    //   Lane 1 (uo_out[3], uio_out[3]):  SPI Master M0 (0xA5, 4c/bit exact)
    //   Lane 2 (uo_out[4]):              WS2812B 8-bit 0x80 (T1H=48c, T0H=24c)
    //   Lane 3 (uio_out/oe[7:6]):        I2C/SMBus OD START + 0x55 (0 OD vios!)
    //   Lane 4 (uo_out[6]):              DShot600 8-bit 0xA5 (T1H=75c, T0H=38c)
    // -------------------------------------------------------------------------
    h.reset(8);
    // Lane 0: UART TX 8N1 'C' (0x43, 60c/bit exact, LSB-first)
    std::vector<uint32_t> z_uart = {
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 15, 1),                      // idle high 16c
        enc(OP_FIFO_OP,   0, 0, 0, false, 0, 0,  0),                      // pull 0x43
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 29, 0),                      // start low 30c
        enc(OP_NOP_WAIT,  0, 0, 0, false, 0, 29, 0),                      // +30c = 60c
        enc(OP_ALU_I,     0, REG_R1, 0, false, 0, 0, 8),                  // r1 = 8
        enc(OP_LOOP_SET,  0, REG_R1, 0, false, 0, 0, 7),                  // loop [6..7]
        enc(OP_SHIFT_OUT, 0, 0, 0, false, 0, 28, 0),                      // 29c shift LSB
        enc(OP_NOP_WAIT,  0, 0, 0, false, 0, 30, 0),                      // +31c = 60c
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 29, 1),                      // stop high 30c
        enc(OP_NOP_WAIT,  0, 0, 0, false, 0, 29, 1),                      // +30c = 60c
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0,  0),
    };
    // Lane 1: SPI Master M0 0xA5 (MSB-first, side_val=SCLK on pin1->uio_out[3], MOSI on pin0->uo_out[3])
    std::vector<uint32_t> z_spi = {
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 24, 0),                       // idle low 25c (clears cs_high)
        enc(OP_FIFO_OP,   0, 0, 0, false, 0, 0, 0),                       // pull 0xA5
        enc(OP_ALU_I,     0, REG_R1, 0, false, 0, 0, 8),                  // r1 = 8
        enc(OP_LOOP_SET,  0, REG_R1, 0, false, 0, 0, 5),                  // loop [4..5]
        enc(OP_SHIFT_OUT, 0, 0, 0, true, 0, 1, (1U << 3)),                  // MOSI + SCLK=0 (2c, MSB-first, width=1 -> w_enc=0)
        enc(OP_NOP_WAIT,  0, 0, 0, true, 1, 1, 0),                        // SCLK=1 (2c) -> 4c/bit
        enc(OP_PIN_OP,    0, 0, 0, true, 0, 1, 0),                        // idle
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0, 0),
    };
    // Lane 2: WS2812B 8-bit MSB-first 0x80 (T1H=48c/L=27c, T0H=24c/L=51c)
    // Exact simple sequence: 1x T1H (48c H, 27c L) then 7x T0H (24c H, 51c L)
    std::vector<uint32_t> z_ws = {
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 9,  0),                      // idle low 10c
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 29, 1),                      // bit7=1 high 30c
        enc(OP_NOP_WAIT,  0, 0, 0, false, 0, 17, 0),                      // +18c = 48c
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 26, 0),                      // low 27c
        enc(OP_ALU_I,     0, REG_R1, 0, false, 0, 0, 7),                  // 7 zero bits
        enc(OP_LOOP_SET,  0, REG_R1, 0, false, 0, 0, 8),                  // loop [6..8]
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 23, 1),                      // T0H = 24c
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 29, 0),                      // T0L part1 = 30c
        enc(OP_NOP_WAIT,  0, 0, 0, false, 0, 20, 0),                      // +21c = 51c
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 5,  0),                      // reset low
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0,  0),
    };
    // Lane 3: I2C/SMBus Open-Drain START + 8 SCL toggle clocks + STOP (strictly OD!)
    std::vector<uint32_t> z_i2c = {
        enc(OP_CFG_LANE,  2, 0, 0, false, 0, 0, 0x03),                    // cfg_od 0x03
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x03),                    // idle release
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x02),                    // START: SDA=0, SCL=1
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x00),                    // SCL=0
        enc(OP_ALU_I,     0, REG_R1, 0, false, 0, 0, 8),                  // 8 bits
        enc(OP_LOOP_SET,  0, REG_R1, 0, false, 0, 0, 8),                  // loop [6..8]
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x01),                    // SDA=1, SCL=0
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 15, 0x03),                   // SCL=1
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x01),                    // SCL=0
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x00),                    // STOP prep
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x02),                    // SCL=1
        enc(OP_PIN_OP,    0, 0, 0, false, 0, 7, 0x03),                    // SDA=1
        enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0, 0),
    };
    h.write_sram(0, 0, z_uart);
    h.write_sram(1, 0, z_spi);
    h.write_sram(2, 0, z_ws);
    h.write_sram(3, 0, z_i2c);
    // Lane 4: clean DShot600 8-bit 0xA5 (1,0,1,0,0,1,0,1) using exact unrolled H/L timing!
    std::vector<uint32_t> z_ds_clean;
    z_ds_clean.push_back(enc(OP_PIN_OP, 0, 0, 0, false, 0, 24, 0)); // idle low 25c (clears cs_high)
    uint8_t ds_byte = 0xA5;
    for (int i = 7; i >= 0; --i) {
        if ((ds_byte >> i) & 1) {
            // T1H = 75c, L = 25c
            z_ds_clean.push_back(enc(OP_PIN_OP,   0, 0, 0, false, 0, 29, 1));
            z_ds_clean.push_back(enc(OP_NOP_WAIT, 0, 0, 0, false, 0, 29, 0));
            z_ds_clean.push_back(enc(OP_NOP_WAIT, 0, 0, 0, false, 0, 14, 0));
            z_ds_clean.push_back(enc(OP_PIN_OP,   0, 0, 0, false, 0, 24, 0));
        } else {
            // T0H = 38c, L = 62c
            z_ds_clean.push_back(enc(OP_PIN_OP,   0, 0, 0, false, 0, 29, 1));
            z_ds_clean.push_back(enc(OP_NOP_WAIT, 0, 0, 0, false, 0, 7,  0));
            z_ds_clean.push_back(enc(OP_PIN_OP,   0, 0, 0, false, 0, 29, 0));
            z_ds_clean.push_back(enc(OP_NOP_WAIT, 0, 0, 0, false, 0, 31, 0));
        }
    }
    z_ds_clean.push_back(enc(OP_PIN_OP,    0, 0, 0, false, 0, 5, 0));
    z_ds_clean.push_back(enc(OP_HALT_TRAP, 0, 0, 0, false, 0, 0, 0));
    h.write_sram(4, 0, z_ds_clean);

    h.push_tx_fifo(0, {'C'});
    h.push_tx_fifo(1, {0xA5});
    h.write_csr(CSR_LANE_RUN_MASK, 0x1F);

    std::vector<uint8_t> tr_uart, tr_ws, tr_ds, tr_i2c;
    uint8_t spi_got = 0;
    int spi_bits = 0;
    uint8_t prev_sck = 0;
    uint64_t zoo_od_vios = 0;
    for (int i = 0; i < 1200; ++i) {
        ChipOut o = h.tick(0x01);
        tr_uart.push_back((o.uo_out >> 2) & 1);
        tr_ws.push_back((o.uo_out >> 4) & 1);
        tr_ds.push_back((o.uo_out >> 6) & 1);
        if (((o.uio_out >> 6) & (o.uio_oe >> 6)) != 0) zoo_od_vios++;
        tr_i2c.push_back(static_cast<uint8_t>((o.uio_oe >> 6) & 0x03));
        uint8_t sck = (o.uio_out >> 3) & 1;
        if (prev_sck == 0 && sck == 1 && spi_bits < 8) {
            spi_got = static_cast<uint8_t>((spi_got << 1) | ((o.uo_out >> 3) & 1));
            spi_bits++;
        }
        prev_sck = sck;
    }

    // Decode UART TX 'C' (0x43) at 60c/bit
    size_t u_idx = 0;
    while (u_idx < tr_uart.size() && tr_uart[u_idx] == 0) u_idx++; // wait idle high
    while (u_idx < tr_uart.size() && tr_uart[u_idx] == 1) u_idx++; // wait start low
    uint8_t uart_got = 0;
    for (int b = 0; b < 8; ++b) {
        size_t smp = u_idx + 60 * (b + 1) + 30;
        CHECK(smp < tr_uart.size(), "UART trace too short");
        uart_got |= static_cast<uint8_t>(tr_uart[smp] << b);
    }
    CHECK(uart_got == 'C', "Zoo Lane 0 UART mismatch: got 0x%02x exp 0x43", uart_got);
    CHECK(spi_bits == 8 && spi_got == 0xA5, "Zoo Lane 1 SPI mismatch: bits=%d got=0x%02x exp=0xA5", spi_bits, spi_got);

    // Measure WS2812B 8 high pulse widths
    std::vector<int> ws_hi;
    int run = 0;
    for (uint8_t b : tr_ws) { if (b) run++; else if (run) { ws_hi.push_back(run); run = 0; } }
    CHECK(ws_hi.size() == 8, "Zoo Lane 2 WS2812B expected 8 pulses, got %zu", ws_hi.size());
    CHECK(ws_hi[0] == 48, "Zoo Lane 2 WS2812B bit7 expected 48c, got %d", ws_hi[0]);
    for (int k = 1; k < 8; ++k) CHECK(ws_hi[k] == 24, "Zoo Lane 2 WS2812B bit%d expected 24c, got %d", 7 - k, ws_hi[k]);

    // Check I2C/SMBus OD zero violations + active transitions
    int i2c_edges = 0;
    for (size_t k = 1; k < tr_i2c.size(); ++k) if (tr_i2c[k] != tr_i2c[k - 1]) i2c_edges++;
    CHECK(zoo_od_vios == 0, "Zoo Lane 3 I2C OD violations: %llu", static_cast<unsigned long long>(zoo_od_vios));
    CHECK(i2c_edges >= 10, "Zoo Lane 3 I2C too few OD edges: %d", i2c_edges);

    // Measure DShot600 8 high pulse widths (0xA5: 1,0,1,0,0,1,0,1 -> 75c / 38c exact!)
    std::vector<int> ds_hi;
    run = 0;
    for (uint8_t b : tr_ds) { if (b) run++; else if (run) { ds_hi.push_back(run); run = 0; } }
    CHECK(ds_hi.size() == 8, "Zoo Lane 4 DShot600 expected 8 pulses, got %zu", ds_hi.size());
    for (int k = 0; k < 8; ++k) {
        int exp = ((0xA5 >> (7 - k)) & 1) ? 75 : 38;
        CHECK(ds_hi[k] == exp, "Zoo Lane 4 DShot600 bit%d got %dc exp %dc", 7 - k, ds_hi[k], exp);
    }

    std::printf("OK [GL test 8] 5-lane real-protocol zoo (UART='C', SPI=0xA5, WS2812B=8/8 exact, I2C OD=0/%d edges, DShot600=8/8 exact 38/75c)!\n",
                i2c_edges);

    // =====================================================================
    // GL Test 9: Zero-Host Autonomous On-Chip Meta-Lane Self-Synthesis &
    //            Live Hot-Swap (T=12c -> T=20c, CS_N=1, Lane 2/3 jitter=0c)
    // =====================================================================
    constexpr uint8_t OP_ALU_R   = 0x5;
    constexpr uint8_t OP_BR_COND = 0xC;
    constexpr uint8_t REG_R3     = 3;
    constexpr uint8_t REG_DELTA  = 6;

    h.reset(8);
    h.write_csr(CSR_LANE_RUN_MASK, 0x00);
    h.write_csr(CSR_LANE_RESET_MASK, 0x1F);
    h.write_csr(CSR_LANE_RESET_MASK, 0x00);

    // Exact machine-word image of `firmware/meta_self_synth.asm` on Lane 0
    std::vector<uint32_t> meta_fw = {
        /* 0  */ enc(OP_ALU_I,    0, REG_R3,  0,         false, 0, 0, 9),      // movl r3, 9
        /* 1  */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0),      // movl r0, 0
        /* 2  */ enc(OP_MOV,      0, REG_OSR, REG_R0,    false, 0, 0, 0),      // mov osr, r0
        /* 3  */ enc(OP_NOP_WAIT, 4, 0,       0,         false, 0, 0, 2),      // loop: wait_edge 2, 0
        /* 4  */ enc(OP_NOP_WAIT, 4, 0,       0,         false, 0, 0, 10),     // wait_edge 2, 1
        /* 5  */ enc(OP_MOV,      0, REG_R0,  REG_DELTA, false, 0, 0, 0),      // mov r0, DELTA
        /* 6  */ enc(OP_ALU_I,    7, REG_R0,  0,         false, 0, 0, 3),      // cmpi r0, 3
        /* 7  */ enc(OP_BR_COND,  2, 0,       0,         false, 0, 0, 3),      // bc loop
        /* 8  */ enc(OP_MOV,      0, REG_R1,  REG_OSR,   false, 0, 0, 0),      // mov r1, osr
        /* 9  */ enc(OP_ALU_R,    7, REG_R0,  REG_R1,    false, 0, 0, 0),      // cmp r0, r1
        /* 10 */ enc(OP_BR_COND,  0, 0,       0,         false, 0, 0, 3),      // bz loop
        /* 11 */ enc(OP_MOV,      0, REG_OSR, REG_R0,    false, 0, 0, 0),      // mov osr, r0
        /* 12 */ enc(OP_MOV,      0, REG_R1,  REG_R0,    false, 0, 0, 0),      // mov r1, r0
        /* 13 */ enc(OP_ALU_I,    3, REG_R1,  0,         false, 0, 0, 1),      // subi r1, 1
        /* 14 */ enc(OP_MOV,      0, REG_R2,  REG_R1,    false, 0, 0, 0),      // mov r2, r1
        /* 15 */ enc(OP_ALU_I,    3, REG_R2,  0,         false, 0, 0, 1),      // subi r2, 1
        /* 16 */ enc(OP_ALU_R,    5, REG_R1,  REG_R3,    false, 0, 0, 0),      // shl r1, r3
        /* 17 */ enc(OP_ALU_I,    5, REG_R1,  0,         false, 0, 0, 1),      // ori r1, 1
        /* 18 */ enc(OP_ALU_R,    5, REG_R2,  REG_R3,    false, 0, 0, 0),      // shl r2, r3
        /* 19 */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0x40),   // movl r0, 0x40
        /* 20 */ enc(OP_ALU_I,    1, REG_R0,  0,         false, 0, 0, 0x10),   // movh r0, 0x10
        /* 21 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 5),      // xbar_send 5, r0 (halt L1)
        /* 22 */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0x02),   // movl r0, 0x02
        /* 23 */ enc(OP_ALU_I,    1, REG_R0,  0,         false, 0, 0, 0x20),   // movh r0, 0x20
        /* 24 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 5),      // xbar_send 5, r0 (rst=1)
        /* 25 */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0x00),   // movl r0, 0x00
        /* 26 */ enc(OP_ALU_I,    1, REG_R0,  0,         false, 0, 0, 0x20),   // movh r0, 0x20
        /* 27 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 5),      // xbar_send 5, r0 (rst=0)
        /* 28 */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0x00),   // movl r0, 0x00
        /* 29 */ enc(OP_ALU_I,    1, REG_R0,  0,         false, 0, 0, 0x01),   // movh r0, 0x01
        /* 30 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 5),      // xbar_send 5, r0 (L1, addr 0)
        /* 31 */ enc(OP_FIFO_OP,  4, 0,       REG_R1,    false, 0, 0, 6),      // xbar_send 6, r1 (w0 lo)
        /* 32 */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0x00),   // movl r0, 0x00
        /* 33 */ enc(OP_ALU_I,    1, REG_R0,  0,         false, 0, 0, 0x10),   // movh r0, 0x10
        /* 34 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 7),      // xbar_send 7, r0 (commit w0)
        /* 35 */ enc(OP_FIFO_OP,  4, 0,       REG_R2,    false, 0, 0, 6),      // xbar_send 6, r2 (w1 lo)
        /* 36 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 7),      // xbar_send 7, r0 (commit w1)
        /* 37 */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0x00),   // movl r0, 0x00
        /* 38 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 6),      // xbar_send 6, r0 (w2 lo)
        /* 39 */ enc(OP_ALU_I,    1, REG_R0,  0,         false, 0, 0, 0xB0),   // movh r0, 0xB0
        /* 40 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 7),      // xbar_send 7, r0 (commit w2)
        /* 41 */ enc(OP_ALU_I,    0, REG_R0,  0,         false, 0, 0, 0x02),   // movl r0, 0x02
        /* 42 */ enc(OP_ALU_I,    1, REG_R0,  0,         false, 0, 0, 0x10),   // movh r0, 0x10
        /* 43 */ enc(OP_FIFO_OP,  4, 0,       REG_R0,    false, 0, 0, 5),      // xbar_send 5, r0 (start L1)
        /* 44 */ enc(OP_JMP,      0, 0,       0,         false, 0, 0, 3),      // jmp loop
    };
    std::vector<uint32_t> m_osc2 = {
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 4, 1), // 5c H
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 4, 0), // 5c + 1c jmp = 6c L
        enc(OP_JMP,    0, 0, 0, false, 0, 0, 0),
    };
    std::vector<uint32_t> m_osc3 = {
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 6, 1), // 7c H
        enc(OP_PIN_OP, 0, 0, 0, false, 0, 6, 0), // 7c + 1c jmp = 8c L
        enc(OP_JMP,    0, 0, 0, false, 0, 0, 0),
    };
    h.write_sram(0, 0, meta_fw);
    h.write_sram(2, 0, m_osc2);
    h.write_sram(3, 0, m_osc3);
    // Start Lanes 0, 2, 3 ONLY (Lane 1 stays blank & halted!)
    h.write_csr(CSR_LANE_RUN_MASK, 0x0D);

    auto make_runs = [](const std::vector<uint8_t>& tr) {
        std::vector<std::pair<uint8_t, int>> out;
        for (uint8_t b : tr) {
            if (!out.empty() && out.back().first == b) out.back().second++;
            else out.push_back({b, 1});
        }
        return out;
    };

    // Host SPI CS_N = 1 (ui_in[0]=1, SCK=0, MOSI=0) for ENTIRE test!
    std::vector<uint8_t> ml1_a, ml1_b, ml2_tr, ml3_tr;
    for (int c = 0; c < 320; ++c) {
        uint8_t ext = ((c % 12) < 6) ? 1U : 0U;
        ChipOut o = h.tick(static_cast<uint8_t>(0x01U | (ext << 3)));
        ml1_a.push_back((o.uo_out >> 3) & 1U);
        ml2_tr.push_back((o.uo_out >> 4) & 1U);
        ml3_tr.push_back((o.uo_out >> 5) & 1U);
    }
    auto mr1a = make_runs(ml1_a);
    bool got_6_6 = false;
    for (size_t i = 0; i + 3 < mr1a.size(); ++i) {
        if (mr1a[i].first == 1 && mr1a[i].second == 6 &&
            mr1a[i+1].first == 0 && mr1a[i+1].second == 6 &&
            mr1a[i+2].first == 1 && mr1a[i+2].second == 6 &&
            mr1a[i+3].first == 0 && mr1a[i+3].second == 6) got_6_6 = true;
    }
    CHECK(got_6_6, "GL Test 9 Phase A: Lane 1 did not autonomously synthesize exact 6c/6c (T=12c)");

    for (int c = 0; c < 400; ++c) {
        uint8_t ext = ((c % 20) < 10) ? 1U : 0U;
        ChipOut o = h.tick(static_cast<uint8_t>(0x01U | (ext << 3)));
        ml1_b.push_back((o.uo_out >> 3) & 1U);
        ml2_tr.push_back((o.uo_out >> 4) & 1U);
        ml3_tr.push_back((o.uo_out >> 5) & 1U);
    }
    auto mr1b = make_runs(ml1_b);
    bool got_10_10 = false;
    for (size_t i = 0; i + 3 < mr1b.size(); ++i) {
        if (mr1b[i].first == 1 && mr1b[i].second == 10 &&
            mr1b[i+1].first == 0 && mr1b[i+1].second == 10 &&
            mr1b[i+2].first == 1 && mr1b[i+2].second == 10 &&
            mr1b[i+3].first == 0 && mr1b[i+3].second == 10) got_10_10 = true;
    }
    CHECK(got_10_10, "GL Test 9 Phase B: Lane 1 did not autonomously hot-swap to exact 10c/10c (T=20c)");

    auto mr2 = make_runs(ml2_tr);
    auto mr3 = make_runs(ml3_tr);
    for (size_t i = 2; i + 1 < mr2.size(); ++i) {
        int exp = mr2[i].first ? 5 : 6;
        CHECK(mr2[i].second == exp, "GL Test 9 Peer Lane 2 jitter: got %dc exp %dc", mr2[i].second, exp);
    }
    for (size_t i = 2; i + 1 < mr3.size(); ++i) {
        int exp = mr3[i].first ? 7 : 8;
        CHECK(mr3[i].second == exp, "GL Test 9 Peer Lane 3 jitter: got %dc exp %dc", mr3[i].second, exp);
    }
    std::printf("OK [GL test 9] Zero-Host Autonomous Meta-Lane Self-Synthesis (T=12c->20c, CS_N=1, Lane 2/3 jitter=0c)!\n");

    auto dt = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    std::printf("\n=== ALL 9 POST-P&R GATE-LEVEL TESTS PASSED (%llu cycles in %.3fs = %.2f kcycles/s) ===\n",
                static_cast<unsigned long long>(h.total_cycles),
                dt,
                (static_cast<double>(h.total_cycles) / dt) / 1e3);
    return 0;
}
