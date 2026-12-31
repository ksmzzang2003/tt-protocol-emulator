; TBS Crossfire (CRSF) RC Link TX — 8N1 + Inline CRC-8/DVB-S2 (poly=0xD5)
; Pin 0: TX (idle high). Streams bytes and appends exact CRC-8/DVB-S2.
.lane 1
.clock_hz 60000000

    pin_set 1 [7]
    movl r0, 0xD5
    crc_poly_lo r0
    movl r0, 0x00
    crc_seed_lo r0
    crc_cfg 8, 0
cr_n:
    btx_ne cr_g
    crc_rd_lo r0
    mov osr, r0
    call cr_raw
    pin_set 1
    halt
cr_g:
    pull
    .timing_begin crsf_bit exact=16
    pin_set 0 [15]
    .timing_end crsf_bit
    movl r1, 8
    loop_set r1, cr_e
    shift_out_raw_crc 0 [7]
cr_e:
    nop [7]
    pin_set 1 [15]
    jmp cr_n
cr_raw:
    pin_set 0 [15]
    movl r1, 8
    loop_set r1, crr_e
    shift_out 1, 0 [7]
crr_e:
    nop [7]
    pin_set 1 [15]
    ret
