# SPDX-FileCopyrightText: © 2026 Chronos Team
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

HOST_CMD_WRITE_SRAM = 0x01
HOST_CMD_READ_SRAM = 0x02
HOST_CMD_WRITE_CSR = 0x03
HOST_CMD_READ_CSR = 0x04
HOST_CMD_PUSH_TX_FIFO = 0x05
HOST_CMD_POP_RX_FIFO = 0x06
HOST_CMD_STATUS_POLL = 0x07

CSR_LANE_RUN_MASK = 0x00
CSR_LANE_RESET_MASK = 0x01


def tta_pack(dst, src=0, imm11=0, opt=0, delay=0, side=0, sval=0, cond=0, cinv=0):
    """Pack a uniform 1-format 32-bit Chronos-7 TTA instruction (mirrors src/chronos_tta_lane.sv)."""
    return (
        ((dst & 0xF) << 28)
        | ((src & 0xF) << 24)
        | ((cond & 0x1) << 23)
        | ((cinv & 0x1) << 22)
        | ((side & 0x1) << 21)
        | ((sval & 0xF) << 17)
        | ((opt & 0x1) << 16)
        | ((delay & 0x1F) << 11)
        | (imm11 & 0x7FF)
    )


# Chronos-7 TTA Destinations
DST_R0 = 1
DST_R1 = 2
DST_R2 = 3
DST_PIN_OUT = 5
DST_PIN_OE = 6
DST_TX_XBAR = 7
DST_WAIT = 9
DST_LINE_CFG = 13
DST_HALT_TRAP = 15

# Chronos-7 TTA Sources
SRC_IMM = 0
SRC_R0 = 1
SRC_R1 = 2
SRC_R2 = 3
SRC_ADD = 5
SRC_RX_XBAR = 11


class HostSpi:
    def __init__(self, dut, half_div=6):
        self.dut = dut
        self.half_div = half_div

    async def cs_low(self):
        self.dut.ui_in.value = 0x00
        await ClockCycles(self.dut.clk, self.half_div)

    async def cs_high(self):
        self.dut.ui_in.value = 0x01
        await ClockCycles(self.dut.clk, self.half_div)

    async def xfer_byte(self, tx):
        rx = 0
        for b in range(7, -1, -1):
            mosi = ((tx >> b) & 1) << 2
            self.dut.ui_in.value = mosi
            await ClockCycles(self.dut.clk, self.half_div)
            self.dut.ui_in.value = mosi | 0x02
            await ClockCycles(self.dut.clk, self.half_div)
            rx = (rx << 1) | (int(self.dut.uo_out.value) & 1)
        return rx

    async def write_sram(self, lane, addr, words):
        await self.cs_low()
        await self.xfer_byte(HOST_CMD_WRITE_SRAM)
        await self.xfer_byte(lane)
        await self.xfer_byte(addr)
        for w in words:
            for s in range(4):
                await self.xfer_byte((w >> (s * 8)) & 0xFF)
        await self.cs_high()

    async def read_sram(self, lane, addr, count):
        out = []
        await self.cs_low()
        await self.xfer_byte(HOST_CMD_READ_SRAM)
        await self.xfer_byte(lane)
        await self.xfer_byte(addr)
        for _ in range(count):
            b0 = await self.xfer_byte(0)
            b1 = await self.xfer_byte(0)
            b2 = await self.xfer_byte(0)
            b3 = await self.xfer_byte(0)
            out.append(b0 | (b1 << 8) | (b2 << 16) | (b3 << 24))
        await self.cs_high()
        return out

    async def write_csr(self, addr, val):
        await self.cs_low()
        await self.xfer_byte(HOST_CMD_WRITE_CSR)
        await self.xfer_byte(addr)
        await self.xfer_byte(val)
        await self.cs_high()

    async def read_csr(self, addr):
        await self.cs_low()
        await self.xfer_byte(HOST_CMD_READ_CSR)
        await self.xfer_byte(addr)
        val = await self.xfer_byte(0)
        await self.cs_high()
        return val

    async def push_tx_fifo(self, lane, data):
        await self.cs_low()
        await self.xfer_byte(HOST_CMD_PUSH_TX_FIFO)
        await self.xfer_byte(lane)
        for b in data:
            await self.xfer_byte(b)
        await self.cs_high()

    async def pop_rx_fifo(self, lane):
        await self.cs_low()
        await self.xfer_byte(HOST_CMD_POP_RX_FIFO)
        await self.xfer_byte(lane)
        val = await self.xfer_byte(0)
        await self.cs_high()
        return val

    async def status_poll(self):
        await self.cs_low()
        await self.xfer_byte(HOST_CMD_STATUS_POLL)
        val = await self.xfer_byte(0)
        await self.cs_high()
        return val


