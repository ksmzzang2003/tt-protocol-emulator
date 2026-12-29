; On-Chip Zero-Host Bridge (Lane 1): SPI Slave Mode 0 -> Crossbar -> Lane 0
; Pin 0: MOSI (in) | Pin 1: SCLK (in)
; Forwards every received byte directly to Lane 0 via zero-latency xbar_send + evt_trig!
.lane 1
.clock_hz 60000000

    movl r3, 8                 ; forward 8 bytes ("CHRONOS!")
br_byte:
    clr_isr
    movl r1, 8
    loop_set r1, br_bit_end
    wait_edge 1, 0             ; SCLK rising
br_bit_end:
    shift_in 1, 1, 0           ; sample MOSI MSB-first
    mov r2, isr
    xbar_send 0, r2            ; zero-latency crossbar send to Lane 0!
    evt_trig 0x01              ; wake Lane 0!
    wait_edge 1, 1             ; wait SCLK falling before next byte
    djnz r3, br_byte
    halt
