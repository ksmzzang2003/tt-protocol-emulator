"""Chronos-5 (tt_um_chronos) RP2350 MicroPython Host SPI SDK.

Matches `src/chronos_isa_defs.svh` and `src/chronos_host_spi.sv` byte-for-byte.
All `POP_RX_FIFO` reads use streaming burst framing so consecutive bytes are
never lost on CS_N deassertion.
"""

# Host SPI command opcodes (chronos_isa_defs.svh)
CMD_NOP = 0x00
CMD_WRITE_SRAM = 0x01
CMD_READ_SRAM = 0x02
CMD_WRITE_CSR = 0x03
CMD_READ_CSR = 0x04
CMD_PUSH_TX_FIFO = 0x05
CMD_POP_RX_FIFO = 0x06
CMD_STATUS_POLL = 0x07

# Global & per-lane CSR addresses
CSR_LANE_RUN_MASK = 0x00
CSR_LANE_RESET_MASK = 0x01
CSR_LANE_HALT_STATUS = 0x02
CSR_LANE_TRAP_STATUS = 0x03
CSR_GLOBAL_CYCLE_LO = 0x04
CSR_GLOBAL_CYCLE_HI = 0x05
CSR_PIN_RECLAIM = 0x06
CSR_TRACE_CTRL = 0x07
CSR_LANE_PC_BASE = 0x10
CSR_LANE_TRAP_CODE_BASE = 0x20
CSR_LANE_STATUS_BASE = 0x30
CSR_PIN_MAP_BASE = 0x40

NUM_LANES = 5
SRAM_DEPTH = 256
FIFO_DEPTH = 16


class Chronos5:
    """Thin SPI driver for Chronos-5 on Tiny Tapeout demoboard (RP2350)."""

    def __init__(self, spi, cs_pin):
        self.spi = spi
        self.cs = cs_pin
        self.cs.value(1)

    def _xfer(self, tx_bytes):
        buf = bytearray(len(tx_bytes))
        self.cs.value(0)
        try:
            self.spi.write_readinto(bytes(tx_bytes), buf)
        finally:
            self.cs.value(1)
        return bytes(buf)

    def write_sram(self, lane, start_addr, words):
        """Burst-write 32-bit Chronos-5 instruction words (little-endian) into a lane SRAM."""
        if not (0 <= lane < NUM_LANES):
            raise ValueError(f"lane {lane} out of range 0..{NUM_LANES - 1}")
        pkt = bytearray([CMD_WRITE_SRAM, lane & 0x07, start_addr & 0xFF])
        for w in words:
            pkt.append(w & 0xFF)
            pkt.append((w >> 8) & 0xFF)
            pkt.append((w >> 16) & 0xFF)
            pkt.append((w >> 24) & 0xFF)
        self._xfer(pkt)

    def read_sram(self, lane, start_addr, count):
        """Burst-read `count` 32-bit instruction words from a halted lane SRAM."""
        if not (0 <= lane < NUM_LANES):
            raise ValueError(f"lane {lane} out of range")
        pkt = bytes([CMD_READ_SRAM, lane & 0x07, start_addr & 0xFF]) + bytes(count * 4)
        rx = self._xfer(pkt)[3:]
        words = []
        for i in range(count):
            off = i * 4
            words.append(
                rx[off] | (rx[off + 1] << 8) | (rx[off + 2] << 16) | (rx[off + 3] << 24)
            )
        return words

    def write_csr(self, addr, value):
        self._xfer([CMD_WRITE_CSR, addr & 0xFF, value & 0xFF])

    def read_csr(self, addr):
        # ST_RWAIT transitions on the clock edge before byte 2 clocks -> 3-byte frame (matches host_spi.sv & test.py)
        rx = self._xfer([CMD_READ_CSR, addr & 0xFF, 0x00])
        return rx[2]

    def push_tx(self, lane, data):
        """Push up to FIFO_DEPTH bytes into a lane's TX FIFO."""
        pkt = bytearray([CMD_PUSH_TX_FIFO, lane & 0x07])
        pkt.extend(data)
        self._xfer(pkt)

    def pop_rx_burst(self, lane, count):
        """Streaming burst pop from a lane's RX FIFO (zero dropped odd bytes)."""
        if count <= 0:
            return b""
        pkt = bytes([CMD_POP_RX_FIFO, lane & 0x07]) + bytes(count)
        return self._xfer(pkt)[2:]

    def status_poll(self):
        """Return packed status byte: {0, halted[4:0], trap_any, rx_any}."""
        rx = self._xfer([CMD_STATUS_POLL, 0x00])
        st = rx[1]
        return {
            "raw": st,
            "rx_any": bool(st & 0x01),
            "trap_any": bool(st & 0x02),
            "halted_mask": (st >> 2) & 0x1F,
        }

    def hot_swap_lane(self, lane, words, tx_bytes=None):
        """Atomically halt, reset, reload SRAM, and restart ONLY `lane` with 0-cycle jitter on peers."""
        bit = 1 << lane
        run_mask = self.read_csr(CSR_LANE_RUN_MASK)
        self.write_csr(CSR_LANE_RUN_MASK, run_mask & ~bit)
        self.write_csr(CSR_LANE_RESET_MASK, bit)
        self.write_csr(CSR_LANE_RESET_MASK, 0x00)
        self.write_sram(lane, 0, words)
        if tx_bytes:
            self.push_tx(lane, tx_bytes)
        self.write_csr(CSR_LANE_RUN_MASK, run_mask | bit)

    def trap_code(self, lane):
        return self.read_csr(CSR_LANE_TRAP_CODE_BASE + lane)

    def enable_pin_reclaim(self, enabled=True):
        """Reclaim ui_in[0..2] & uo_out[0..1] for full autonomous 24-pin protocol mode."""
        self.write_csr(CSR_PIN_RECLAIM, 1 if enabled else 0)
