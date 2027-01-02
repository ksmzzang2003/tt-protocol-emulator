; dht22_sensor_od - Chronos-7 Lane 0 DHT22 Sensor (Open-Drain)

; 1. Configure open-drain on pin 0 and release bus Hi-Z HIGH
  od_cfg 0x01
  pin_out 0, 1
  pin_oe_byte 0x01

; Pre-fetch b0 and b1 from TX FIFO during initial 20c host HIGH
  pull r0             ; r0 = b0 (8-bit)
  pull r2             ; r2 = b1 (8-bit)

; 2. Wait for host idle HIGH, start pulse LOW, then release HIGH
  wait_pin 0, 1
  wait_pin 0, 0
  wait_pin 0, 1

; 3. Presence response: pull LOW for 20c while packing {b0, b1} into r2
  pin_out 0, 0        ; c0: pull LOW
  mov r1, r0          ; c1..2: b0 << 1
  add r0
  mov r1, r0          ; c3..4: b0 << 2
  add r0
  mov r1, r0          ; c5..6: b0 << 3
  add r0
  mov r1, r0          ; c7..8: b0 << 4
  add r0
  mov r1, r0          ; c9..10: b0 << 5
  add r0
  mov r1, r0          ; c11..12: b0 << 6
  add r0
  mov r1, r0          ; c13..14: b0 << 7
  add r0
  mov r1, r0          ; c15..16: b0 << 8
  add r0
  mov r1, r2          ; c17: r1 = b1
  add r0              ; c18: r0 = {b0, b1}
  mov r2, r0          ; c19: r2 = {b0, b1} (total 20c LOW)

; Release HIGH for 20c and initialize 16-bit loop counter
  pin_out 0, 1 dly=18 ; c0..18: release HIGH (19c)
  movi r3, 16         ; c19: 16 bits total (total 20c HIGH)

; 4. Send 16 bits MSB-first (b0[7..0], then b1[7..0])
bit_loop:
  pin_out 0, 0        ; c0: start-of-bit LOW
  movi r0, 0          ; c1
  movi r1, 0          ; c2
  movh r1, 0x80       ; c3: r1 = 0x8000 mask
  mov r0, r2 dly=1    ; c4..5: r0 = remaining bits
  and r0 dly=1        ; c6..7: test bit 15, update flag_z
  ifz jmp bit_zero dly=1 ; c8..9: total 10c LOW (taken or not taken)

; Bit == 1: release HIGH for 24c total (16 + 2 + 6 in bit_tail)
  pin_out 0, 1 dly=15 ; c0..15: release HIGH (16c)
  jmp bit_tail dly=1  ; c16..17: jump to shared shift/loop tail (2c)

; Bit == 0: release HIGH for 8c total (2 + 6 in bit_tail)
bit_zero:
  pin_out 0, 1 dly=1  ; c0..1: release HIGH (2c)

bit_tail:
  mov r0, r2          ; +1c
  mov r1, r2          ; +1c
  add r0              ; +1c: r0 = r2 << 1
  mov r2, r0          ; +1c: r2 <<= 1
  djnz bit_loop dly=1 ; +2c: 6c total in bit_tail (taken or not taken)

; 5. End pulse: pull LOW for 10c, release HIGH, and halt
  pin_out 0, 0 dly=9  ; 10c LOW
  pin_out 0, 1        ; release HIGH
  halt
