; SPI Master Mode 2 (CPOL=1, CPHA=0) — 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)
; Pin 0: MOSI | Pin 1: SCLK (side[0]) | Pin 2: MISO
; Idle SCLK=1; drive MOSI while SCLK=1, sample MISO on falling edge (SCLK=0).
.lane 1
.clock_hz 60000000

    pin_set 0x02               ; idle: SCLK=1, MOSI=0
next_byte:
    pull
    clr_isr
    movl r1, 8
    loop_set r1, spi2_end
    .timing_begin spi_m2_bit exact=4
    shift_out 1, 1 side 0x1 [1] ; 2 cyc: SCLK=1, drive MOSI
spi2_end:
    shift_in  1, 1, 2 side 0x0 [1] ; 2 cyc: SCLK=0, sample MISO
    .timing_end spi_m2_bit
    push side 0x1              ; return SCLK idle high
    btx_ne next_byte
    halt
