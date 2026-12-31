; WS2801 2-Wire RGB LED Strip TX — Clocked 24-bit GRB + Latch Low Pause
; Pin 0: DATA, Pin 1 (side): CKI. 6c/bit exact @ 60 MHz.
.lane 1
.clock_hz 60000000

    pin_set 0x00 [7]
w1_n:
    btx_ne w1_g
    pin_set 0x00 [29]          ; latch idle >500us scaled
    halt
w1_g:
    pull
    movl r1, 8
    loop_set r1, w1_e
    .timing_begin ws2801_bit exact=6
    shift_out 1, 1 side 0x0 [2]
w1_e:
    nop            side 0x1 [2]
    .timing_end ws2801_bit
    jmp w1_n
