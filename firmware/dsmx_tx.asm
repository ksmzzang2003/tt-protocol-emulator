; Spektrum DSMX Satellite RC Receiver TX — 8N1 (16c/bit exact @ 60 MHz)
; Pin 0: TX (idle high). Streams 16-bit channel words from TX FIFO.
.lane 3
.clock_hz 60000000

    pin_set 1 [7]
dx_n:
    btx_ne dx_g
    pin_set 1
    halt
dx_g:
    pull
    .timing_begin dsmx_bit exact=16
    pin_set 0 [15]
    .timing_end dsmx_bit
    movl r1, 8
    loop_set r1, dx_e
    shift_out 1, 0 [7]
dx_e:
    nop [7]
    pin_set 1 [15]
    jmp dx_n
