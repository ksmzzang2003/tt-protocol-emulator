; DHT22 Single-Wire Open-Drain Sensor Master — Request + Response Pulse-Width Capture
; Pin 0: DATA (strictly open-drain). Measures high-pulse widths via edge_delta -> RX FIFO.
.lane 3
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1 [15]
    ; Host start pulse (low 60c, release 20c)
    .timing_begin dht22_start exact=60
    pin_set_bit 0, 0 [29]
    nop              [29]
    .timing_end dht22_start
    pin_set_bit 0, 1 [19]

    ; Sensor response ack (low -> high -> low)
    wait_edge 0, 1
    wait_edge 0, 0
    wait_edge 0, 1

    ; Capture 8 data bit high-pulse widths (short=0, long=1)
    movl r3, 8
dht_loop:
    wait_edge 0, 0             ; rising edge starts high pulse
    wait_edge 0, 1             ; falling edge ends high pulse -> edge_delta!
    mov r0, edge_delta
    push_rs r0
    djnz r3, dht_loop
    halt
