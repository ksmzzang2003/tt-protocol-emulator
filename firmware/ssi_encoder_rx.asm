; SSI (Synchronous Serial Interface) Gray-Code Encoder Reader — 2 Bytes
; Pin 1 (side): CLK (idle high), Pin 2: DATA input. Captures 2 bytes -> RX FIFO.
.lane 2
.clock_hz 60000000

    pin_set 0 side 0x1 [7]     ; idle high
    movl r3, 2
ssi_b:
    clr_isr
    movl r1, 8
    loop_set r1, ssi_e
    .timing_begin ssi_enc_bit exact=10
    nop            side 0x0 [4]
ssi_e:
    shift_in 1, 1, 2 side 0x1 [4]
    .timing_end ssi_enc_bit
    push
    djnz r3, ssi_b
    halt
