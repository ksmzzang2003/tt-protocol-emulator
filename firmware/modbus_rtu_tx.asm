; Modbus RTU Frame TX — 8N1 + Inline Hardware CRC-16/Modbus (poly=0x8005, seed=0xFFFF)
; Pin 0: TX (idle high). Streams TX FIFO bytes then appends exact 2-byte CRC-16/Modbus.
.lane 0
.clock_hz 60000000

    pin_set 1 [15]
    ; Configure standard reflected CRC-16/Modbus (poly=0xA001, seed=0xFFFF, reflect=1)
    movl r0, 0x01
    movh r0, 0xA0
    crc_poly_lo r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_cfg 16, 1

mb_next_byte:
    pull
    ; Start bit (60 cyc exact)
    .timing_begin modbus_bit exact=60
    pin_set 0 [29]
    nop       [29]
    .timing_end modbus_bit
    movl r1, 8
    loop_set r1, mb_bit_end
    shift_out_raw_crc 0 [28]   ; LSB-first + inline HW CRC-16!
mb_bit_end:
    nop                 [30]
    pin_set 1           [29]
    nop                 [28]
    btx_ne mb_next_byte

    ; Append CRC-16 low byte then high byte (LSB-first)
    crc_rd_lo r3
    mov osr, r3
    call mb_tx_raw_osr
    movl r2, 8
    shr r3, r2
    mov osr, r3
    call mb_tx_raw_osr
    pin_set 1
    halt

mb_tx_raw_osr:
    pin_set 0 [29]
    nop       [29]
    movl r1, 8
    loop_set r1, mbr_end
    shift_out 1, 0 [28]
mbr_end:
    nop            [30]
    pin_set 1      [29]
    nop            [29]
    ret
