; LIN 2.x Responder — Break detect + 0x55 Auto-Baud + PID capture -> RX FIFO
; Pin 2: LIN RX. Measures exact bit period from 0x55 sync byte edge_delta.
.lane 1
.clock_hz 60000000

    ; Wait for Break (long dominant low) then rising delimiter
    wait_edge 2, 1
    wait_edge 2, 0
    ; Measure 1 bit period on 0x55 sync byte (start falling -> bit0 rising)
    wait_edge 2, 1
    wait_edge 2, 0
    mov r0, edge_delta
    push_rs r0                 ; report measured bit period
    ; Skip remainder of 0x55 sync byte (bits 1..7 + stop bit) cleanly
    sync_dl 0
    add_dl 30
    movl r1, 8
    loop_set r1, linr_skip
linr_skip:
    add_dl 60
    wait_at
    ; Capture PID byte (at nominal 60 cyc/bit)
    clr_isr
    wait_edge 2, 1
    sync_dl 0
    add_dl 30
    add_dl 60
    movl r1, 8
    loop_set r1, linr_end
    wait_at
    shift_in 1, 0, 2
linr_end:
    add_dl 60
    push
    halt
