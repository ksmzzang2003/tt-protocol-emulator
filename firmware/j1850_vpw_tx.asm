; SAE J1850 VPW (Variable Pulse Width) Frame TX — SOF + Data + CRC-8 (poly=0x1D)
; Pin 0: Single-wire bus (short=20c, long=40c, SOF=60c @ 60 MHz).
.lane 0
.clock_hz 60000000

    pin_set 0 [7]
    movl r0, 0x1D
    crc_poly_lo r0
    movl r0, 0xFF
    crc_seed_lo r0
    crc_cfg 8, 0

    ; SOF: active high 60 cyc exact
    .timing_begin j1850_sof exact=60
    pin_set 1 [29]
    nop       [29]
    .timing_end j1850_sof
    movl r2, 0                 ; next passive/active phase toggle (0=passive low, 1=active high)

vpw_next:
    btx_ne vpw_have
    jmp vpw_crc
vpw_have:
    pull
    movl r1, 8
vpw_bl:
    shift_peek r0, 1
    crc_step r0
    call vpw_emit_bit
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, vpw_bl
    jmp vpw_next

vpw_crc:
    crc_rd_lo r0
    xori r0, 0xFF
    mov osr, r0
    movl r1, 8
vpw_cl:
    shift_peek r0, 1
    call vpw_emit_bit
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, vpw_cl
    pin_set 0 [31]
    halt

vpw_emit_bit:
    mov r3, r0
    andi r3, 1
    mov r0, r2
    andi r0, 1
    bnz vpw_hi
    ; Passive low: 0=long(40c), 1=short(20c)
    mov r0, r3
    bnz vpw_lo_s
    pin_set 0 [29]
    nop       [9]
    jmp vpw_tog
vpw_lo_s:
    pin_set 0 [19]
    jmp vpw_tog
vpw_hi:
    ; Active high: 0=short(20c), 1=long(40c)
    mov r0, r3
    bnz vpw_hi_l
    pin_set 1 [19]
    jmp vpw_tog
vpw_hi_l:
    pin_set 1 [29]
    nop       [9]
vpw_tog:
    xori r2, 1
    ret
