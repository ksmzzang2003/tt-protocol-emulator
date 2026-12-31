; KNX TP1 Twisted-Pair TX — Active Dominant Pulse (1/3 bit) + Idle Recessive
; Pin 0: TP TX (1=active pulse). Scaled 60c/bit (20c pulse + 40c idle) @ 60 MHz.
.lane 2
.clock_hz 60000000

    pin_set 0 [7]
knx_next:
    btx_ne knx_go
    pin_set 0
    halt
knx_go:
    pull
    movl r1, 8
knx_bl:
    shift_peek r0, 0
    andi r0, 1
    bnz knx_one
    ; Dominant 0: 20c pulse + 40c rest
    .timing_begin knx_tp_pulse exact=20
    pin_set 1 [19]
    .timing_end knx_tp_pulse
    pin_set 0 [19]
    nop       [19]
    jmp knx_adv
knx_one:
    ; Recessive 1: 60c idle
    pin_set 0 [29]
    nop       [29]
knx_adv:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, knx_bl
    jmp knx_next
