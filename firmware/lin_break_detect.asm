; LIN 2.x Break + Sync Field Detector — Measures dominant break width -> RX FIFO
; Pin 2: LIN bus input (idle high). Rejects runt pulses < 20c via trap 0xE3.
.lane 4
.clock_hz 60000000

    wait_edge 2, 1             ; falling edge starts dominant break
    wait_edge 2, 0             ; rising edge ends break -> edge_delta!
    mov r0, edge_delta
    mov r3, r0
    movl r2, 20
    sub r0, r2
    bc lb_bad
    .timing_begin lin_break_guard exact=4
    nop [3]
    .timing_end lin_break_guard
    push_rs r3
    halt
lb_bad:
    trap 0xE3
