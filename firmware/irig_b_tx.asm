; IRIG-B Aerospace Timecode PWM TX — Marker (40c), One (25c), Zero (10c)
; Pin 0: IRIG-B signal (50c total bit window).
.lane 1
.clock_hz 60000000

    pin_set 0 [7]
    ; Reference position marker (40c H, 10c L)
    pin_set 1 [19]
    nop       [19]
    pin_set 0 [9]
ir_n:
    btx_ne ir_g
    pin_set 0
    halt
ir_g:
    pull
    movl r1, 8
ir_b:
    shift_peek r0, 0
    andi r0, 1
    bnz ir_1
    .timing_begin irig_b_zero exact=10
    pin_set 1 [9]
    .timing_end irig_b_zero
    pin_set 0 [19]
    nop       [19]
    jmp ir_a
ir_1:
    pin_set 1 [24]
    pin_set 0 [24]
ir_a:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, ir_b
    jmp ir_n
