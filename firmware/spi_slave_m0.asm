; SPI Slave Mode 0 (CPOL=0, CPHA=0)
; Pin 0: MOSI (in) | Pin 1: SCLK (in) | Pin 2: MISO (out driven via pin_set_bit)
; Byte count passed in TX FIFO (defaults to 4 if empty). Pushes received bytes to RX FIFO.
.lane 1
.clock_hz 60000000

    pull_rd r3
    bnz slv_start
    movl r3, 4
slv_start:
slv_byte:
    clr_isr
    movl r1, 8
    loop_set r1, slv_bit_end
    wait_edge 1, 0             ; wait SCLK rising edge
    shift_in 1, 1, 0           ; sample MOSI (pin 0) MSB-first
slv_bit_end:
    wait_edge 1, 1             ; wait SCLK falling edge
    push
    djnz r3, slv_byte
    halt
