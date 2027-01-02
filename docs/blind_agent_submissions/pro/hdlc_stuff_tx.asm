; hdlc_stuff_tx - Lane 0 HDLC framing with 5-ones zero-bit stuffing (8 cycles/bit, LSB-first)
; Total instructions: 215 words (limit 256)

pin_out 0, 1
pin_oe_byte 0x01
pull r2
pull r0
movi r3, 8
shl8_lp:
  mov r1, r0
  add r0
  djnz shl8_lp dly=1
mov r1, r2
add r0
movi r1, 1
movi r3, 5

; Opening flag 0x7E = 0,1,1,1,1,1,1,0 (unstuffed, 8c/bit)
pin_out 0, 0 dly=7
pin_out 0, 1 dly=23
pin_out 0, 1 dly=23
pin_out 0, 0 dly=2

; Payload b0[0..7] then b1[0..7] (LSB-first, bit-stuffed, 8c/bit)
bit_0:
  mov r2, r0
  and r0
  ifz jmp b0_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_1 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_1 dly=1
b0_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_1:
  mov r2, r0
  and r0
  ifz jmp b1_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_2 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_2 dly=1
b1_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_2:
  mov r2, r0
  and r0
  ifz jmp b2_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_3 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_3 dly=1
b2_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_3:
  mov r2, r0
  and r0
  ifz jmp b3_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_4 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_4 dly=1
b3_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_4:
  mov r2, r0
  and r0
  ifz jmp b4_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_5 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_5 dly=1
b4_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_5:
  mov r2, r0
  and r0
  ifz jmp b5_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_6 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_6 dly=1
b5_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_6:
  mov r2, r0
  and r0
  ifz jmp b6_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_7 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_7 dly=1
b6_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_7:
  mov r2, r0
  and r0
  ifz jmp b7_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_8 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_8 dly=1
b7_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_8:
  mov r2, r0
  and r0
  ifz jmp b8_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_9 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_9 dly=1
b8_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_9:
  mov r2, r0
  and r0
  ifz jmp b9_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_10 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_10 dly=1
b9_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_10:
  mov r2, r0
  and r0
  ifz jmp b10_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_11 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_11 dly=1
b10_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_11:
  mov r2, r0
  and r0
  ifz jmp b11_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_12 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_12 dly=1
b11_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_12:
  mov r2, r0
  and r0
  ifz jmp b12_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_13 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_13 dly=1
b12_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_13:
  mov r2, r0
  and r0
  ifz jmp b13_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_14 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_14 dly=1
b13_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_14:
  mov r2, r0
  and r0
  ifz jmp b14_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz bit_15 dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp bit_15 dly=1
b14_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

bit_15:
  mov r2, r0
  and r0
  ifz jmp b15_zero dly=1
  mov r0, r2
  shf_out 0 lsb
  djnz close_flag dly=1
  movi r3, 5 dly=4
  pin_out 0, 0
  jmp close_flag dly=1
b15_zero:
  mov r0, r2
  shf_out 0 lsb
  movi r3, 5 dly=1

; Closing flag 0x7E = 0,1,1,1,1,1,1,0 (unstuffed, 8c/bit), return HIGH and halt
close_flag:
  nop dly=4
  pin_out 0, 0 dly=7
  pin_out 0, 1 dly=23
  pin_out 0, 1 dly=23
  pin_out 0, 0 dly=7
  pin_out 0, 1 dly=3
  halt
