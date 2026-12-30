; 9-Bit Multiprocessor UART TX (9N1, RS-485 Address-Mark Wakeup)
; Pin 0: TX (idle high). TX FIFO: [addr_mark (0/1)] [byte]
; 60 cyc/bit exact @ 60 MHz (1 Mbaud 9N1).
.lane 0
.clock_hz 60000000

    pin_set 1 [15]
    pull_rd r3                 ; 9th bit (1=address, 0=data)
    pull                       ; 8-bit payload
    ; Start bit
    .timing_begin uart9_bit exact=60
    pin_set 0 [29]
    nop       [29]
    .timing_end uart9_bit
    ; 8 data bits LSB-first
    movl r1, 8
    loop_set r1, u9_end
    shift_out 1, 0 [28]
u9_end:
    nop            [30]
    ; 9th bit
    mov r0, r3
    andi r0, 1
    bnz u9_m1
    pin_set 0 [29]
    nop       [29]
    jmp u9_stop
u9_m1:
    pin_set 1 [29]
    nop       [29]
u9_stop:
    pin_set 1 [29]
    nop       [29]
    halt
