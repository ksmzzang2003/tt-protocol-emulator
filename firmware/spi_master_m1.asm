; SPI Master Mode 1 (CPOL=0, CPHA=1) — 15 MHz SCLK @ 60 MHz (4 cycles/bit exact)
; Pin 0: MOSI | Pin 1: SCLK (side[0]) | Pin 2: MISO
; Data driven on rising edge, sampled on falling edge.
.lane 1
.clock_hz 60000000

    pin_set 0                  ; idle: SCLK=0
next_byte:
    pull
    clr_isr
    movl r1, 8
    loop_set r1, spi1_end
    .timing_begin spi_m1_bit exact=4
    shift_out 1, 1 side 0x1 [1] ; 2 cyc: SCLK=1, drive MOSI
spi1_end:
    shift_in  1, 1, 2 side 0x0 [1] ; 2 cyc: SCLK=0, sample MISO
    .timing_end spi_m1_bit
    push side 0x0
    btx_ne next_byte
    halt
