; NEC Infrared Protocol TX — 32-bit Pulse-Distance Frame (addr, ~addr, cmd, ~cmd)
; Pin 0: IR envelope output (scaled 1 unit = 20 cyc @ 60 MHz):
;   AGC burst = 16u (320c), Space = 8u (160c), Mark = 1u (20c),
;   Bit 0 space = 1u (20c), Bit 1 space = 3u (60c).
; TX FIFO: [addr] [cmd] (automatically emits inverted bytes!)
.lane 0
.clock_hz 60000000

    pin_set 0 [7]
    ; AGC leader: 16 * 20c = 320c high, 8 * 20c = 160c low
    movl r1, 16
nec_agc:
    .timing_begin nec_unit exact=20
    pin_set 1 [18]             ; 19 cyc
    djnz r1, nec_agc           ; 1 cyc -> 20 cyc exact!
    .timing_end nec_unit
    movl r1, 8
nec_spc:
    pin_set 0 [18]
    djnz r1, nec_spc

    pull_rd r2                 ; addr
    pull_rd r3                 ; cmd
    mov r0, r2
    call nec_tx_byte
    mov r0, r2
    xori r0, 0xFF
    call nec_tx_byte
    mov r0, r3
    call nec_tx_byte
    mov r0, r3
    xori r0, 0xFF
    call nec_tx_byte
    ; Trailing stop mark (20c)
    pin_set 1 [19]
    pin_set 0
    halt

nec_tx_byte:
    mov osr, r0
    movl r1, 8
nec_bl:
    pin_set 1 [19]             ; 1u mark (20c)
    shift_peek r0, 0           ; LSB-first
    andi r0, 1
    bnz nec_one
    pin_set 0 [19]             ; 1u space (20c)
    jmp nec_adv
nec_one:
    pin_set 0 [29]
    nop       [29]             ; 3u space (60c)
nec_adv:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, nec_bl
    ret
