; ssi_encoder_rx - Lane 0 SSI rotary encoder receiver
; pin 1 = CLK (push-pull output, idle HIGH), pin 0 = DATA (input)

  pin_out 1, 1           ; 1c: pre-set CLK=1 before enabling OE (zero glitch)
  pin_oe_byte 0x02 dly=8 ; 9c: drive pin 1 output (CLK=1)
  movi r3, 8             ; 1c: 8 bits for b0 (total 10c CLK=1 >= 8c)

b0_lp:
  pin_out 1, 0 dly=9     ; 10c: CLK=0
  pin_out 1, 1 dly=6     ;  7c: CLK=1 (cycles 0..6)
  shf_in 0 msb           ;  1c: sample DATA at cycle 7 of CLK=1
  djnz b0_lp dly=1       ;  2c: CLK=1 (cycles 8..9) -> 10c HIGH

  pin_out 1, 0 dly=5     ;  6c: CLK=0 for pulse 8 LOW (cycles 0..5)
  push r0                ;  1c: push b0 (cycle 6)
  movi r3, 8             ;  1c: 8 bits for b1 (cycle 7)
  jmp b1_high dly=1      ;  2c: CLK=0 (cycles 8..9) -> 10c LOW

b1_lp:
  pin_out 1, 0 dly=9     ; 10c: CLK=0
b1_high:
  pin_out 1, 1 dly=6     ;  7c: CLK=1 (cycles 0..6)
  shf_in 0 msb           ;  1c: sample DATA at cycle 7 of CLK=1
  djnz b1_lp dly=1       ;  2c: CLK=1 (cycles 8..9) -> 10c HIGH

  push r0                ;  1c: push b1 (CLK=1)
  nop dly=7              ;  8c: hold CLK=1 >= 8c after 16th pulse
  halt
