; hdlc_stuff_tx - Lane 0 (pin 0 = TX, push-pull, idle HIGH, 8 cycles/bit, LSB-first)

  pin_out 0, 1            ; set pin_out[0]=1 before enabling OE
  pin_oe_byte 0x01 dly=7  ; drive pin 0 HIGH for 8 cycles (>= 4 cycles idle)
  pull r2                 ; r2 = b0 (pin 0 stays HIGH if waiting)
  pull r0                 ; r0 = b1
  movi r1, 8
  shl r0                  ; r0 = b1 << 8
  mov r1, r2              ; r1 = b0
  add r0                  ; r0 = (b1 << 8) | b0
  mov r2, r0              ; save {b1, b0} in r2 during opening flag

; Opening flag: unstuffed 0x7E (0, 1, 1, 1, 1, 1, 1, 0), 8c/bit
  movi r0, 0x7E
  movi r3, 7
open_flag_lp:
  shf_out 0 lsb dly=5     ; 6c
  djnz open_flag_lp dly=1 ; 2c -> 8c/bit for bits 0..6
  shf_out 0 lsb           ; 1c (bit 7 = 0 of 0x7E)
  mov r0, r2              ; 1c (r0 = {b1, b0})
  movi r3, 5              ; 1c (consecutive-1s countdown: 5 -> stuffed 0)
  movi r1, 1              ; 1c
  and r1 dly=1            ; 2c (test bit 0; writes to r1, keeps r0)
  ifz jmp b0_0 dly=1      ; 2c -> total 8c for bit 7 of opening flag

; Payload bit 0
b0_1:
  shf_out 0 lsb dly=1
  djnz ns_0 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_0 dly=1
b0_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_0 dly=1
ns_0:
  movi r1, 1
  and r1
  ifz jmp b1_0 dly=1

; Payload bit 1
b1_1:
  shf_out 0 lsb dly=1
  djnz ns_1 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_1 dly=1
b1_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_1 dly=1
ns_1:
  movi r1, 1
  and r1
  ifz jmp b2_0 dly=1

; Payload bit 2
b2_1:
  shf_out 0 lsb dly=1
  djnz ns_2 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_2 dly=1
b2_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_2 dly=1
ns_2:
  movi r1, 1
  and r1
  ifz jmp b3_0 dly=1

; Payload bit 3
b3_1:
  shf_out 0 lsb dly=1
  djnz ns_3 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_3 dly=1
b3_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_3 dly=1
ns_3:
  movi r1, 1
  and r1
  ifz jmp b4_0 dly=1

; Payload bit 4
b4_1:
  shf_out 0 lsb dly=1
  djnz ns_4 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_4 dly=1
b4_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_4 dly=1
ns_4:
  movi r1, 1
  and r1
  ifz jmp b5_0 dly=1

; Payload bit 5
b5_1:
  shf_out 0 lsb dly=1
  djnz ns_5 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_5 dly=1
b5_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_5 dly=1
ns_5:
  movi r1, 1
  and r1
  ifz jmp b6_0 dly=1

; Payload bit 6
b6_1:
  shf_out 0 lsb dly=1
  djnz ns_6 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_6 dly=1
b6_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_6 dly=1
ns_6:
  movi r1, 1
  and r1
  ifz jmp b7_0 dly=1

; Payload bit 7
b7_1:
  shf_out 0 lsb dly=1
  djnz ns_7 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_7 dly=1
b7_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_7 dly=1
ns_7:
  movi r1, 1
  and r1
  ifz jmp b8_0 dly=1

; Payload bit 8
b8_1:
  shf_out 0 lsb dly=1
  djnz ns_8 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_8 dly=1
b8_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_8 dly=1
ns_8:
  movi r1, 1
  and r1
  ifz jmp b9_0 dly=1

; Payload bit 9
b9_1:
  shf_out 0 lsb dly=1
  djnz ns_9 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_9 dly=1
b9_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_9 dly=1
ns_9:
  movi r1, 1
  and r1
  ifz jmp b10_0 dly=1

; Payload bit 10
b10_1:
  shf_out 0 lsb dly=1
  djnz ns_10 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_10 dly=1
b10_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_10 dly=1
ns_10:
  movi r1, 1
  and r1
  ifz jmp b11_0 dly=1

; Payload bit 11
b11_1:
  shf_out 0 lsb dly=1
  djnz ns_11 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_11 dly=1
b11_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_11 dly=1
ns_11:
  movi r1, 1
  and r1
  ifz jmp b12_0 dly=1

; Payload bit 12
b12_1:
  shf_out 0 lsb dly=1
  djnz ns_12 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_12 dly=1
b12_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_12 dly=1
ns_12:
  movi r1, 1
  and r1
  ifz jmp b13_0 dly=1

; Payload bit 13
b13_1:
  shf_out 0 lsb dly=1
  djnz ns_13 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_13 dly=1
b13_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_13 dly=1
ns_13:
  movi r1, 1
  and r1
  ifz jmp b14_0 dly=1

; Payload bit 14
b14_1:
  shf_out 0 lsb dly=1
  djnz ns_14 dly=1
  movi r3, 5 dly=3
  pin_out 0, 0 dly=1
  jmp ns_14 dly=1
b14_0:
  shf_out 0 lsb
  movi r3, 5
  jmp ns_14 dly=1
ns_14:
  movi r1, 1
  and r1
  ifz jmp b15_0 dly=1

; Payload bit 15 (still stuffs 0 if 5th consecutive 1)
b15_1:
  shf_out 0 lsb dly=1
  djnz ns_15 dly=1
  nop dly=3
  pin_out 0, 0 dly=1
  jmp ns_15 dly=1
b15_0:
  shf_out 0 lsb dly=1
  jmp ns_15 dly=1
ns_15:
  movi r0, 0x7E dly=1
  movi r3, 8 dly=1

; Closing flag: unstuffed 0x7E (0, 1, 1, 1, 1, 1, 1, 0), 8c/bit
close_flag_lp:
  shf_out 0 lsb dly=5
  djnz close_flag_lp dly=1

; Return pin 0 HIGH and halt
  pin_out 0, 1
  halt
