pin_out 0, 1              ; pre-set pin 0 HIGH before enabling output
pin_oe_byte 0x01          ; push-pull drive on pin 0 (idle HIGH: 1c)
pin_out 0, 1 dly=1        ; hold idle HIGH (total 3c)
crc_cfg 8, 0              ; CRC-8, non-reflected (total 4c)
crc_poly_lo 0x31          ; polynomial 0x31 (total 5c)
crc_seed_lo 0xFF          ; seed 0x000000FF (total 6c)
pull r0                   ; load b0 (total 7c+ idle HIGH)
pull r1                   ; load b1 (total 8c+ idle HIGH)

pin_out 0, 0 dly=15       ; 16-cycle LOW sync header

; Shift out b0 MSB-first at exact 8 cycles/bit with CRC stepping
shf_out 0 msb crc dly=7   ; b0[7]: 8c
shf_out 0 msb crc dly=7   ; b0[6]: 8c
shf_out 0 msb crc dly=7   ; b0[5]: 8c
shf_out 0 msb crc dly=7   ; b0[4]: 8c
shf_out 0 msb crc dly=7   ; b0[3]: 8c
shf_out 0 msb crc dly=7   ; b0[2]: 8c
shf_out 0 msb crc dly=7   ; b0[1]: 8c
shf_out 0 msb crc dly=6   ; b0[0]: 7c
mov r0, r1                ; b0[0]: +1c = 8c; load b1 into r0

; Shift out b1 MSB-first at exact 8 cycles/bit with CRC stepping
shf_out 0 msb crc dly=7   ; b1[7]: 8c
shf_out 0 msb crc dly=7   ; b1[6]: 8c
shf_out 0 msb crc dly=7   ; b1[5]: 8c
shf_out 0 msb crc dly=7   ; b1[4]: 8c
shf_out 0 msb crc dly=7   ; b1[3]: 8c
shf_out 0 msb crc dly=7   ; b1[2]: 8c
shf_out 0 msb crc dly=7   ; b1[1]: 8c
shf_out 0 msb crc dly=6   ; b1[0]: 7c
mov r0, crc               ; b1[0]: +1c = 8c; load CRC-8 into r0

; Shift out CRC-8 MSB-first at exact 8 cycles/bit
shf_out 0 msb dly=7       ; crc[7]: 8c
shf_out 0 msb dly=7       ; crc[6]: 8c
shf_out 0 msb dly=7       ; crc[5]: 8c
shf_out 0 msb dly=7       ; crc[4]: 8c
shf_out 0 msb dly=7       ; crc[3]: 8c
shf_out 0 msb dly=7       ; crc[2]: 8c
shf_out 0 msb dly=7       ; crc[1]: 8c
shf_out 0 msb dly=7       ; crc[0]: 8c

pin_out 0, 1 dly=7        ; return pin 0 to idle HIGH (8c >= 4c)
halt
