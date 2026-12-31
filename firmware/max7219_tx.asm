; MAX7219 8x8 LED Matrix Driver TX — 16-bit Frame (Addr + Data) + CS Latch
; Pin 0: DIN, Pin 1 (side): CLK, Pin 2 (or 0x04): LOAD/CS_N.
.lane 0
.clock_hz 60000000

    pin_set 0x04 [3]           ; LOAD high
    pin_set 0x00 [3]           ; LOAD low
m7_n:
    btx_ne m7_g
    pin_set 0x04 [7]           ; latch pulse!
    pin_set 0x00 [3]
    halt
m7_g:
    pull
    movl r1, 8
    loop_set r1, m7_e
    .timing_begin max7219_bit exact=8
    shift_out 1, 1 side 0x0 [3]
m7_e:
    nop            side 0x1 [3]
    .timing_end max7219_bit
    jmp m7_n
