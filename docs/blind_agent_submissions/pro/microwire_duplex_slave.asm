pin_oe_byte 0x01

; Byte 0
pull r0
shf_out 0 msb
mov r2, r0
movi r0, 0
movi r3, 7
b0_lp:
  wait_edge 1, 0
  shf_in 2 msb
  mov r1, r0
  mov r0, r2
  wait_edge 1, 1
  shf_out 0 msb
  mov r2, r0
  mov r0, r1
  djnz b0_lp dly=1
wait_edge 1, 0
shf_in 2 msb
wait_edge 1, 1
push r0

; Byte 1
pull r0
shf_out 0 msb
mov r2, r0
movi r0, 0
movi r3, 7
b1_lp:
  wait_edge 1, 0
  shf_in 2 msb
  mov r1, r0
  mov r0, r2
  wait_edge 1, 1
  shf_out 0 msb
  mov r2, r0
  mov r0, r1
  djnz b1_lp dly=1
wait_edge 1, 0
shf_in 2 msb
wait_edge 1, 1
push r0
halt
