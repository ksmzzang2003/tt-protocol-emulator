; nec_ir_tx - Lane 0 push-pull NEC IR transmitter (LSB-first per byte)
; r0: ALU scratch, r1: bitmask, r2: current byte, r3: djnz loop counter
; Timing: lead mark 64c, lead space 32c, bit mark 6c,
;         bit 0 space 6c, bit 1 space 18c, trailing stop mark 6c

  pin_oe_byte 0x01          ; push-pull pin 0 TX, idle LOW
  pull r2                   ; wait for byte 0 (pin 0 stays 0)
  movi r1, 1                ; mask = 0x01 (LSB first)
  movi r3, 7                ; loop bits 0..6 (bit 7 handled right after)

  ; Lead mark: pin 0 = 1 for 64 cycles (32 + 32)
  pin_out 0, 1 dly=31       ; 32c HIGH
  nop dly=31                ; 32c HIGH -> total 64c

  ; Lead space: pin 0 = 0 for 32 cycles
  pin_out 0, 0 dly=31       ; 32c LOW

; --- Byte 0 ---
b0_lp:
  pin_out 0, 1              ; c0 (1c) mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c) r0 = byte & mask, updates flag_z
  ifz jmp b0_z dly=1        ; c3-c4 (2c) taken or not taken
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=11       ; c6-c17 (12c) bit 1 space
  jmp b0_next dly=1         ; c18-c19 (2c)
b0_z:
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=1        ; c6-c7 (2c) bit 0 space
b0_next:
  add r1                    ; +1c (z: c8, o: c20) r1 <<= 1
  djnz b0_lp dly=2          ; +3c (z: 6c space, o: 18c space)

  pin_out 0, 1              ; c0 (1c) bit 7 mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c) test bit 7 (r1 == 128)
  ifz jmp b0_b7_z dly=1     ; c3-c4 (2c)
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=12       ; c6-c18 (13c) bit 1 space
  jmp b0_b7_prep dly=1      ; c19-c20 (2c)
b0_b7_z:
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=2        ; c6-c8 (3c) bit 0 space
b0_b7_prep:
  pull r2                   ; +1c (z: c9, o: c21) fetch byte 1
  movi r1, 1                ; +1c (z: c10, o: c22)
  movi r3, 7                ; +1c (z: c11, o: c23) -> z: 6c, o: 18c space

; --- Byte 1 ---
b1_lp:
  pin_out 0, 1              ; c0 (1c) mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c)
  ifz jmp b1_z dly=1        ; c3-c4 (2c)
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=11       ; c6-c17 (12c)
  jmp b1_next dly=1         ; c18-c19 (2c)
b1_z:
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=1        ; c6-c7 (2c)
b1_next:
  add r1                    ; +1c r1 <<= 1
  djnz b1_lp dly=2          ; +3c -> z: 6c, o: 18c space

  pin_out 0, 1              ; c0 (1c) bit 7 mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c) test bit 7 (r1 == 128)
  ifz jmp b1_b7_z dly=1     ; c3-c4 (2c)
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=12       ; c6-c18 (13c)
  jmp b1_b7_prep dly=1      ; c19-c20 (2c)
b1_b7_z:
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=2        ; c6-c8 (3c)
b1_b7_prep:
  pull r2                   ; +1c fetch byte 2
  movi r1, 1                ; +1c
  movi r3, 7                ; +1c -> z: 6c, o: 18c space

; --- Byte 2 ---
b2_lp:
  pin_out 0, 1              ; c0 (1c) mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c)
  ifz jmp b2_z dly=1        ; c3-c4 (2c)
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=11       ; c6-c17 (12c)
  jmp b2_next dly=1         ; c18-c19 (2c)
b2_z:
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=1        ; c6-c7 (2c)
b2_next:
  add r1                    ; +1c r1 <<= 1
  djnz b2_lp dly=2          ; +3c -> z: 6c, o: 18c space

  pin_out 0, 1              ; c0 (1c) bit 7 mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c) test bit 7 (r1 == 128)
  ifz jmp b2_b7_z dly=1     ; c3-c4 (2c)
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=12       ; c6-c18 (13c)
  jmp b2_b7_prep dly=1      ; c19-c20 (2c)
b2_b7_z:
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=2        ; c6-c8 (3c)
b2_b7_prep:
  pull r2                   ; +1c fetch byte 3
  movi r1, 1                ; +1c
  movi r3, 7                ; +1c -> z: 6c, o: 18c space

; --- Byte 3 ---
b3_lp:
  pin_out 0, 1              ; c0 (1c) mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c)
  ifz jmp b3_z dly=1        ; c3-c4 (2c)
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=11       ; c6-c17 (12c)
  jmp b3_next dly=1         ; c18-c19 (2c)
b3_z:
  mov r0, r1                ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=1        ; c6-c7 (2c)
b3_next:
  add r1                    ; +1c r1 <<= 1
  djnz b3_lp dly=2          ; +3c -> z: 6c, o: 18c space

  pin_out 0, 1              ; c0 (1c) bit 7 mark start
  mov r0, r2                ; c1 (1c)
  and r0                    ; c2 (1c) test bit 7 (r1 == 128)
  ifz jmp b3_b7_z dly=1     ; c3-c4 (2c)
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=15       ; c6-c21 (16c) bit 1 space
  jmp stop_mark dly=1       ; c22-c23 (2c) -> total 18c
b3_b7_z:
  nop                       ; c5 (1c) -> mark = 6c
  pin_out 0, 0 dly=5        ; c6-c11 (6c) bit 0 space

stop_mark:
  pin_out 0, 1 dly=5        ; 6c trailing stop mark
  pin_out 0, 0              ; return pin 0 LOW
  halt
