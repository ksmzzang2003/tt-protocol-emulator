; HDLC / PPP Frame TX — 0x7E Flag + 5-Ones Bit-Stuffing + Inline CRC-16/CCITT (poly=0x1021)
; Pin 0: TX (idle 1). 10 cyc/bit exact @ 60 MHz (= 6 Mbps scaled cleanly).
.lane 2
.clock_hz 60000000

    pin_set 1 [7]
    movl r0, 0x21
    movh r0, 0x10
    crc_poly_lo r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_cfg 16, 0
    cfg_rlc 5, 1, 1            ; stuff 0 after 5 consecutive 1s!

    ; Opening flag 0x7E (no stuffing)
    osr_imm 0x7E
    movl r1, 8
    loop_set r1, hf_open
    .timing_begin hdlc_bit exact=10
    shift_out 1, 0 [8]         ; 9 cyc + 1c? wait: loop_set is 0-bubble -> 9c+nop=10c
hf_open:
    nop
    .timing_end hdlc_bit

    ; Payload bytes with inline CRC-16 + 5-ones bit-stuffing
hdlc_data:
    btx_ne hdlc_have
    jmp hdlc_fcs
hdlc_have:
    pull
    movl r1, 8
hdlc_bl:
    rlc_clr
    shift_peek r0, 0
    crc_step r0
    shift_out 1, 0 [6]
    djnz r1, hdlc_bl
    jmp hdlc_data

hdlc_fcs:
    crc_rd_lo r0
    mov osr, r0
    movl r1, 8
    loop_set r1, hdlc_fcs1
    shift_out 1, 0 [8]
hdlc_fcs1:
    nop
    osr_imm 0x7E
    movl r1, 8
    loop_set r1, hdlc_close
    shift_out 1, 0 [8]
hdlc_close:
    nop
    pin_set 1
    halt
