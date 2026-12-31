; Single-Wire CAN (GMLAN SWCAN) TX — SOF + Data + Inline CRC-15 (OD clamped)
; Pin 0: SWCAN (strictly open-drain, recessive=1, dominant=0).
.lane 3
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1 [15]
    movl r0, 0x99
    movh r0, 0x45
    crc_poly_lo r0
    crc_cfg 15, 0
    ; SOF dominant
    .timing_begin swcan_sof exact=24
    pin_set_bit 0, 0 [23]
    .timing_end swcan_sof
sw_n:
    btx_ne sw_g
    pin_set_bit 0, 1 [23]
    halt
sw_g:
    pull
    movl r1, 8
sw_b:
    shift_peek r0, 1
    crc_step r0
    andi r0, 1
    bnz sw_1
    pin_set_bit 0, 0 [23]
    jmp sw_a
sw_1:
    pin_set_bit 0, 1 [23]
sw_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, sw_b
    jmp sw_n
