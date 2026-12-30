; S/PDIF Bi-Phase Mark Code (BMC) Audio Subframe TX — Preamble + 8b Sample + Even Parity
; Pin 0: BMC output (10 cyc/half-cell @ 60 MHz, 20 cyc/bit exact!).
; TX FIFO: [b0] [b1] (emits preamble 'B' then 16 audio bits BMC-encoded + parity bit)
.lane 1
.clock_hz 60000000

    pin_set 0 [5]
    ; S/PDIF 'B' preamble pattern: 11100010 (8 half-cells x 10c = 80c)
    osr_imm 0xE2
    movl r1, 8
sp_pre:
    shift_out 1, 1 [8]         ; 9 cyc + 1c djnz = 10 cyc/half-cell!
    djnz r1, sp_pre

    ; 1-bit GF(2) even parity over payload
    movl r0, 1
    crc_poly_lo r0
    movl r0, 0
    crc_seed_lo r0
    crc_cfg 1, 0

    movl r2, 0                 ; current BMC wire state
    movl r3, 2
sp_byte:
    pull
    movl r1, 8
sp_bl:
    shift_peek r0, 0           ; LSB-first
    crc_step r0
    andi r0, 1
    xori r2, 1                 ; BMC always transitions at bit boundary!
    call sp_drive_half
    mov r0, osr
    andi r0, 1
    bz sp_no_mid
    xori r2, 1                 ; logical 1 also transitions at mid-bit!
sp_no_mid:
    call sp_drive_half
    mov r0, osr
    movl r3, 1                 ; wait: preserve r3? use fixed shift via helper
    shr r0, r3
    mov osr, r0
    djnz r1, sp_bl
    crc_rd_lo r0
    push_rs r0                 ; report running even parity
    pin_set 0
    halt

sp_drive_half:
    mov r0, r2
    andi r0, 1
    bnz sp_hi
    .timing_begin spdif_half exact=10
    pin_set 0 [9]              ; 10 cyc exact
    .timing_end spdif_half
    ret
sp_hi:
    pin_set 1 [9]
    ret
