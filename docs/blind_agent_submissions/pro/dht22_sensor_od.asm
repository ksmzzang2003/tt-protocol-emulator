; dht22_sensor_od - Chronos-7 Lane 0 open-drain DHT22 sensor responder
; pin 0 = DATA (od_cfg 0x01, pin_oe_byte 0x01; 1 = Hi-Z HIGH, 0 = pull LOW)

od_cfg 0x01
pin_out 0, 1
pin_oe_byte 0x01

wait_pin 0, 1
wait_pin 0, 0
pull r0
wait_pin 0, 1

pin_out 0, 0 dly=19
pin_out 0, 1 dly=18
movi r3, 8

b0_loop:
pin_out 0, 0 dly=4
mov r2, r0
movi r1, 0x80
and r0
ifnz jmp b0_one dly=1

pin_out 0, 1 dly=2
mov r0, r2
mov r1, r0
add r0
djnz b0_loop dly=1
pin_out 0, 0
pull r0
movi r3, 8
jmp b1_test dly=1

b0_one:
pin_out 0, 1 dly=18
mov r0, r2
mov r1, r0
add r0
djnz b0_loop dly=1
pin_out 0, 0
pull r0
movi r3, 8
jmp b1_test dly=1

b1_loop:
pin_out 0, 0 dly=4
b1_test:
mov r2, r0
movi r1, 0x80
and r0
ifnz jmp b1_one dly=1

pin_out 0, 1 dly=2
mov r0, r2
mov r1, r0
add r0
djnz b1_loop dly=1
pin_out 0, 0 dly=9
pin_out 0, 1
halt

b1_one:
pin_out 0, 1 dly=18
mov r0, r2
mov r1, r0
add r0
djnz b1_loop dly=1
pin_out 0, 0 dly=9
pin_out 0, 1
halt
