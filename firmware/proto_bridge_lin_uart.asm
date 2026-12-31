; Zero-Host LIN->UART Protocol Bridge — Crossbar Forwarder (Lane 1 side)
; Waits on event 0x02 from peer lane, receives byte via xbar_recv, emits 8N1 UART!
.lane 1
.clock_hz 60000000

    pin_set 1 [7]
    wait_evt 0x02
    xbar_recv r3
    mov osr, r3
    push_rs r3
    evt_clr 0x02
    .timing_begin lin_uart_br_bit exact=30
    pin_set 0 [29]
    .timing_end lin_uart_br_bit
    movl r1, 8
    loop_set r1, lu_e
    shift_out 1, 0 [14]
lu_e:
    nop [14]
    pin_set 1 [29]
    halt
