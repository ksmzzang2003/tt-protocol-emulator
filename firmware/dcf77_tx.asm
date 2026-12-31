; DCF77 German Time-Signal AM Carrier TX — 0=100ms drop (16c), 1=200ms drop (32c)
; Pin 0: Carrier envelope (idle high). Scaled @ 60 MHz.
.lane 0
.clock_hz 60000000

    pin_set 1 [7]
dc_n:
    btx_ne dc_g
    pin_set 1
    halt
dc_g:
    pull
    movl r1, 8
dc_b:
    shift_peek r0, 0
    andi r0, 1
    bnz dc_1
    .timing_begin dcf77_drop0 exact=16
    pin_set 0 [15]
    .timing_end dcf77_drop0
    pin_set 1 [29]
    nop       [17]
    jmp dc_a
dc_1:
    pin_set 0 [31]
    pin_set 1 [31]
dc_a:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, dc_b
    jmp dc_n
