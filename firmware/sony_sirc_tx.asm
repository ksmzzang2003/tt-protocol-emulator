; Sony SIRC 12-Bit Infrared Protocol TX — Pulse-Width Modulation
; Pin 0: IR envelope (scaled 1 unit = 20 cyc @ 60 MHz):
;   Start = 4u (80c) high, 1u (20c) low;
;   Bit 0 = 1u (20c) high, 1u low; Bit 1 = 2u (40c) high, 1u low.
; TX FIFO: [cmd7] [addr5]
.lane 2
.clock_hz 60000000

    pin_set 0 [7]
    ; Start burst: 4u high (80c), 1u low (20c)
    .timing_begin sirc_start exact=80
    pin_set 1 [29]
    nop       [29]
    nop       [19]
    .timing_end sirc_start
    pin_set 0 [19]

    ; 7-bit command LSB-first
    pull
    movl r1, 7
    call sirc_tx_n
    ; 5-bit address LSB-first
    pull
    movl r1, 5
    call sirc_tx_n
    pin_set 0
    halt

sirc_tx_n:
    shift_peek r0, 0
    andi r0, 1
    bnz sirc_one
    pin_set 1 [19]             ; 1u high (20c)
    jmp sirc_gap
sirc_one:
    pin_set 1 [29]
    nop       [9]              ; 2u high (40c)
sirc_gap:
    pin_set 0 [19]             ; 1u low (20c)
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, sirc_tx_n
    ret
