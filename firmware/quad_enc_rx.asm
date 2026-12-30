; AB Quadrature Rotary Encoder Decoder
; Pin 2: Phase A, Pin 3: Phase B. TX FIFO byte = edge count to decode (0 -> 4).
; Pushes direction byte (0x01 = CW when B=0 on A rising, 0xFF = CCW when B=1) to RX FIFO.
.lane 1
.clock_hz 60000000

    pull_rd r3
    bnz qe_ok
    movl r3, 4
qe_ok:
qe_loop:
    wait_edge 2, 0             ; wait for A rising edge
    pin_get r0, 3              ; sample phase B
    andi r0, 1
    bnz qe_ccw
    movl r0, 0x01              ; CW step
    jmp qe_push
qe_ccw:
    movl r0, 0xFF              ; CCW step
qe_push:
    push_rs r0
    djnz r3, qe_loop
    halt
