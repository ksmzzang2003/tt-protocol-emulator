; I2C Fast-Mode Slave — Strictly Open-Drain!
; Pin 0: SDA (OD) | Pin 1: SCL (OD)
; Receives [addr_rw] + 2 data bytes after START, sends ACK on matching address & data,
; pushes decoded bytes into RX FIFO, waits for STOP.
; Expected 8-bit address+W in TX FIFO (defaults to 0xA0 if empty).
.lane 0
.clock_hz 60000000

    cfg_od 0x03                ; pins 0 (SDA) & 1 (SCL) strictly open-drain!
    pin_set_bit 0, 1           ; release SDA
    pin_set_bit 1, 1           ; release SCL
    pull_rd r3                 ; expected addr_rw byte
    bnz wait_start
    movl r3, 0xA0

wait_start:
    wait_pin 1, 1              ; SCL must be high
    wait_edge 0, 1             ; SDA falling edge while SCL high = START!
    bpin_lo 1, wait_start      ; ignore if SCL wasn't high

    ; Receive address byte MSB-first on rising SCL
    clr_isr
    movl r1, 8
    loop_set r1, addr_end
    wait_edge 1, 0             ; SCL rising edge
addr_end:
    shift_in 1, 1, 0           ; sample SDA (pin 0)
    mov r0, isr
    cmp r0, r3
    bnz addr_nack

    ; ACK address on falling SCL
    wait_edge 1, 1             ; SCL falling
    pin_set_bit 0, 0           ; pull SDA low (ACK)
    wait_edge 1, 0             ; SCL rising (master samples ACK)
    wait_edge 1, 1             ; SCL falling
    pin_set_bit 0, 1           ; release SDA

    ; Receive 2 data bytes
    movl r2, 2
data_byte_loop:
    clr_isr
    movl r1, 8
    loop_set r1, d_end
    wait_edge 1, 0
d_end:
    shift_in 1, 1, 0
    push
    wait_edge 1, 1
    pin_set_bit 0, 0           ; ACK
    wait_edge 1, 0
    wait_edge 1, 1
    pin_set_bit 0, 1           ; release SDA
    djnz r2, data_byte_loop

    ; Wait for STOP: SDA rising while SCL high
wait_stop:
    wait_edge 0, 0
    bpin_lo 1, wait_stop
    halt

addr_nack:
    trap 0xA3
