; OpenTherm Boiler Control TX — 32-bit Manchester + Even Parity
; Pin 0: Current-loop TX. Half-bit = 20c exact @ 60 MHz.
.lane 3
.clock_hz 60000000

    pin_set 0 [7]
    ; Start bit '1' (0->1)
    pin_set 0 [19]
    pin_set 1 [19]
ot_n:
    btx_ne ot_g
    ; Stop bit '1'
    pin_set 0 [19]
    pin_set 1 [19]
    pin_set 0
    halt
ot_g:
    pull
    movl r1, 8
ot_b:
    shift_peek r0, 1
    andi r0, 1
    bnz ot_1
    .timing_begin opentherm_half exact=20
    pin_set 1 [19]
    .timing_end opentherm_half
    pin_set 0 [19]
    jmp ot_a
ot_1:
    pin_set 0 [19]
    pin_set 1 [19]
ot_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, ot_b
    jmp ot_n
