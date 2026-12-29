; Quad SPI (QSPI) 4-bit Master — 60 Mbps (15 MHz × 4) @ 60 MHz (4 cycles/nibble exact)
; Pin[3:0]: IO[3:0] (bidirectional nibble) | Pin 4: SCLK (side[3] = 0x8)
; Streams TX bytes (2 nibbles/byte MSB-first) and performs 4-bit RX turnaround readback.
.lane 0
.clock_hz 60000000

    pin_oe 0x0F                ; drive IO[3:0] for TX phase
    pull_rd r3                 ; byte count (TX bytes, followed by RX byte count)
next_tx:
    pull
    movl r1, 2
    loop_set r1, qspi_tx_end
    .timing_begin qspi_nibble exact=4
    shift_out 4, 1 side 0x0 [1] ; 2 cyc: drive IO[3:0] nibble, SCLK(pin4)=0
qspi_tx_end:
    pin_set_bit 4, 1        [1] ; 2 cyc: SCLK(pin4)=1 (leaves IO[3:0] untouched!)
    .timing_end qspi_nibble
    djnz r3, next_tx

    ; Turnaround to 4-bit QSPI RX
    pin_oe 0x00 side 0x0       ; release IO[3:0] to input
    pull_rd r3                 ; RX byte count
next_rx:
    clr_isr
    movl r1, 2
    loop_set r1, qspi_rx_end
    pin_set_bit 4, 0 [1]       ; 2 cyc: SCLK=0
qspi_rx_end:
    shift_in 4, 1, 0 side 0x8 [1] ; 2 cyc: SCLK=1, sample IO[3:0] nibble
    push side 0x0
    djnz r3, next_rx
    halt
