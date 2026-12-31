; Autonomous Host-Disconnected I2C Target (Open-Drain, CSR_PIN_RECLAIM=1 Ready)
; Pin 0: SDA (OD), Pin 1: SCL (OD). TX FIFO preloads [match_addr_rw, reply_byte].
; Detects START, captures 7-bit addr + R/W, ACKs match, clocks out reply byte autonomously!
.lane 1
.clock_hz 60000000

    cfg_od 0x03
    pin_set 0x03               ; release SDA & SCL
    pull_rd r3                 ; expected address+R/W byte (e.g. 0xA1 for 0x50 read)
    pull                       ; preload response byte into OSR

    ; Wait for START: SDA falls (pin 0 falling edge)
    wait_edge 0, 1
    ; Shift in 8 bits MSB-first on rising SCL (pin 1)
    clr_isr
    movl r1, 8
iat_rx:
    wait_edge 1, 0             ; SCL rising edge
    shift_in 1, 1, 0           ; sample SDA (pin 0) MSB-first
    djnz r1, iat_rx

    ; Check address match
    mov r0, isr
    push_rs r0                 ; record seen address
    cmp r0, r3
    bnz iat_nack

    ; Drive ACK (SDA=0) during 9th SCL pulse
    wait_edge 1, 1             ; SCL falls after bit 7
    .timing_begin i2c_auto_ack exact=2
    pin_set_bit 0, 0 [1]
    .timing_end i2c_auto_ack
    wait_edge 1, 0             ; SCL rises for ACK sample
    wait_edge 1, 1             ; SCL falls after ACK

    ; Serve pre-loaded response byte MSB-first (strictly OD via shift_peek!)
    movl r1, 8
iat_tx:
    shift_peek r0, 1
    andi r0, 1
    bnz iat_t1
    pin_set_bit 0, 0
    jmp iat_wclk
iat_t1:
    pin_set_bit 0, 1
iat_wclk:
    wait_edge 1, 0             ; master samples on rising SCL
    wait_edge 1, 1             ; prepare next bit on falling SCL
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, iat_tx

    pin_set_bit 0, 1           ; release SDA after byte
    halt

iat_nack:
    pin_set_bit 0, 1
    halt
