; SPI Master Mode 0 (CPOL=0, CPHA=0) — 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)
; Pin 0: MOSI | Pin 1: SCLK (side[0]) | Pin 2: MISO
.lane 1
.clock_hz 60000000

    pin_set 0                  ; idle: SCLK=0, MOSI=0
    ; Stream all bytes from TX FIFO until empty; full-duplex RX pushed to RX FIFO.
next_byte:
    pull                       ; wait/pop next TX byte into OSR
    clr_isr
    movl r1, 8
    loop_set r1, spi0_end
    .timing_begin spi_m0_bit exact=4
    shift_out 1, 1 side 0x0 [1] ; 2 cyc: MOSI=OSR[7], SCLK=0
spi0_end:
    shift_in  1, 1, 2 side 0x1 [1] ; 2 cyc: SCLK=1, sample MISO (pin 2)
    .timing_end spi_m0_bit
    push side 0x0              ; return SCLK low, push RX byte
    btx_ne next_byte
    halt
