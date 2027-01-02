; dmx512_tx - Lane 0 push-pull DMX512 transmitter (8N2, 10c/bit)
  pin_out 0, 1           ; 1c: preset pin 0 HIGH before enabling OE
  pin_oe_byte 0x01 dly=4 ; 5c: enable push-pull on pin 0, drive HIGH
  movi r3, 5             ; 1c: 5 bytes to transmit (6c active HIGH >= 4c)

  ; BREAK: 96 cycles LOW (>= 88c required)
  pin_out 0, 0 dly=31    ; 32c LOW
  nop dly=31             ; 32c LOW (64c)
  nop dly=31             ; 32c LOW (96c)

  ; MAB: 12 cycles HIGH (>= 8c required)
  pin_out 0, 1 dly=10    ; 11c HIGH (+1c pull r0 below = 12c)

byte_lp:
  pull r0                ; 1c HIGH (completes 12c MAB for b0, 20c stop for b1..b4)
  pin_out 0, 0 dly=9     ; 10c LOW  (start bit)
  shf_out 0 lsb dly=9    ; 10c (data bit 0)
  shf_out 0 lsb dly=9    ; 10c (data bit 1)
  shf_out 0 lsb dly=9    ; 10c (data bit 2)
  shf_out 0 lsb dly=9    ; 10c (data bit 3)
  shf_out 0 lsb dly=9    ; 10c (data bit 4)
  shf_out 0 lsb dly=9    ; 10c (data bit 5)
  shf_out 0 lsb dly=9    ; 10c (data bit 6)
  shf_out 0 lsb dly=9    ; 10c (data bit 7)
  pin_out 0, 1 dly=15    ; 16c HIGH (2 stop bits = 16 + 3 + 1 = 20c)
  djnz byte_lp dly=2     ; 3c HIGH (dly>=1: 3c taken or not taken)

  nop                    ; 1c HIGH (completes 20c stop bits for b4)
  halt                   ; hold pin 0 HIGH
