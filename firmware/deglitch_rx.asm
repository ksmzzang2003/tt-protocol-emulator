; Chronos-6 Showcase: 4-State 3-Tap Majority Hardware Deglitcher RX
; Uses unlocked 4-state Mealy LUT16 = 0xAAE8:
;   out_bit = maj3(state_hi, prev_state, in_bit), next_state_hi = in_bit.
; Rejects any single-cycle glitch in hardware in 1 clock cycle (zero software overhead)!

.lane 0
.clock_hz 60000000

    movl r0, 0xE8
    movh r0, 0xAA
    cfg_lut r0              ; Unlock 4-state 3-tap majority deglitcher (16'hAAE8)
    clr_isr
    rlc_clr                 ; Start from steady (0, 0)
    movl r1, 8
    loop_set r1, smp_loop

.timing_begin deglitch_smp exact=2
smp_loop:
    shift_in_lut 1, 2 [1]   ; Sample pin_in[2] through maj3(s1, prev, in) -> ISR
.timing_end deglitch_smp

    push
    halt
