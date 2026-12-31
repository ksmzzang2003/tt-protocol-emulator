; Chronos-6 Showcase: 100BASE-TX MLT-3 4-State Mealy Encoder
; Uses unlocked 4-state Mealy LUT16 = 0x7866 (0 -> + -> 0 -> - on '1', hold on '0').
; Drives 2-bit MLT-3 phase symbol on {pin_out[1], pin_out[0]} = {state_hi, prev_state}.
; Zero RTL edits beyond the universal 4-state Mealy LUT16!

.lane 0
.clock_hz 60000000

    movl r0, 0x66
    movh r0, 0x78
    cfg_lut r0              ; Unlock 4-state Mealy MLT-3 (16'h7866)
    pin_oe 0x03
    pin_set 0x00
    rlc_clr                 ; Reset phase {state_hi, prev_state} = 00
    pull
    movl r1, 8              ; 8 data bits MSB-first
    loop_set r1, bit_end

.timing_begin mlt3_step exact=4
    shift_out_lut 1, 0      ; Drive pin0 = next_prev, update state_hi = next_state_hi
    ld_rlc r2               ; r2[4] = line_s1_q (MLT-3 phase bit 1)
    andi r2, 0x10
    bz hi_zero
.timing_end mlt3_step
.timing_begin mlt3_hi exact=4
    pin_set_bit 1, 1 [2]
    jmp bit_end
.timing_end mlt3_hi
hi_zero:
.timing_begin mlt3_lo exact=4
    pin_set_bit 1, 0 [2]
    nop
.timing_end mlt3_lo
bit_end:
    nop

    halt
