; SK6812 RGBW 4-Channel Smart LED TX — 32-bit GRBW (T0H=18c, T1H=36c, T=75c)
; Pin 0: DIN. Streams 4 bytes (G, R, B, W) MSB-first @ 60 MHz.
.lane 2
.clock_hz 60000000

    pin_set 0 [7]
sk_n:
    btx_ne sk_g
    pin_set 0 [29]
    halt
sk_g:
    pull
    movl r1, 8
sk_b:
    shift_peek r0, 1
    andi r0, 1
    bnz sk_1
    .timing_begin sk6812_t0h exact=18
    pin_set 1 [17]
    .timing_end sk6812_t0h
    pin_set 0 [29]
    nop       [26]
    jmp sk_a
sk_1:
    pin_set 1 [29]
    nop       [5]
    pin_set 0 [29]
    nop       [8]
sk_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, sk_b
    jmp sk_n
