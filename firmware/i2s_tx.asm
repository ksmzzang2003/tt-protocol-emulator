; Philips I2S Stereo Audio Master TX — 7.5 MHz BCLK @ 60 MHz (8 cycles/bit exact!)
; Pin 0: SD (serial data, MSB-first)
; Pin 1: BCLK (side[0] = 0x1)
; Pin 2: WS / LRCK (side[1] = 0x2: 0=Left, 1=Right, transitions 1 BCLK ahead of MSB!)
; TX FIFO: [L_hi] [L_lo] [R_hi] [R_lo]
.lane 1
.clock_hz 60000000

    ; Philips I2S: assert WS=0 (Left) 1 BCLK before MSB
    pin_set 0 side 0x0 [3]     ; BCLK=0, WS=0
    nop       side 0x1 [3]     ; BCLK=1, WS=0 (1-BCLK lead!)

    ; Transmit 16 Left bits (WS=0)
    pull
    movl r1, 8
i2s_l_hi:
    .timing_begin i2s_bit exact=8
    shift_out 1, 1 side 0x0 [3] ; 4 cyc: SD=MSB, BCLK=0, WS=0
    nop            side 0x1 [3] ; 4 cyc: BCLK=1 (receiver samples SD) -> 8 cyc exact!
    .timing_end i2s_bit
    djnz r1, i2s_l_hi

    pull
    movl r1, 8
i2s_l_lo:
    shift_out 1, 1 side 0x0 [3]
    nop            side 0x1 [3]
    djnz r1, i2s_l_lo

    ; Assert WS=1 (Right) 1 BCLK before MSB
    pin_set 0 side 0x2 [3]     ; BCLK=0, WS=1 (Right)
    nop       side 0x3 [3]     ; BCLK=1, WS=1

    pull
    movl r1, 8
i2s_r_hi:
    shift_out 1, 1 side 0x2 [3]
    nop            side 0x3 [3]
    djnz r1, i2s_r_hi

    pull
    movl r1, 8
i2s_r_lo:
    shift_out 1, 1 side 0x2 [3]
    nop            side 0x3 [3]
    djnz r1, i2s_r_lo
    pin_set 0 side 0x2
    halt
