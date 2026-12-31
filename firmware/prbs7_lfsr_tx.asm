; PRBS-7 BERT Pseudorandom Pattern Generator TX — Inline HW LFSR (x^7+x^6+1)
; Pin 0: NRZ PRBS-7 stream. TX FIFO optional bit count (default 32).
.lane 3
.clock_hz 60000000

    pin_set 0 [7]
    movl r0, 0x41              ; poly x^7+x^6+1 (bits 6 & 0)
    crc_poly_lo r0
    movl r0, 0x7F              ; non-zero seed
    crc_seed_lo r0
    crc_cfg 7, 0
    pull_rd r3
    bnz pr_lp
    movl r3, 32
pr_lp:
    crc_rd_lo r0
    andi r0, 1
    crc_step r0
    bnz pr_1
    .timing_begin prbs7_bit exact=6
    pin_set 0 [5]
    .timing_end prbs7_bit
    jmp pr_a
pr_1:
    pin_set 1 [5]
pr_a:
    djnz r3, pr_lp
    crc_rd_lo r0
    push_rs r0
    halt
