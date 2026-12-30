; HDLC / PPP Frame RX — 0x7E Flag Sync + 5-Ones Unstuffing + RX FIFO
; Pin 2: RX (10 cyc/bit exact @ 60 MHz).
.lane 3
.clock_hz 60000000

    cfg_rlc 5, 1, 1
    pull_rd r3                 ; payload bytes to receive (0 -> 2)
    bnz hrx_ok
    movl r3, 2
hrx_ok:
    clr_isr
    wait_edge 2, 1             ; start of opening flag 0x7E (bit 0 = 0)
    sync_dl 0
    add_dl 5                   ; sample bit 0 midpoint!
    movl r1, 8
    loop_set r1, hrx_flag
    wait_at
    shift_in 1, 0, 2
hrx_flag:
    add_dl 10
    push                       ; push detected flag byte

hrx_data:
    clr_isr
    movl r1, 8
    loop_set r1, hrx_bit
    wait_at
    shift_in 1, 0, 2
hrx_bit:
    add_dl 10
    push
    djnz r3, hrx_data
    halt
