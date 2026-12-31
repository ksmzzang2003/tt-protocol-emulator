; Futaba SBUS Inverted RC Receiver RX — Captures 8E2 (inverted polarity) bytes
; Pin 2: Inverted SBUS input (idle low, start high). 20c/bit exact.
.lane 0
.clock_hz 60000000

    pull_rd r3
    bnz sb_lp
    movl r3, 2
sb_lp:
    wait_edge 2, 0             ; inverted start bit rises 0->1
    .timing_begin sbus_half_sample exact=30
    nop [29]                   ; center of bit 0 (1.5 bit times = 30c)
    .timing_end sbus_half_sample
    clr_isr
    movl r1, 8
    loop_set r1, sb_e
    shift_in 1, 0, 2 [9]       ; sample LSB-first
sb_e:
    nop [9]
    mov r0, isr
    xori r0, 0xFF              ; invert SBUS logic back to true data!
    push_rs r0
    djnz r3, sb_lp
    halt
