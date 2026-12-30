; DShot600 Drone ESC Frame TX — 16-bit (11b Throttle + 1b Telem + 4b XOR CRC) @ 600 kbps
; Pin 0: DShot output. At 60 MHz, 1 bit = 100 cyc exact (1.67 us):
;   Bit 0: T0H = 38 cyc (633 ns), T0L = 62 cyc (1033 ns)
;   Bit 1: T1H = 75 cyc (1250 ns), T1L = 25 cyc (417 ns)
; TX FIFO: [frame_hi] [frame_lo] (pre-packed 16b DShot frame incl. 4b CRC)
.lane 4
.clock_hz 60000000

    pin_set 0 [7]
    movl r3, 2
ds_byte:
    pull
    movl r1, 8
ds_bit:
    shift_peek r0, 1
    andi r0, 1
    bnz ds_one
    ; Bit 0: T0H = 38c, T0L = 62c
    .timing_begin dshot_t0h exact=38
    pin_set 1 [29]             ; 30 cyc
    nop       [7]              ; 8 cyc -> 38 cyc exact
    .timing_end dshot_t0h
    .timing_begin dshot_t0l exact=62
    pin_set 0 [29]             ; 30 cyc
    nop       [31]             ; 32 cyc -> 62 cyc exact
    .timing_end dshot_t0l
    jmp ds_adv
ds_one:
    ; Bit 1: T1H = 75c, T1L = 25c
    .timing_begin dshot_t1h exact=75
    pin_set 1 [29]             ; 30 cyc
    nop       [29]             ; 30 cyc
    nop       [14]             ; 15 cyc -> 75 cyc exact
    .timing_end dshot_t1h
    .timing_begin dshot_t1l exact=25
    pin_set 0 [24]             ; 25 cyc exact
    .timing_end dshot_t1l
ds_adv:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, ds_bit
    djnz r3, ds_byte
    pin_set 0
    halt
