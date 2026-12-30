"""Example: Load and start 5 concurrent protocol lanes on Chronos-5 (RP2350)."""
from machine import Pin, SPI
from chronos import CSR_LANE_RUN_MASK, Chronos5

spi = SPI(0, baudrate=4_000_000, polarity=0, phase=0, sck=Pin(2), mosi=Pin(3), miso=Pin(4))
cs = Pin(5, Pin.OUT, value=1)
chip = Chronos5(spi, cs)

# Placeholder minimal HALT programs — replace with words from `chronos_dslc` or `docs/playground/data.js`
HALT_WORD = 0xF0000000
for lane in range(5):
    chip.write_sram(lane, 0, [HALT_WORD])

# Atomically release all 5 lanes on the exact same clock edge
chip.write_csr(CSR_LANE_RUN_MASK, 0x1F)
print("5-lane status:", chip.status_poll())
