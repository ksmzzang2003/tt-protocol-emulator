; RC Servo Precision PWM Generator — 10-cycle Tick Resolution
; Pin 0: Servo PWM output. TX FIFO byte = pulse width in ticks (10..20 -> 100..200c high).
.lane 4
.clock_hz 60000000

    pin_set 0 [7]
    pull_rd r2                 ; pulse width ticks (e.g. 15 = neutral)
    bnz sv_ok
    movl r2, 15
sv_ok:
    mov r1, r2
sv_hi:
    .timing_begin servo_tick exact=10
    pin_set 1 [8]              ; 9 cyc + 1c djnz = 10 cyc/tick exact
    djnz r1, sv_hi
    .timing_end servo_tick
    movl r1, 40
    sub r1, r2                 ; remainder of 40-tick scaled frame
sv_lo:
    pin_set 0 [8]
    djnz r1, sv_lo
    pin_set 0
    halt
