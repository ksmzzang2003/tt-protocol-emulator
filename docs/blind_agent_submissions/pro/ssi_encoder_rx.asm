; Setup: pre-set CLK (pin 1) HIGH before enabling OE, hold >= 8c
pin_out 1, 1
pin_oe_byte 0x02
nop dly=8              ; 1 + 9 = 10c CLK=1 idle

; Byte 0 (MSB first: bits 0..7)
; bit 0 (b0[7])
pin_out 1, 0 dly=9     ; 10c LOW (1st falling edge latches encoder)
pin_out 1, 1 dly=8     ; 9c HIGH (cycles 0..8)
shf_in 0 msb           ; 1c HIGH (cycle 9 -> 9c after CLK=1)
; bit 1 (b0[6])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 2 (b0[5])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 3 (b0[4])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 4 (b0[3])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 5 (b0[2])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 6 (b0[1])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 7 (b0[0])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb

; Byte 1 (MSB first: bits 8..15); push b0 during pulse 8 LOW
; bit 8 (b1[7])
pin_out 1, 0 dly=8     ; 9c LOW
push r0                ; 1c LOW (total 10c LOW; pushes b0)
pin_out 1, 1 dly=8     ; 9c HIGH (cycles 0..8)
shf_in 0 msb           ; 1c HIGH (cycle 9 -> 9c after CLK=1)
; bit 9 (b1[6])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 10 (b1[5])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 11 (b1[4])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 12 (b1[3])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 13 (b1[2])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 14 (b1[1])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb
; bit 15 (b1[0])
pin_out 1, 0 dly=9
pin_out 1, 1 dly=8
shf_in 0 msb

; Push b1, hold CLK=1 >= 8c, and halt
push r0                ; 1c HIGH (pushes b1)
nop dly=8              ; 9c HIGH (1 + 9 = 10c idle HIGH after pulse 15)
halt
