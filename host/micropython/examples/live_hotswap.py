"""Example: Zero-jitter single-lane hot-swap while Lanes 0..2 remain live."""
from machine import Pin, SPI
from chronos import CSR_LANE_RUN_MASK, Chronos5

spi = SPI(0, baudrate=4_000_000, polarity=0, phase=0, sck=Pin(2), mosi=Pin(3), miso=Pin(4))
cs = Pin(5, Pin.OUT, value=1)
chip = Chronos5(spi, cs)

# Chronos-7 TTA Lane 4 program: pull r0; movi r1, 1; add r0; push r0; halt
LANE4_ADD1 = [0x1B000000, 0x20000001, 0x15000000, 0x71000000, 0xF0000000]

chip.write_csr(CSR_LANE_RUN_MASK, 0x07)  # Assume Lanes 0..2 already running
chip.hot_swap_lane(4, LANE4_ADD1, tx_bytes=bytes([0x5A]))
rx = chip.pop_rx_burst(4, 1)
print(f"Hot-swapped Lane 4 reply: 0x{rx[0]:02x} (expected 0x5b)")
