; Modbus RTU Frame RX — 8N1 + Inline Hardware CRC-16/Modbus Check (trap 0xB1 on bad CRC)
; Pin 2: RX. TX FIFO byte = total frame bytes including 2 CRC bytes.
.lane 1
.clock_hz 60000000

    movl r0, 0x05
    movh r0, 0x80
    crc_poly_lo r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_cfg 16, 1

    pull_rd r3                 ; total byte count incl. 2 CRC bytes
mbrx_byte:
    clr_isr
    wait_edge 2, 1
    sync_dl 0
    add_dl 30
    add_dl 60
    movl r1, 8
    loop_set r1, mbrx_bit
    wait_at
    shift_in_crc 0, 2          ; LSB-first + inline HW CRC-16!
mbrx_bit:
    add_dl 60
    push
    wait_at
    djnz r3, mbrx_byte
    crc_rd_lo r0
    bnz mbrx_bad_crc
    movl r0, 0x01
    push_rs r0
    halt
mbrx_bad_crc:
    trap 0xB1
