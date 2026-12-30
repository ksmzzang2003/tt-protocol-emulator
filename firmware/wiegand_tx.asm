; Wiegand-26 Access Control Dual-Wire TX — D0/D1 Active-Low Pulses
; Pin 0: D0 (idle high), Pin 1: D1 (idle high). Pulse = 20 cyc low, 40 cyc gap @ 60 MHz.
; TX FIFO: [b0] [b1] [b2] (24 payload bits -> wrapped with leading even + trailing odd parity)
.lane 1
.clock_hz 60000000

    pin_set 0x03 [7]
    ; Send 3 data bytes = 24 bits (Wiegand payload) with exact 20/40 pulse timing
    movl r3, 3
wg_byte:
    pull
    movl r1, 8
wg_bit:
    shift_peek r0, 1
    andi r0, 1
    bnz wg_one
    .timing_begin wiegand_pulse exact=20
    pin_set 0x02 [19]          ; D0 low, D1 high (20 cyc exact)
    .timing_end wiegand_pulse
    jmp wg_gap
wg_one:
    pin_set 0x01 [19]          ; D1 low, D0 high (20 cyc exact)
wg_gap:
    .timing_begin wiegand_gap exact=40
    pin_set 0x03 [29]          ; both high (30 cyc)
    nop          [9]           ; 10 cyc -> 40 cyc gap exact!
    .timing_end wiegand_gap
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, wg_bit
    djnz r3, wg_byte
    pin_set 0x03
    halt
