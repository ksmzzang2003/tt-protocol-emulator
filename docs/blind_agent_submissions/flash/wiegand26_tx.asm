; wiegand26_tx for Chronos-7 Lane 0 (pin 0 = D0, pin 1 = D1, push-pull)
; Idle: D0=1, D1=1 (0x03) | Bit 0: D0=0, D1=1 (0x02) for 6c | Bit 1: D0=1, D1=0 (0x01) for 6c
; Inter-pulse idle: 12c (0x03)

start:
    pin_out_byte 0x03           ; 1c: pre-set D0=1, D1=1 before enabling OE (no collision)
    pin_oe_byte 0x03 dly=3      ; 4c: enable push-pull on pin 0 and pin 1, idle HIGH
    pull r2                     ; 1c: b0
    movi r3, 8                  ; 1c: 8 bits in b0
    jmp bit_loop_b0 dly=1       ; 2c: enter b0 loop (total init idle = 13c >= 4c)

; --- Byte 0 (8 bits, MSB-first) ---
next_bit_b0:
    mov r0, r2                  ; 1c
    mov r1, r2                  ; 1c
    add r2 dly=1                ; 2c: r2 <<= 1
bit_loop_b0:
    mov r0, r2                  ; 1c
    movi r1, 0x80               ; 1c
    and r0                      ; 1c: Z=1 if bit7 == 0, Z=0 if bit7 == 1
    ifz jmp send_zero_b0 dly=1  ; 2c (taken or not taken)
    pin_out_byte 0x01 dly=3     ; 4c: D0=1, D1=0
    jmp pulse_done_b0 dly=1     ; 2c: total 0x01 = 6c
send_zero_b0:
    pin_out_byte 0x02 dly=5     ; 6c: D0=0, D1=1 (total 0x02 = 6c)
pulse_done_b0:
    pin_out_byte 0x03           ; 1c: return to idle D0=1, D1=1
    djnz next_bit_b0 dly=1      ; 2c: intra-byte idle = 1 + 2 + 4 + 5 = 12c
    pull r2                     ; 1c: b1
    movi r3, 8                  ; 1c: 8 bits in b1
    jmp bit_loop_b1 dly=1       ; 2c: inter-byte idle = 1 + 2 + 4 + 5 = 12c

; --- Byte 1 (8 bits, MSB-first) ---
next_bit_b1:
    mov r0, r2                  ; 1c
    mov r1, r2                  ; 1c
    add r2 dly=1                ; 2c: r2 <<= 1
bit_loop_b1:
    mov r0, r2                  ; 1c
    movi r1, 0x80               ; 1c
    and r0                      ; 1c: Z=1 if bit7 == 0, Z=0 if bit7 == 1
    ifz jmp send_zero_b1 dly=1  ; 2c (taken or not taken)
    pin_out_byte 0x01 dly=3     ; 4c: D0=1, D1=0
    jmp pulse_done_b1 dly=1     ; 2c: total 0x01 = 6c
send_zero_b1:
    pin_out_byte 0x02 dly=5     ; 6c: D0=0, D1=1 (total 0x02 = 6c)
pulse_done_b1:
    pin_out_byte 0x03           ; 1c: return to idle D0=1, D1=1
    djnz next_bit_b1 dly=1      ; 2c: intra-byte idle = 1 + 2 + 4 + 5 = 12c
    pull r2                     ; 1c: b2
    movi r3, 8                  ; 1c: 8 bits in b2
    jmp bit_loop_b2 dly=1       ; 2c: inter-byte idle = 1 + 2 + 4 + 5 = 12c

; --- Byte 2 (8 bits, MSB-first) ---
next_bit_b2:
    mov r0, r2                  ; 1c
    mov r1, r2                  ; 1c
    add r2 dly=1                ; 2c: r2 <<= 1
bit_loop_b2:
    mov r0, r2                  ; 1c
    movi r1, 0x80               ; 1c
    and r0                      ; 1c: Z=1 if bit7 == 0, Z=0 if bit7 == 1
    ifz jmp send_zero_b2 dly=1  ; 2c (taken or not taken)
    pin_out_byte 0x01 dly=3     ; 4c: D0=1, D1=0
    jmp pulse_done_b2 dly=1     ; 2c: total 0x01 = 6c
send_zero_b2:
    pin_out_byte 0x02 dly=5     ; 6c: D0=0, D1=1 (total 0x02 = 6c)
pulse_done_b2:
    pin_out_byte 0x03           ; 1c: return to idle D0=1, D1=1
    djnz next_bit_b2 dly=1      ; 2c: intra-byte idle = 1 + 2 + 4 + 5 = 12c
    pull r2                     ; 1c: b3
    movi r3, 2                  ; 1c: top 2 bits (bit 7, bit 6) in b3
    jmp bit_loop_b3 dly=1       ; 2c: inter-byte idle = 1 + 2 + 4 + 5 = 12c

; --- Byte 3 (top 2 bits: bit 7, bit 6) ---
next_bit_b3:
    mov r0, r2                  ; 1c
    mov r1, r2                  ; 1c
    add r2 dly=1                ; 2c: r2 <<= 1
bit_loop_b3:
    mov r0, r2                  ; 1c
    movi r1, 0x80               ; 1c
    and r0                      ; 1c: Z=1 if bit7 == 0, Z=0 if bit7 == 1
    ifz jmp send_zero_b3 dly=1  ; 2c (taken or not taken)
    pin_out_byte 0x01 dly=3     ; 4c: D0=1, D1=0
    jmp pulse_done_b3 dly=1     ; 2c: total 0x01 = 6c
send_zero_b3:
    pin_out_byte 0x02 dly=5     ; 6c: D0=0, D1=1 (total 0x02 = 6c)
pulse_done_b3:
    pin_out_byte 0x03           ; 1c: return to idle D0=1, D1=1
    djnz next_bit_b3 dly=1      ; 2c: intra-byte idle = 1 + 2 + 4 + 5 = 12c
    nop dly=8                   ; 9c: hold D0=1, D1=1 (total trailing idle = 12c)
    halt
