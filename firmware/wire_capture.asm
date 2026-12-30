; Universal Wire Edge-Delta Capture Sniffer (powers Unknown-Protocol Auto-Synthesizer)
; Pin 2: Input wire under observation.
; TX FIFO optional count (0 -> default 8 edges = 4 full intervals).
; Records alternating edge polarity + cycle deltas (lo8, hi8) into RX FIFO.
.lane 0
.clock_hz 60000000

    pull_rd r3                 ; number of transitions to record (0 -> 16)
    bnz cap_have_cnt
    movl r3, 16
cap_have_cnt:
    wait_edge 2, 0             ; arm on first rising edge
    push_rs r3                 ; marker byte = requested edge count
    movl r1, 1                 ; next expected edge polarity = falling (1)
cap_loop:
    mov r0, r1
    andi r0, 1
    bnz cap_wait_fall
    wait_edge 2, 0
    jmp cap_rec
cap_wait_fall:
    wait_edge 2, 1
cap_rec:
    mov r0, edge_delta
    push_rs r0                 ; push delta[7:0] (capped/low byte)
    xori r1, 1
    djnz r3, cap_loop
    halt
