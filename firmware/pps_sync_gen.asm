; Precision 1-PPS Timing Reference Pulse Generator — N-Pulse Exact Train
; Pin 0: PPS output. TX FIFO optional pulse count (default 4).
.lane 2
.clock_hz 60000000

    pin_set 0 [7]
    pull_rd r3
    bnz pp_lp
    movl r3, 4
pp_lp:
    .timing_begin pps_pulse exact=20
    pin_set 1 [19]
    .timing_end pps_pulse
    pin_set 0 [29]
    nop       [9]
    djnz r3, pp_lp
    halt
