; MICROWIRE 93C46 Serial EEPROM Master TX — Active-High CS + Start Bit + Cmd
; Pin 0: DI, Pin 1 (side): SK, Pin 2: DO (MISO), Pin 3: CS (active HIGH!).
.lane 2
.clock_hz 60000000

    pin_set 0x00 [3]
    pin_set 0x08 [3]           ; CS high!
    ; Emit mandatory '1' start bit
    pin_set 0x09 side 0x0 [3]
    nop          side 0x1 [3]
mw_n:
    btx_ne mw_g
    pin_set 0x00 [3]           ; drop CS
    halt
mw_g:
    pull
    movl r1, 8
    loop_set r1, mw_e
    .timing_begin microwire_bit exact=8
    shift_out 1, 1 side 0x0 [3]
mw_e:
    nop            side 0x1 [3]
    .timing_end microwire_bit
    jmp mw_n
