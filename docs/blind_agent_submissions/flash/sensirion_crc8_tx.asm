; sensirion_crc8_tx: Lane 0 push-pull, 16c LOW sync + b0 + b1 + CRC-8 @ 8c/bit
    pin_out 0, 1
    pin_oe_byte 0x01
    crc_cfg 8, 0
    crc_poly_lo 0x31
    crc_seed_lo 0xFF
    pull r1
    pull r2
    mov r0, r1
    movi r3, 7
    pin_out 0, 0 dly=15
lp_b0:
    shf_out 0 msb crc dly=5
    djnz lp_b0 dly=1
    shf_out 0 msb crc dly=5
    mov r0, r2
    movi r3, 7
lp_b1:
    shf_out 0 msb crc dly=5
    djnz lp_b1 dly=1
    shf_out 0 msb crc dly=5
    mov r0, crc
    movi r3, 7
lp_crc:
    shf_out 0 msb dly=5
    djnz lp_crc dly=1
    shf_out 0 msb dly=7
    pin_out 0, 1 dly=7
    halt
