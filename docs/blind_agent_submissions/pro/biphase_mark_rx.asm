pin_oe_byte 0x00
movi r2, 0
wait_edge 0, 0 dly=2
pin_in r3, 0 dly=7
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_1 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_1 dly=1
z_1:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_1:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_2 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_2 dly=1
z_2:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_2:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_3 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_3 dly=1
z_3:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_3:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_4 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_4 dly=1
z_4:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_4:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_5 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_5 dly=1
z_5:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_5:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_6 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_6 dly=1
z_6:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_6:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_7 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_7 dly=1
z_7:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_7:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_8 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_8 dly=1
z_8:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_8:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
push r2
ifz jmp z_9 dly=1
pin_in r3, 0
movi r2, 0x80
jmp s2_9 dly=4
z_9:
pin_in r3, 0
movi r2, 0 dly=5
s2_9:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_10 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_10 dly=1
z_10:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_10:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_11 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_11 dly=1
z_11:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_11:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_12 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_12 dly=1
z_12:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_12:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_13 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_13 dly=1
z_13:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_13:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_14 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_14 dly=1
z_14:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_14:
pin_in r0, 0
mov r1, r3
xor r0
wait_edge 0, 2
ifz jmp z_15 dly=1
pin_in r3, 0
movi r0, 0x100
mov r1, r2
add r0
shr r0
mov r2, r0
jmp s2_15 dly=1
z_15:
pin_in r3, 0
mov r0, r2
shr r0
mov r2, r0 dly=4
s2_15:
pin_in r0, 0
mov r1, r3
xor r0
ifz jmp z_fin dly=1
movi r0, 0x100
mov r1, r2
add r0
shr r0
push r0
halt
z_fin:
mov r0, r2
shr r0
push r0
halt
