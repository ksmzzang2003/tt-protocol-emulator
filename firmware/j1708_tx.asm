; SAE J1708 Heavy-Duty Vehicle Bus TX — RS-485 8N1 (20c/bit exact @ 60 MHz)
; Pin 0: TXD (idle recessive 1).
.lane 1
.clock_hz 60000000

    pin_set 1 [7]
j7_n:
    btx_ne j7_g
    pin_set 1
    halt
j7_g:
    pull
    .timing_begin j1708_bit exact=20
    pin_set 0 [19]
    .timing_end j1708_bit
    movl r1, 8
    loop_set r1, j7_e
    shift_out 1, 0 [9]
j7_e:
    nop            [9]
    pin_set 1 [19]
    jmp j7_n
