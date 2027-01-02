; nec_ir_tx — NEC IR pulse-distance transmitter on Lane 0 (pin 0, push-pull, idle LOW)
; Input: 4 bytes (b0, b1, b2, b3) in TX FIFO, transmitted LSB-first per byte

  pin_oe_byte 0x01      ; pin 0 output enable (push-pull, idle LOW)

  ; Pull and pack {b1, b0} into r3, {b3, b2} into r2
  pull r3               ; r3 = b0
  pull r0               ; r0 = b1
  movi r1, 8
  shl r0                ; r0 = b1 << 8
  mov r1, r3
  add r3                ; r3 = {b1, b0}

  pull r2               ; r2 = b2
  pull r0               ; r0 = b3
  movi r1, 8
  shl r0                ; r0 = b3 << 8
  mov r1, r2
  add r2                ; r2 = {b3, b2}

  mov r0, r3            ; r0 = {b1, b0}

  ; 1. Lead mark: pin 0 = 1 for 64 cycles (32 + 32)
  pin_out 0, 1 dly=31   ; 32c HIGH
  nop dly=31            ; 32c HIGH

  ; 2. Lead space: pin 0 = 0 for 32 cycles (31 + 1)
  pin_out 0, 0 dly=30   ; 31c LOW
  movi r3, 16           ; 1c LOW, 16 bits in {b1, b0}

  ; 3a. Transmit bits 0..15 ({b1, b0}, LSB first)
half1_loop:
  pin_out 0, 1          ; 1c HIGH (mark c0)
  movi r1, 1            ; 1c HIGH (mark c1)
  and r1                ; 1c HIGH (mark c2): flag_z = (r0[0] == 0)
  ifz jmp h1_zero dly=1 ; 2c HIGH (mark c3..c4)
  shr r0                ; 1c HIGH (mark c5 -> 6c mark)
  pin_out 0, 0 dly=13   ; 14c LOW (space c0..c13)
  jmp h1_next dly=1     ; 2c LOW  (space c14..c15)
h1_zero:
  nop                   ; 1c HIGH (mark c5 -> 6c mark)
  pin_out 0, 0 dly=1    ; 2c LOW  (space c0..c1)
  movi r1, 1            ; 1c LOW  (space c2)
  shr r0                ; 1c LOW  (space c3)
h1_next:
  djnz half1_loop dly=1 ; 2c LOW  (bits 0..14: 6c/18c; bit 15: +2c below -> 8c/20c)

  mov r0, r2            ; 1c LOW, r0 = {b3, b2}
  movi r3, 16           ; 1c LOW, 16 bits in {b3, b2}

  ; 3b. Transmit bits 16..31 ({b3, b2}, LSB first)
half2_loop:
  pin_out 0, 1          ; 1c HIGH (mark c0)
  movi r1, 1            ; 1c HIGH (mark c1)
  and r1                ; 1c HIGH (mark c2): flag_z = (r0[0] == 0)
  ifz jmp h2_zero dly=1 ; 2c HIGH (mark c3..c4)
  shr r0                ; 1c HIGH (mark c5 -> 6c mark)
  pin_out 0, 0 dly=13   ; 14c LOW (space c0..c13)
  jmp h2_next dly=1     ; 2c LOW  (space c14..c15)
h2_zero:
  nop                   ; 1c HIGH (mark c5 -> 6c mark)
  pin_out 0, 0 dly=1    ; 2c LOW  (space c0..c1)
  movi r1, 1            ; 1c LOW  (space c2)
  shr r0                ; 1c LOW  (space c3)
h2_next:
  djnz half2_loop dly=1 ; 2c LOW  (6c for '0', 18c for '1')

  ; 4. Trailing stop mark: pin 0 = 1 for 6 cycles
  pin_out 0, 1 dly=5    ; 6c HIGH

  ; 5. Return pin 0 = 0 and halt
  pin_out 0, 0
  halt