@cocotb.test()
async def test_chronos7_smoke(dut):
    """Verify Chronos-7 TTA reset, 5x 256x32 SRAM burst R/W, CSRs, OD safety, and 5-lane concurrent run."""
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())

    dut.ena.value = 1
    dut.ui_in.value = 0x01
    dut.uio_in.value = 0x00
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 8)
    assert int(dut.uo_out.value) == 0
    assert int(dut.uio_out.value) == 0
    assert int(dut.uio_oe.value) == 0
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 4)

    spi = HostSpi(dut, half_div=6)

    # 1. Verify all 5 foundry 256x32 SRAM macros
    for lane in range(5):
        pat = [0xA5000000 ^ (lane << 16) ^ (i * 0x0103) for i in range(4)]
        await spi.write_sram(lane, 0, pat)
        got = await spi.read_sram(lane, 0, len(pat))
        assert got == pat, f"Lane {lane} SRAM mismatch: {got} != {pat}"

    # 2. CSR sanity
    await spi.write_csr(CSR_LANE_RESET_MASK, 0x1F)
    assert await spi.read_csr(CSR_LANE_RESET_MASK) == 0x1F
    await spi.write_csr(CSR_LANE_RESET_MASK, 0x00)
    assert await spi.read_csr(CSR_LANE_RESET_MASK) == 0x00

    # 3. 5-lane concurrent TTA xbar + 4-state Mealy LUT16 + OD safety + FIFO DMA smoke
    p_lane0 = [
        tta_pack(DST_PIN_OE, SRC_IMM, imm11=0x01, opt=1),       # pin_oe_byte 0x01 (uo[2])
        tta_pack(DST_R0, SRC_IMM, imm11=0x3C),                  # movi r0, 0x3C
        tta_pack(DST_TX_XBAR, SRC_R0, imm11=0x8 | 1),           # xbar_send 1, r0
        tta_pack(DST_LINE_CFG, SRC_IMM, imm11=(0x01 << 2) | 3), # evt_set 0x01
        tta_pack(DST_PIN_OUT, SRC_IMM, imm11=0x01, opt=1),      # pin_out_byte 0x01
        tta_pack(DST_HALT_TRAP, SRC_IMM, imm11=0),              # halt
    ]
    p_lane1 = [
        tta_pack(DST_WAIT, SRC_IMM, imm11=(2 << 8) | 0x01),     # wait_evt 0x01
        tta_pack(DST_R2, SRC_RX_XBAR, imm11=1),                 # xbar_recv r2
        tta_pack(DST_TX_XBAR, SRC_R2, imm11=0),                 # push_rx r2
        tta_pack(DST_LINE_CFG, SRC_IMM, imm11=(0x01 << 10) | 3),# evt_clr 0x01 (cfg_val[15:8]=0x01)
        tta_pack(DST_HALT_TRAP, SRC_IMM, imm11=0),              # halt
    ]
    p_lane2 = [
        tta_pack(DST_R0, SRC_IMM, imm11=0x66),                  # r0 = 0x0066
        tta_pack(DST_R0, 9, imm11=0x78, opt=1),                 # r0 = 0x7866 (MLT-3)
        tta_pack(DST_LINE_CFG, SRC_R0, imm11=0),                # lut_cfg 0x7866
        tta_pack(DST_HALT_TRAP, SRC_IMM, imm11=0),              # halt
    ]
    p_lane3 = [
        tta_pack(DST_LINE_CFG, SRC_IMM, imm11=(0x03 << 2) | 1), # od_cfg 0x03
        tta_pack(DST_PIN_OUT, SRC_IMM, imm11=(1 << 3) | 0),     # pin_out_bit 0, 1
        tta_pack(DST_PIN_OUT, SRC_IMM, imm11=(1 << 3) | 1),     # pin_out_bit 1, 1
        tta_pack(DST_PIN_OUT, SRC_IMM, imm11=(0 << 3) | 0),     # pin_out_bit 0, 0
        tta_pack(DST_HALT_TRAP, SRC_IMM, imm11=0),              # halt
    ]
    p_lane4 = [
        tta_pack(DST_R0, SRC_RX_XBAR, imm11=0),                 # pull TX FIFO -> r0
        tta_pack(DST_R1, SRC_IMM, imm11=1),                     # movi r1, 1
        tta_pack(DST_R0, SRC_ADD),                              # r0 = r0 + r1
        tta_pack(DST_TX_XBAR, SRC_R0, imm11=0),                 # push_rx r0
        tta_pack(DST_HALT_TRAP, SRC_IMM, imm11=0),              # halt
    ]

    for lane, prog in enumerate([p_lane0, p_lane1, p_lane2, p_lane3, p_lane4]):
        await spi.write_sram(lane, 0, prog)
    await spi.push_tx_fifo(4, [0x41])
    await spi.write_csr(CSR_LANE_RUN_MASK, 0x1F)

    od_vios = 0
    for _ in range(120):
        await ClockCycles(dut.clk, 1)
        if ((int(dut.uio_out.value) >> 6) & (int(dut.uio_oe.value) >> 6)) != 0:
            od_vios += 1
    assert od_vios == 0, f"Open-drain violation on uio[7:6]: {od_vios}"

    st = await spi.status_poll()
    assert ((st >> 2) & 0x1F) == 0x1F, f"Expected all 5 lanes halted, got 0x{st:02x}"
    assert await spi.pop_rx_fifo(1) == 0x3C
    assert await spi.pop_rx_fifo(4) == 0x42
