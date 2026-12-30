; CNC Step/Dir Deterministic Pulse Train Generator
; Pin 0: STEP, Pin 1: DIR. TX FIFO: [dir (0/1)] [step_count]
.lane 2
.clock_hz 60000000

    pull_rd r2                 ; dir bit
    andi r2, 1
    pull_rd r3                 ; step count
    bnz sd_ok
    movl r3, 8
sd_ok:
    mov r0, r2
    shl r0, r2                 ; keep clean dir setting via branch
    bnz sd_dir1
sd_loop0:
    .timing_begin step_pulse exact=20
    pin_set 0x01 [19]          ; STEP=1, DIR=0 (20 cyc exact)
    .timing_end step_pulse
    pin_set 0x00 [19]          ; STEP=0, DIR=0
    djnz r3, sd_loop0
    halt
sd_dir1:
sd_loop1:
    pin_set 0x03 [19]          ; STEP=1, DIR=1
    pin_set 0x02 [19]          ; STEP=0, DIR=1
    djnz r3, sd_loop1
    halt
