; UART 8N1 TX — 1 Mbaud @ 60 MHz (60 cycles/bit exact)
; Pin 0: TX (idle high). Streams all bytes from TX FIFO, halts when empty.
.lane 0
.clock_hz 60000000

    pin_set 1 [15]             ; idle high preamble before first start bit
    pull                       ; wait for first byte
tx_byte:
    pin_set 0 [29]             ; start bit part 1 (30 cyc)
    nop       [29]             ; start bit part 2 (30 cyc -> 60 cyc exact)
    movl r1, 8
    loop_set r1, bit_end
    .timing_begin uart_tx_bit exact=60
    shift_out 1, 0 [28]        ; 29 cyc: LSB-first on pin 0
bit_end:
    nop            [30]        ; 31 cyc -> 60 cyc/bit exact!
    .timing_end uart_tx_bit
    pin_set 1      [29]        ; stop bit part 1 (30 cyc)
    nop            [28]        ; stop bit part 2 (29 cyc)
    btx_ne tx_next             ; 1 cyc -> 60 cyc stop bit exact!
    halt
tx_next:
    pull                       ; pop next byte
    jmp tx_byte
