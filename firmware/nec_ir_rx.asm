; NEC Infrared Protocol RX — Edge-Delta Pulse-Distance Decoder
; Pin 2: IR demodulated input. Records pulse space durations into RX FIFO for decoding.
.lane 1
.clock_hz 60000000

    pull_rd r3                 ; number of bits to capture (0 -> 8)
    bnz nir_ok
    movl r3, 8
nir_ok:
    ; Wait for AGC rising/falling preamble
    wait_edge 2, 0
    wait_edge 2, 1
    wait_edge 2, 0             ; end of AGC space
nir_bit:
    wait_edge 2, 1             ; end of mark
    wait_edge 2, 0             ; end of space -> edge_delta = space width!
    mov r0, edge_delta
    push_rs r0
    djnz r3, nir_bit
    halt
