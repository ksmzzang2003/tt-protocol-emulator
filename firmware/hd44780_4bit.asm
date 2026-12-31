; HD44780 Character LCD 4-Bit Parallel Nibble Strobe TX
; Pins [3:0] = D7..D4 via pin_set, Pin 1 (wait: Pin 4 side 0x8) = EN strobe.
.lane 3
.clock_hz 60000000

    pin_set 0x00 [7]
hd_n:
    btx_ne hd_g
    pin_set 0x00
    halt
hd_g:
    pull
    mov r3, osr
    ; High nibble strobe
    mov r0, r3
    movl r2, 4
    shr r0, r2
    andi r0, 0x0F
    .timing_begin hd44780_en exact=12
    pin_set_r r0 side 0x8 [5]
    nop          side 0x0 [5]
    .timing_end hd44780_en
    ; Low nibble strobe
    mov r0, r3
    andi r0, 0x0F
    pin_set_r r0 side 0x8 [5]
    nop          side 0x0 [5]
    jmp hd_n
