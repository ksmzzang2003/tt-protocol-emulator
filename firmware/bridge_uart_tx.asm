; On-Chip Zero-Host Bridge (Lane 0): Crossbar <- Lane 1 -> 1 Mbaud UART TX 8N1
; Pin 0: UART TX (idle high, 60 cycles/bit exact @ 60 MHz)
.lane 0
.clock_hz 60000000

    pin_set 1                  ; UART idle high
    movl r3, 8                 ; transmit 8 bridged bytes ("CHRONOS!")
bu_byte:
    wait_evt 0x01              ; wait for Lane 1 byte arrival
    xbar_recv r0               ; zero-latency receive from crossbar
    evt_clr 0x01
    mov osr, r0
    pin_set 0 [29]             ; start bit part 1 (30 cyc)
    nop       [29]             ; start bit part 2 (30 cyc -> 60 cyc exact)
    movl r1, 8
    loop_set r1, bu_bit_end
    shift_out 1, 0 [28]        ; 29 cyc
bu_bit_end:
    nop            [30]        ; 31 cyc -> 60 cyc/bit exact!
    pin_set 1      [29]        ; stop bit part 1
    nop            [29]        ; stop bit part 2 -> 60 cyc exact
    djnz r3, bu_byte
    halt
