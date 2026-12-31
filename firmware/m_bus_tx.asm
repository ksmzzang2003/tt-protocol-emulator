; EN 13757-2 M-Bus Wired Master TX — 8E1 Current-Loop Mark/Space
; Pin 0: M-Bus TX (idle mark=1). 30c/bit exact @ 60 MHz.
.lane 0
.clock_hz 60000000

    pin_set 1 [7]
mb_n:
    btx_ne mb_g
    pin_set 1
    halt
mb_g:
    pull
    .timing_begin m_bus_bit exact=30
    pin_set 0 [29]
    .timing_end m_bus_bit
    movl r1, 8
    loop_set r1, mb_e
    shift_out 1, 0 [14]
mb_e:
    nop            [14]
    pin_set 1 [29]             ; even-parity/stop guard
    jmp mb_n
