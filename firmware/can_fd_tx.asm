; CAN-FD Dual-Rate Frame TX — Slow Arbitration (40c) + Fast BRS Data Phase (10c)
; Pin 0: TXD (idle recessive 1). Demonstrates dynamic mid-frame baud switching!
.lane 3
.clock_hz 60000000

    pin_set 1 [7]
    movl r0, 0x99
    movh r0, 0x45
    crc_poly_lo r0
    crc_cfg 15, 0
    ; Arbitration byte at slow rate (40c/bit)
    pull
    movl r1, 8
    loop_set r1, cfd_ae
    .timing_begin can_fd_arb_bit exact=40
    shift_out_raw_crc 1 [19]
cfd_ae:
    nop [19]
    .timing_end can_fd_arb_bit
    ; BRS switch -> fast data phase (10c/bit = 4x speedup!)
cfd_dl:
    btx_ne cfd_dg
    pin_set 1 [15]
    halt
cfd_dg:
    pull
    movl r1, 8
    loop_set r1, cfd_de
    .timing_begin can_fd_data_bit exact=10
    shift_out_raw_crc 1 [4]
cfd_de:
    nop [4]
    .timing_end can_fd_data_bit
    jmp cfd_dl
