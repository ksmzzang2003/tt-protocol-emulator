; Philips RC-5 Infrared Remote TX — Bi-Phase Manchester (14-bit frame)
; Pin 0: IR LED drive. Half-bit = 16c exact @ 60 MHz.
.lane 0
.clock_hz 60000000

    pin_set 0 [7]
rc5_n:
    btx_ne rc5_g
    pin_set 0
    halt
rc5_g:
    pull
    movl r1, 8
rc5_b:
    shift_peek r0, 1
    andi r0, 1
    bnz rc5_1
    .timing_begin rc5_half exact=16
    pin_set 1 [15]
    .timing_end rc5_half
    pin_set 0 [15]
    jmp rc5_a
rc5_1:
    pin_set 0 [15]
    pin_set 1 [15]
rc5_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, rc5_b
    jmp rc5_n
