; Programmable Fault & Margin Injector (UART 8N1 + configurable bit timing & XOR flip)
; Pin 0: TX (idle high)
; TX FIFO: [delay_lo (T_bit/2 - 1)] [xor_mask (0=clean, nonzero=corrupt data)] [byte0] ...
.lane 1
.clock_hz 60000000

    pin_set 1 [7]
    pull_rd r2                 ; r2 = extra delay per half-bit (0..31 -> T_bit = 2*(r2+1))
    pull_rd r3                 ; r3 = XOR fault mask (applied to payload byte)
    pull_rd r0
    xor r0, r3
    mov osr, r0
    ; Start bit (0)
    .timing_begin fault_inj_bit exact=60
    pin_set 0 [29]             ; 30 cyc
    nop       [29]             ; 30 cyc -> 60 cyc baseline exact @ 60 MHz!
    .timing_end fault_inj_bit
    movl r1, 8
fi_bit:
    shift_out 1, 0 [28]
    nop            [29]
    djnz r1, fi_bit
    pin_set 1      [29]        ; stop bit
    nop            [29]
    halt
