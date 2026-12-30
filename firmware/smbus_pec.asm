; SMBus Write-Byte with Inline PEC (CRC-8 poly=0x07, seed=0x00) — Open-Drain!
; Pin 0: SDA (OD), Pin 1: SCL (OD). TX FIFO: [addr] [cmd] [data] -> appends PEC byte.
.lane 2
.clock_hz 60000000

    cfg_od 0x03
    pin_set 0x03 [15]
    movl r0, 0x07
    crc_poly_lo r0
    movl r0, 0x00
    crc_seed_lo r0
    crc_cfg 8, 0

    ; START condition: SDA low while SCL high
    pin_set 0x02 [15]
    pin_set 0x00 [15]

    movl r3, 3
smb_bytes:
    pull
    movl r1, 8
smb_bl:
    shift_peek r0, 1
    crc_step r0
    call smb_tx_bit
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, smb_bl
    ; ACK clock
    call smb_ack
    djnz r3, smb_bytes

    ; Send computed PEC CRC-8 byte
    crc_rd_lo r0
    mov osr, r0
    movl r1, 8
smb_pec_l:
    shift_peek r0, 1
    call smb_tx_bit
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, smb_pec_l
    call smb_ack

    ; STOP condition
    pin_set 0x00 [15]
    pin_set 0x02 [15]
    pin_set 0x03 [15]
    halt

smb_tx_bit:
    andi r0, 1
    bnz smb_hi
    .timing_begin smbus_bit exact=40
    pin_set 0x00 [9]           ; SDA=0, SCL=0
    pin_set 0x02 [19]          ; SCL=1
    pin_set 0x00 [9]           ; SCL=0 -> 40 cyc exact
    .timing_end smbus_bit
    ret
smb_hi:
    pin_set 0x01 [9]           ; SDA=1, SCL=0
    pin_set 0x03 [19]          ; SCL=1
    pin_set 0x01 [9]           ; SCL=0
    ret

smb_ack:
    pin_set 0x01 [9]
    pin_set 0x03 [19]
    pin_set 0x01 [9]
    ret
