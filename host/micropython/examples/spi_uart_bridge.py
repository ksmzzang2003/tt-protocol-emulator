"""Example: Zero-host 2-lane SPI -> XBar -> UART bridge on Chronos-5."""
from machine import Pin, SPI
from chronos import CSR_LANE_RUN_MASK, Chronos5

spi = SPI(0, baudrate=4_000_000, polarity=0, phase=0, sck=Pin(2), mosi=Pin(3), miso=Pin(4))
cs = Pin(5, Pin.OUT, value=1)
chip = Chronos5(spi, cs)

# Load Lane 0 (SPI RX -> xbar_send 1) and Lane 1 (xbar_recv -> UART TX) from firmware images
msg = b"CHRONOS!"
chip.push_tx(0, msg)
chip.write_csr(CSR_LANE_RUN_MASK, 0x03)
print("Bridge active, status:", chip.status_poll())
