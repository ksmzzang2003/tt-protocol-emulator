; CAN 2.0B Frame RX — SOF Sync + Bit Sample + Inline CRC-15 (poly=0x4599) + ACK Slot
; Pin 2: CAN RX, Pin 0: CAN open-drain ACK drive (60 cyc/bit exact @ 60 MHz = 1 Mbps)
.lane 3
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1
    movl r0, 0x99
    movh r0, 0x45
    crc_poly_lo r0
    movl r0, 0x00
    crc_seed_lo r0
    crc_cfg 15, 0

    pull_rd r3                 ; bytes to sample (0 -> 2)
    bnz crx_go
    movl r3, 2
crx_go:
    wait_edge 2, 1             ; SOF falling edge
    sync_dl 0
    add_dl 30                  ; mid SOF
    crc_step_i 0               ; SOF contributes 0 to CRC-15
    add_dl 60                  ; mid bit 0
crx_byte:
    clr_isr
    movl r1, 8
    loop_set r1, crx_bit
    wait_at
    shift_in_crc 1, 2          ; MSB-first + inline CRC-15!
crx_bit:
    add_dl 60
    push
    djnz r3, crx_byte

    ; Drive dominant ACK pulse (60 cyc exact)
    wait_at
    .timing_begin can_rx_ack exact=60
    pin_set_bit 0, 0 [29]
    nop              [29]
    .timing_end can_rx_ack
    pin_set_bit 0, 1
    crc_rd_lo r0
    push_rs r0
    halt
