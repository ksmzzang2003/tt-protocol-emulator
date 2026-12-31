; BiSS-C Absolute Encoder Master — MA Clock + SLO Data RX Capture
; Pin 1 (side): MA clock, Pin 2: SLO input. Captures 16-bit encoder word into RX FIFO.
.lane 1
.clock_hz 60000000

    pin_set 0 side 0x1 [7]     ; idle MA high
    ; ACK low -> start pulse
    nop side 0x0 [3]
    nop side 0x1 [3]
    movl r3, 2                 ; read 2 bytes (16 bits)
bc_byte:
    clr_isr
    movl r1, 8
    loop_set r1, bc_end
    .timing_begin biss_c_bit exact=8
    nop            side 0x0 [3]
bc_end:
    shift_in 1, 1, 2 side 0x1 [3]
    .timing_end biss_c_bit
    push
    djnz r3, bc_byte
    nop side 0x1 [3]
    halt
