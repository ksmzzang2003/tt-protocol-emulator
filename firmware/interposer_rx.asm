; Zero-Host Active Bus Interposer / Firewall — RX Front-End
; Pin 2: Upstream UART RX (1 Mbaud @ 60 MHz, 60 cyc/bit).
; Receives byte, optionally transforms/filters blocked value (TX FIFO byte = blocked cmd),
; and forwards approved bytes directly over 16-bit crossbar to Lane 1 + triggers evt 0x01.
.lane 0
.clock_hz 60000000

    pull_rd r3                 ; blocked byte pattern (e.g. 0xDE); drops matches!
ip_rx_next:
    clr_isr
    wait_edge 2, 1             ; falling edge of start bit
    sync_dl 0
    add_dl 30
    add_dl 60
    movl r1, 8
    loop_set r1, ip_rx_bit
    wait_at
    shift_in 1, 0, 2
ip_rx_bit:
    add_dl 60
    mov r0, isr
    cmp r0, r3
    bz ip_drop                 ; firewall dropped forbidden byte!
    xbar_send 1, r0
    evt_trig 0x01
    jmp ip_rx_next
ip_drop:
    movl r0, 0xEE              ; log dropped event to RX FIFO
    push_rs r0
    jmp ip_rx_next
