; wiegand26_tx - Lane 0 (pin 0 = D0, pin 1 = D1), push-pull, idle HIGH
; Transmits top 26 bits MSB-first from TX FIFO bytes (b0, b1, b2, b3[7:6])
; Pulse width: 6c LOW on D0 (bit 0) or D1 (bit 1); inter-pulse idle: 12c HIGH/HIGH

    pin_out_byte 0x03         ; preload D0=1, D1=1 before enabling OE (no 0,0 glitch)
    pin_oe_byte 0x03 dly=3    ; enable pins 0,1 push-pull, hold idle HIGH (4c)

    ; --- Byte 0 (bits 7..1 looped, bit 0 peeled) ---
    pull r0                   ; 1c (blocks safely while D0=1, D1=1 if empty)
    movi r3, 7                ; 1c
b0_lp:
    mov r1, r0                ; 1c (idle 7/12 on repeat)
    add r2                    ; 1c: r2 = (r0 + r1) = r0 << 1 (idle 8/12)
    movi r1, 128              ; 1c: mask 0x80 for bit 7 (idle 9/12)
    and r0                    ; 1c: flag_z = (bit == 0) (idle 10/12)
    ifz jmp b0_bit0 dly=1     ; 2c: taken or not taken (idle 11..12/12)
    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0
    pin_out_byte 0x03         ; 1c: idle 1/12
    jmp b0_after dly=1        ; 2c: idle 2..3/12
b0_bit0:
    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1
    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12
b0_after:
    mov r0, r2                ; 1c: idle 4/12
    djnz b0_lp dly=1          ; 2c: idle 5..6/12 (runs 7 times)
    movi r1, 128 dly=2        ; 3c: bit 0 of b0 already in r0[7] (idle 7..9/12)
    and r0                    ; 1c: idle 10/12
    ifz jmp b0l_bit0 dly=1    ; 2c: idle 11..12/12
    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0
    pin_out_byte 0x03 dly=1   ; 2c: idle 1..2/12
    jmp b0l_after dly=1       ; 2c: idle 3..4/12
b0l_bit0:
    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1
    pin_out_byte 0x03 dly=3   ; 4c: idle 1..4/12
b0l_after:

    ; --- Byte 1 (bits 7..1 looped, bit 0 peeled) ---
    pull r0                   ; 1c: idle 5/12
    movi r3, 7                ; 1c: idle 6/12
b1_lp:
    mov r1, r0                ; 1c: idle 7/12
    add r2                    ; 1c: idle 8/12
    movi r1, 128              ; 1c: idle 9/12
    and r0                    ; 1c: idle 10/12
    ifz jmp b1_bit0 dly=1     ; 2c: idle 11..12/12
    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0
    pin_out_byte 0x03         ; 1c: idle 1/12
    jmp b1_after dly=1        ; 2c: idle 2..3/12
b1_bit0:
    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1
    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12
b1_after:
    mov r0, r2                ; 1c: idle 4/12
    djnz b1_lp dly=1          ; 2c: idle 5..6/12 (runs 7 times)
    movi r1, 128 dly=2        ; 3c: bit 0 of b1 already in r0[7] (idle 7..9/12)
    and r0                    ; 1c: idle 10/12
    ifz jmp b1l_bit0 dly=1    ; 2c: idle 11..12/12
    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0
    pin_out_byte 0x03 dly=1   ; 2c: idle 1..2/12
    jmp b1l_after dly=1       ; 2c: idle 3..4/12
b1l_bit0:
    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1
    pin_out_byte 0x03 dly=3   ; 4c: idle 1..4/12
b1l_after:

    ; --- Byte 2 (bits 7..1 looped, bit 0 peeled) ---
    pull r0                   ; 1c: idle 5/12
    movi r3, 7                ; 1c: idle 6/12
b2_lp:
    mov r1, r0                ; 1c: idle 7/12
    add r2                    ; 1c: idle 8/12
    movi r1, 128              ; 1c: idle 9/12
    and r0                    ; 1c: idle 10/12
    ifz jmp b2_bit0 dly=1     ; 2c: idle 11..12/12
    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0
    pin_out_byte 0x03         ; 1c: idle 1/12
    jmp b2_after dly=1        ; 2c: idle 2..3/12
b2_bit0:
    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1
    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12
b2_after:
    mov r0, r2                ; 1c: idle 4/12
    djnz b2_lp dly=1          ; 2c: idle 5..6/12 (runs 7 times)
    movi r1, 128 dly=2        ; 3c: bit 0 of b2 already in r0[7] (idle 7..9/12)
    and r0                    ; 1c: idle 10/12
    ifz jmp b2l_bit0 dly=1    ; 2c: idle 11..12/12
    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0
    pin_out_byte 0x03 dly=1   ; 2c: idle 1..2/12
    jmp b2l_after dly=1       ; 2c: idle 3..4/12
b2l_bit0:
    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1
    pin_out_byte 0x03 dly=3   ; 4c: idle 1..4/12
b2l_after:

    ; --- Byte 3 (top 2 bits only: bit 7, then bit 6) ---
    pull r0                   ; 1c: idle 5/12
    movi r3, 2                ; 1c: idle 6/12
b3_lp:
    mov r1, r0                ; 1c: idle 7/12
    add r2                    ; 1c: idle 8/12
    movi r1, 128              ; 1c: idle 9/12
    and r0                    ; 1c: idle 10/12
    ifz jmp b3_bit0 dly=1     ; 2c: idle 11..12/12
    pin_out_byte 0x01 dly=5   ; 6c: bit 1 -> D0=1, D1=0
    pin_out_byte 0x03         ; 1c: idle 1/12
    jmp b3_after dly=1        ; 2c: idle 2..3/12
b3_bit0:
    pin_out_byte 0x02 dly=5   ; 6c: bit 0 -> D0=0, D1=1
    pin_out_byte 0x03 dly=2   ; 3c: idle 1..3/12
b3_after:
    mov r0, r2                ; 1c: idle 4/12
    djnz b3_lp dly=1          ; 2c: idle 5..6/12 (runs 2 times)

    pin_out_byte 0x03 dly=5   ; 6c: trailing idle HIGH/HIGH (total 12c)
    halt
