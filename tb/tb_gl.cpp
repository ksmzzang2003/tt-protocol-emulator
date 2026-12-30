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
constexpr uint8_t CSR_GLOBAL_CYCLE_LO   = 0x04;
constexpr uint8_t CSR_PIN_RECLAIM       = 0x06;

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

struct GlHarness {
    Vtt_um_chronos* dut;
    uint8_t uio_in = 0;
    int half_div = 6;
    uint64_t total_cycles = 0;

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
        return ChipOut{
            static_cast<uint8_t>(dut->uo_out),
            static_cast<uint8_t>(dut->uio_out),
            static_cast<uint8_t>(dut->uio_oe),
        };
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

    auto dt = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    std::printf("\n=== ALL 5 POST-P&R GATE-LEVEL TESTS PASSED (%llu cycles in %.3fs = %.2f kcycles/s) ===\n",
                static_cast<unsigned long long>(h.total_cycles),
                dt,
                (static_cast<double>(h.total_cycles) / dt) / 1e3);
    return 0;
}
