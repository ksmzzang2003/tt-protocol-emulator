; Zero-Host Active Bus Interposer / Firewall — TX Back-End
; Pin 0: Downstream UART TX (1 Mbaud @ 60 MHz, 60 cyc/bit).
; Waits on crossbar mailbox from Lane 0, forwards byte untouched to downstream wire + logs RX.
.lane 1
.clock_hz 60000000

    pin_set 1 [7]
ip_tx_loop:
    wait_evt 0x01
    evt_clr 0x01
    xbar_recv r0
    mov osr, r0
    push_rs r0                 ; optional audit tap copy to RX FIFO
    pin_set 0 [29]
    nop       [29]
    movl r1, 8
    loop_set r1, ip_tx_bit
    .timing_begin interposer_tx_bit exact=60
    shift_out 1, 0 [28]
ip_tx_bit:
    nop            [30]
    .timing_end interposer_tx_bit
    pin_set 1 [29]
    nop       [29]
    jmp ip_tx_loop
