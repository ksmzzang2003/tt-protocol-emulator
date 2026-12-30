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


def enc(op, sub, rd=0, rs=0, side_en=0, side_val=0, delay=0, imm9=0):
    return (
        ((op & 0xF) << 28)
        | ((sub & 0x7) << 25)
        | ((rd & 0x7) << 22)
        | ((rs & 0x7) << 19)
        | ((side_en & 0x1) << 18)
        | ((side_val & 0xF) << 14)
        | ((delay & 0x1F) << 9)
        | (imm9 & 0x1FF)
    )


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
async def test_chronos5_smoke(dut):
    """Verify Chronos-5 reset, 5x 256x32 SRAM burst R/W, CSRs, and 5-lane concurrent run."""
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

    # 3. 5-lane concurrent xbar + OD safety + FIFO DMA smoke
    p_lane0 = [
        enc(0x6, 0, rd=0, imm9=0x3C),  # movl r0, 0x3C
        enc(0x4, 4, rs=0, imm9=1),     # xbar_send 1, r0
        enc(0xD, 0, imm9=0x01),        # evt_trig 0x01
        enc(0x1, 0, imm9=1),           # pin_set 1
        enc(0xF, 0),                   # halt
    ]
    p_lane1 = [
        enc(0x0, 5, imm9=0x01),        # wait_evt 0x01
        enc(0x4, 5, rd=2),             # xbar_recv r2
        enc(0x4, 3, rs=2),             # push_rs r2
        enc(0xD, 1, imm9=0x01),        # evt_clr 0x01
        enc(0xF, 0),                   # halt
    ]
    p_lane2 = [enc(0xF, 0)]
    p_lane3 = [
        enc(0x9, 2, imm9=0x03),        # cfg_od 0x03
        enc(0x1, 3, imm9=0x08),        # pin_set_bit 0, 1
        enc(0x1, 3, imm9=0x09),        # pin_set_bit 1, 1
        enc(0x1, 3, imm9=0x00),        # pin_set_bit 0, 0
        enc(0xF, 0),                   # halt
    ]
    p_lane4 = [
        enc(0x4, 0),                   # pull
        enc(0x7, 0, rd=0, rs=4),       # mov r0, osr
        enc(0x6, 2, rd=0, imm9=1),     # addi r0, 1
        enc(0x4, 3, rs=0),             # push_rs r0
        enc(0xF, 0),                   # halt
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
