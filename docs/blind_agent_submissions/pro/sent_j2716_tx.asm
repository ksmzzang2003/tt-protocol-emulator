; sent_j2716_tx - Lane 0 push-pull SENT (SAE J2716) transmitter
; pin 0 = TX (push-pull, pin_oe_byte 0x01, idle HIGH)
; Pre-pulls all 4 nibbles into r2 (n1 | n2<<4) and r3 (n3 | n4<<4) while idle HIGH
; Zero dly=0 branches, zero side= dependencies, zero shl/shr/movh/loop dependencies

; --- Setup push-pull idle HIGH (>= 4c; total 32c actively driven HIGH) ---
pin_out 0, 1
pin_oe_byte 0x01

; --- Pull & pack n1 (r2[3:0]) and n2 (r2[7:4]) ---
pull r0
movi r1, 0x0F
and r2
pull r0
movi r1, 0x0F
and r0
mov r1, r0
add r0
mov r1, r0
add r0
mov r1, r0
add r0
mov r1, r0
add r0
mov r1, r2
add r2

; --- Pull & pack n3 (r3[3:0]) and n4 (r3[7:4]) ---
pull r0
movi r1, 0x0F
and r3
pull r0
movi r1, 0x0F
and r0
mov r1, r0
add r0
mov r1, r0
add r0
mov r1, r0
add r0
mov r1, r0
add r0
mov r1, r3
add r3

; --- Pulse 0 (Sync/Calibration): 10c LOW + 102c HIGH = 112c ---
pin_out 0, 0 dly=9
pin_out 0, 1 dly=31
nop dly=31
nop dly=31
nop dly=5

; --- Pulse 1 (n1 = r2[3:0]): 10c LOW + (14 + 2*n1)c HIGH = 2*(12 + n1)c ---
pin_out 0, 0 dly=4
mov r0, r2
movi r1, 0x01
and r1
ifz jmp p1_b0c dly=1
pin_out 0, 1 dly=1
p1_b0c:
pin_out 0, 1 dly=1
movi r1, 0x02
and r1
ifz jmp p1_b1c dly=1
nop dly=3
p1_b1c:
movi r1, 0x04
and r1
ifz jmp p1_b2c dly=1
nop dly=7
p1_b2c:
movi r1, 0x08
and r1
ifz jmp p1_b3c dly=1
nop dly=15
p1_b3c:

; --- Pulse 2 (n2 = r2[7:4]): 10c LOW + (14 + 2*n2)c HIGH = 2*(12 + n2)c ---
pin_out 0, 0 dly=4
mov r0, r2
movi r1, 0x10
and r1
ifz jmp p2_b0c dly=1
pin_out 0, 1 dly=1
p2_b0c:
pin_out 0, 1 dly=1
movi r1, 0x20
and r1
ifz jmp p2_b1c dly=1
nop dly=3
p2_b1c:
movi r1, 0x40
and r1
ifz jmp p2_b2c dly=1
nop dly=7
p2_b2c:
movi r1, 0x80
and r1
ifz jmp p2_b3c dly=1
nop dly=15
p2_b3c:

; --- Pulse 3 (n3 = r3[3:0]): 10c LOW + (14 + 2*n3)c HIGH = 2*(12 + n3)c ---
pin_out 0, 0 dly=4
mov r0, r3
movi r1, 0x01
and r1
ifz jmp p3_b0c dly=1
pin_out 0, 1 dly=1
p3_b0c:
pin_out 0, 1 dly=1
movi r1, 0x02
and r1
ifz jmp p3_b1c dly=1
nop dly=3
p3_b1c:
movi r1, 0x04
and r1
ifz jmp p3_b2c dly=1
nop dly=7
p3_b2c:
movi r1, 0x08
and r1
ifz jmp p3_b3c dly=1
nop dly=15
p3_b3c:

; --- Pulse 4 (n4 = r3[7:4]): 10c LOW + (14 + 2*n4)c HIGH = 2*(12 + n4)c ---
pin_out 0, 0 dly=4
mov r0, r3
movi r1, 0x10
and r1
ifz jmp p4_b0c dly=1
pin_out 0, 1 dly=1
p4_b0c:
pin_out 0, 1 dly=1
movi r1, 0x20
and r1
ifz jmp p4_b1c dly=1
nop dly=3
p4_b1c:
movi r1, 0x40
and r1
ifz jmp p4_b2c dly=1
nop dly=7
p4_b2c:
movi r1, 0x80
and r1
ifz jmp p4_b3c dly=1
nop dly=15
p4_b3c:

; --- End-of-frame marker: 10c LOW, then drive HIGH and halt ---
pin_out 0, 0 dly=9
pin_out 0, 1
halt
