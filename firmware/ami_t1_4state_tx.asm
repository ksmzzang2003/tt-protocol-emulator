; Chronos-6 Showcase: T1 Bipolar AMI 4-State Mealy Encoder
; Uses unlocked 4-state Mealy LUT16 = 0x3CAA:
;   out_bit = in_bit (mark=1 on pin_out[0]), next_state_hi = state_hi ^ prev_state.
; Consecutive marks alternate polarity (pin_out[1] = 0 -> 1 -> 0 -> 1) while
; spaces emit 0 and hold next-mark polarity untouched!

.lane 0
.clock_hz 60000000

    movl r0, 0xAA
    movh r0, 0x3C
    cfg_lut r0              ; Unlock 4-state Mealy Bipolar AMI (16'h3CAA)
    pin_oe 0x03
    pin_set 0x00
    rlc_clr                 ; Reset polarity state_hi = 0
    pull
    movl r1, 8
    loop_set r1, bit_end

.timing_begin ami_4state_step exact=4
    shift_out_lut 1, 0      ; pin0 = mark (in_bit), updates state_hi = state_hi ^ prev_state
    ld_rlc r2               ; r2[4] = updated polarity state_hi
    andi r2, 0x10
    bz pol_zero
.timing_end ami_4state_step
.timing_begin ami_4state_hi exact=4
    pin_set_bit 1, 1 [2]
    jmp bit_end
.timing_end ami_4state_hi
pol_zero:
.timing_begin ami_4state_lo exact=4
    pin_set_bit 1, 0 [2]
    nop
.timing_end ami_4state_lo
bit_end:
    nop

    halt
