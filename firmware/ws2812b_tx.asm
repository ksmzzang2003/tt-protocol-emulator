; WS2812B 800 kHz RGB LED Driver — 60 MHz (75 cycles/bit exact!)
; Pin 0: DIN
; Timing specs (at 60 MHz, 16.67 ns/cycle):
;   Bit 0: T0H = 24 cyc (400 ns), T0L = 51 cyc (850 ns) -> 75 cyc total!
;   Bit 1: T1H = 48 cyc (800 ns), T1L = 27 cyc (450 ns) -> 75 cyc total!
; Streams 24-bit GRB bytes from TX FIFO MSB-first.
.lane 4
.clock_hz 60000000

    pin_set 0
next_byte:
    pull
    movl r1, 8
bit_loop:
    shift_peek r0, 1           ; r0 = MSB of OSR (0 or 1)
    movl r2, 1
    and r0, r2
    bnz send_one

    ; Bit 0: T0H = 24 cyc, T0L = 51 cyc
    .timing_begin ws2812b_t0h exact=24
    pin_set 1 [23]             ; 24 cyc high exact (400 ns)
    .timing_end ws2812b_t0h
    .timing_begin ws2812b_t0l exact=51
    pin_set 0 [29]             ; 30 cyc low
    nop       [20]             ; 21 cyc low -> 51 cyc low exact (850 ns)
    .timing_end ws2812b_t0l
    jmp bit_adv

send_one:
    ; Bit 1: T1H = 48 cyc, T1L = 27 cyc
    .timing_begin ws2812b_t1h exact=48
    pin_set 1 [29]             ; 30 cyc high
    nop       [17]             ; 18 cyc high -> 48 cyc high exact (800 ns)
    .timing_end ws2812b_t1h
    .timing_begin ws2812b_t1l exact=27
    pin_set 0 [26]             ; 27 cyc low exact (450 ns)
    .timing_end ws2812b_t1l

bit_adv:
    mov r0, osr
    add r0, r0                 ; shift OSR left by 1 without touching pin 0
    mov osr, r0
    djnz r1, bit_loop
    btx_ne next_byte
    pin_set 0
    halt
