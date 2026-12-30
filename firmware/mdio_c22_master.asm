; IEEE 802.3 Clause 22 MDIO Master — Preamble + ST/OP/PHYAD/REGAD + TA + 16-bit Data
; Pin 0: MDIO, Pin 1 (side-set): MDC (20 cyc/bit exact @ 60 MHz = 3 MHz scaled).
; TX FIFO: [hi_hdr] [lo_hdr] [data_hi] [data_lo] (32-bit Clause 22 write frame)
.lane 3
.clock_hz 60000000

    pin_set 0x01 [7]
    ; 32-bit preamble of 1s (4 bytes)
    movl r3, 4
md_pre:
    osr_imm 0xFF
    call md_tx_byte
    djnz r3, md_pre

    ; Stream 4 frame bytes (ST+OP+PHY+REG, TA+DATA)
    movl r3, 4
md_body:
    pull
    call md_tx_byte
    djnz r3, md_body
    pin_set 0x01
    halt

md_tx_byte:
    movl r1, 8
    loop_set r1, md_bit_end
    .timing_begin mdio_bit exact=20
    shift_out 1, 1 side 0x0 [9] ; 10 cyc MDC=0
md_bit_end:
    nop            side 0x1 [9] ; 10 cyc MDC=1 -> 20 cyc/bit exact!
    .timing_end mdio_bit
    ret
