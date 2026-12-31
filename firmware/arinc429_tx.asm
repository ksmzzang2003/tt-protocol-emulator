; ARINC 429 Avionics Bipolar Return-to-Zero (BRZ) TX — 32-bit Word
; Pin 0: +A rail, Pin 1: -B rail. TX FIFO: 4 bytes (label + data + SDI/SSM).
.lane 0
.clock_hz 60000000

    pin_set 0x00 [7]
a4_n:
    btx_ne a4_g
    pin_set 0x00 [15]          ; inter-word NULL gap
    halt
a4_g:
    pull
    movl r1, 8
a4_b:
    shift_peek r0, 0
    andi r0, 1
    bnz a4_hi
    .timing_begin arinc429_rz exact=12
    pin_set 0x02 [5]           ; NULL-return low rail
    pin_set 0x00 [5]
    .timing_end arinc429_rz
    jmp a4_a
a4_hi:
    pin_set 0x01 [5]           ; NULL-return high rail
    pin_set 0x00 [5]
a4_a:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, a4_b
    jmp a4_n
