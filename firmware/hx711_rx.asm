; HX711 24-Bit Load-Cell ADC Reader — 3-Byte Clocked Read + Gain Select Pulse
; Pin 1 (side): PD_SCK, Pin 2: DOUT (data ready when low).
.lane 0
.clock_hz 60000000

    pin_set 0 side 0x0 [7]
    wait_edge 2, 1             ; DOUT falls low -> data ready!
    movl r3, 3                 ; 24 bits = 3 bytes
hx_b:
    clr_isr
    movl r1, 8
    loop_set r1, hx_e
    .timing_begin hx711_clk exact=8
    nop            side 0x1 [3]
hx_e:
    shift_in 1, 1, 2 side 0x0 [3]
    .timing_end hx711_clk
    push
    djnz r3, hx_b
    ; 25th pulse selects Channel A gain=128
    nop side 0x1 [3]
    nop side 0x0 [3]
    halt
