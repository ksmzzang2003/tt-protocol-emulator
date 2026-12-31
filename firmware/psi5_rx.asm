; PSI5 Automotive Airbag Sensor Manchester RX — Captures 8-bit frame -> RX FIFO
; Pin 2: PSI5 Manchester input. Sampled on edge transition.
.lane 0
.clock_hz 60000000

    clr_isr
    pull_rd r3
    bnz p5_go
    movl r3, 8
p5_go:
    .timing_begin psi5_sample exact=10
    nop [9]
    .timing_end psi5_sample
p5_lp:
    wait_edge 2, 0
    mov r0, edge_delta
    push_rs r0
    djnz r3, p5_lp
    halt
