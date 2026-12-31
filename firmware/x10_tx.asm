; X10 Powerline Home Automation TX — Complementary Pulse-Burst Encoding
; Pin 0: 120 kHz burst envelope (bit1=1-0, bit0=0-1). 16c/half exact.
.lane 2
.clock_hz 60000000

    pin_set 0 [7]
x10_n:
    btx_ne x10_g
    pin_set 0
    halt
x10_g:
    pull
    movl r1, 8
x10_b:
    shift_peek r0, 1
    andi r0, 1
    bnz x10_1
    pin_set 0 [15]
    pin_set 1 [15]
    jmp x10_a
x10_1:
    .timing_begin x10_burst exact=16
    pin_set 1 [15]
    .timing_end x10_burst
    pin_set 0 [15]
x10_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, x10_b
    jmp x10_n
