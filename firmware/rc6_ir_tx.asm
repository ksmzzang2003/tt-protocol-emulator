; Philips RC-6 Infrared Remote TX — Leader Pulse + Bi-Phase Manchester
; Pin 0: IR LED drive. Leader=48c mark/16c space, half-bit=10c exact.
.lane 1
.clock_hz 60000000

    pin_set 0 [7]
    pin_set 1 [23]
    nop       [23]
    pin_set 0 [15]
rc6_n:
    btx_ne rc6_g
    pin_set 0
    halt
rc6_g:
    pull
    movl r1, 8
rc6_b:
    shift_peek r0, 1
    andi r0, 1
    bnz rc6_1
    .timing_begin rc6_half exact=10
    pin_set 1 [9]
    .timing_end rc6_half
    pin_set 0 [9]
    jmp rc6_a
rc6_1:
    pin_set 0 [9]
    pin_set 1 [9]
rc6_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, rc6_b
    jmp rc6_n
