; CC-Link Industrial Fieldbus TX — HDLC-style Flag + Inline CRC-16/CCITT
; Pin 0: TX (idle high). Emits 0x7E preamble + TX FIFO payload + 16-bit CRC.
.lane 4
.clock_hz 60000000

    pin_set 1 [7]
    movl r0, 0x21
    movh r0, 0x10
    crc_poly_lo r0
    movl r0, 0xFF
    movh r0, 0xFF
    crc_seed_lo r0
    crc_cfg 16, 0
    osr_imm 0x7E
    call cc_tx
cc_lp:
    btx_ne cc_go
    crc_rd_lo r3
    mov osr, r3
    call cc_tx
    pin_set 1
    halt
cc_go:
    pull
    movl r1, 8
    loop_set r1, cc_e
    .timing_begin cc_link_bit exact=12
    shift_out_raw_crc 0 [5]
cc_e:
    nop [5]
    .timing_end cc_link_bit
    jmp cc_lp
cc_tx:
    movl r1, 8
    loop_set r1, ct_e
    shift_out 1, 0 [5]
ct_e:
    nop [5]
    ret
