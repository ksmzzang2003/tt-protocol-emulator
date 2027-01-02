  pin_oe_byte 0x00
  movi r2, 0
  movi r3, 8
  wait_edge 0, 0 dly=3

b0_loop:
  pin_in r1, 0
  mov r0, r2
  shr r0
  mov r2, r0 dly=4
  pin_in r0, 0
  xor r0
  ifnz movi r1, 0x80
  ifz movi r1, 0
  mov r0, r2
  add r2
  djnz b0_loop dly=1

  pin_in r1, 0
  push r2
  movi r2, 0
  movi r3, 8 dly=2
  jmp b1_mid dly=1

b1_loop:
  pin_in r1, 0
  mov r0, r2
  shr r0
  mov r2, r0 dly=4
b1_mid:
  pin_in r0, 0
  xor r0
  ifnz movi r1, 0x80
  ifz movi r1, 0
  mov r0, r2
  add r2
  djnz b1_loop dly=1

  push r2
  halt
