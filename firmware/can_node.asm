; CAN 2.0B Standard 11-bit Frame TX — 1 Mbps @ 60 MHz (60 cycles/bit exact!)
; Pin 0: CAN bus (strictly open-drain: 0 = dominant low, 1 = recessive hi-Z)
; Features: live non-destructive ID arbitration (trap 0xC1), dynamic 5-bit stuffing,
;           inline hardware CAN CRC-15 (poly=0x4599, seed=0), ACK slot check (trap 0xC2), EOF.
; Register packing:
;   r0 = scratch | r1 = bit counter | r2 = prev wire bit (0/1)
;   r3 = (run_cnt << 4) | 1  (keeps r3[3:0] == 1 for 1-bit right shift!)
; TX FIFO: [id_hi (bits 10..3)] [id_lo (bits 2..0 in [7:5])] [dlc (0..8)] [data0] ...
.lane 3
.clock_hz 60000000

    cfg_od 0x01                ; pin 0 strictly open-drain!
    pin_set_bit 0, 1           ; recessive idle
    movl r0, 0x99
    movh r0, 0x45
    crc_poly_lo r0
    movl r0, 0x00
    crc_seed_lo r0
    crc_cfg 15, 0

    sync_dl 60
    ; SOF (dominant 0, starts CRC15!)
    wait_at
    pin_set_bit 0, 0
    add_dl 60
    crc_step_i 0
    movl r2, 0                 ; prev bit = 0
    movl r3, 17                ; run_cnt = 1 (1*16 + 1 = 17), shift_amt = 1

    ; --- 11-bit ID with live arbitration check ---
    pull                       ; id_hi (bits 10..3)
    movl r1, 8
id_hi_loop:
    call can_tx_bit_arb
    djnz r1, id_hi_loop

    pull                       ; id_lo[7:5] = bits 2..0
    movl r1, 3
id_lo_loop:
    call can_tx_bit_arb
    djnz r1, id_lo_loop

    ; --- Control field: RTR=0, IDE=0, r0=0 ---
    osr_imm 0x00
    movl r1, 3
ctrl_loop:
    call can_tx_bit_crc
    djnz r1, ctrl_loop

    ; --- DLC (4 bits from TX FIFO byte, shifted into osr[7:4]) ---
    pull_rd r0
    movl r1, 4
    shl  r0, r1
    mov  osr, r0
    movl r1, 4
dlc_loop:
    call can_tx_bit_crc
    djnz r1, dlc_loop

    ; --- Data bytes (stream until TX FIFO empty) ---
    btx_ne can_data_loop
    jmp can_send_crc
can_data_loop:
    pull
    movl r1, 8
can_data_bits:
    call can_tx_bit_crc
    djnz r1, can_data_bits
    btx_ne can_data_loop

    ; --- 15-bit CAN CRC15 (MSB-first, WITH 5-bit stuffing, NO CRC step on CRC!) ---
can_send_crc:
    crc_rd_lo r0
    add r0, r0                 ; shift 15b CRC left 1 so bit 14 -> bit 15
    brev16 osr, r0             ; osr[0..14] = CRC[14..0]!
    movl r1, 15
can_crc_loop:
    call can_tx_crc_lsb
    djnz r1, can_crc_loop

    ; --- CRC delimiter (recessive 1, NO stuffing!) ---
    wait_at
    pin_set_bit 0, 1
    add_dl 60

    ; --- ACK slot (release bus recessive, sample at ~40 cyc; if 1 -> NO ACK trap 0xC2!) ---
    wait_at
    pin_set_bit 0, 1
    nop [31]
    nop [7]
    pin_get r0, 0
    add_dl 60
    andi r0, 1
    bnz can_no_ack

    ; --- ACK delimiter + 7-bit EOF (8 recessive bits: 7 deadline-locked + final 60c cert) ---
    movl r1, 7
can_eof_loop:
    wait_at
    pin_set_bit 0, 1 [29]      ; 30 cyc
    nop              [25]      ; 26 cyc + wait_at + add_dl + djnz = 60 cyc!
    add_dl 60
    djnz r1, can_eof_loop
    wait_at
    .timing_begin can_bit exact=60
    pin_set_bit 0, 1 [29]      ; 30 cyc
    nop              [29]      ; 30 cyc -> 60 cyc exact @ 60 MHz = 1 Mbps!
    .timing_end can_bit
    halt

can_no_ack:
    trap 0xC2

can_arb_lost:
    pin_set_bit 0, 1           ; immediately release bus recessive!
    trap 0xC1

; --- Emit stuff bit if run_cnt == 5 (r3 == 5*16 + 1 == 81) ---
can_maybe_stuff:
    cmpi r3, 81
    bnz can_no_stuff
    ; Toggle wire bit, emit stuffed bit (NO CRC step!), reset run_cnt = 1
    xori r2, 1
    movl r3, 17                ; run_cnt = 1 (the stuffed bit itself counts toward next run!)
    wait_at
    mov  r0, r2
    andi r0, 1
    bnz can_st_hi
    pin_set_bit 0, 0
    jmp can_st_done
can_st_hi:
    pin_set_bit 0, 1
can_st_done:
    add_dl 60
can_no_stuff:
    ret

; --- Helpers: send 1 bit from OSR[7] (MSB-first) with stuffing + CRC15 + optional arb ---
can_tx_bit_arb:
    call can_maybe_stuff
    shift_peek r0, 1
    crc_step r0
    ; Update run_cnt
    cmp r0, r2
    bnz can_arb_diff
    addi r3, 16
    jmp can_arb_emit
can_arb_diff:
    mov r2, r0
    movl r3, 17
can_arb_emit:
    wait_at
    mov r0, r2
    andi r0, 1
    bnz can_arb_hi
    pin_set_bit 0, 0
    jmp can_arb_done
can_arb_hi:
    pin_set_bit 0, 1
    nop [4]                    ; settle pad + 2-cyc matrix round-trip
    arb_check 0
    barb can_arb_lost
can_arb_done:
    add_dl 60
    mov r0, osr
    add r0, r0                 ; OSR <<= 1 without touching pin 0
    mov osr, r0
    ret

can_tx_bit_crc:
    call can_maybe_stuff
    shift_peek r0, 1
    crc_step r0
    cmp r0, r2
    bnz can_c_diff
    addi r3, 16
    jmp can_c_emit
can_c_diff:
    mov r2, r0
    movl r3, 17
can_c_emit:
    wait_at
    mov r0, r2
    andi r0, 1
    bnz can_c_hi
    pin_set_bit 0, 0
    jmp can_c_done
can_c_hi:
    pin_set_bit 0, 1
can_c_done:
    add_dl 60
    mov r0, osr
    add r0, r0
    mov osr, r0
    ret

can_tx_crc_lsb:
    call can_maybe_stuff
    shift_peek r0, 0
    cmp r0, r2
    bnz can_l_diff
    addi r3, 16
    jmp can_l_emit
can_l_diff:
    mov r2, r0
    movl r3, 17
can_l_emit:
    wait_at
    mov r0, r2
    andi r0, 1
    bnz can_l_hi
    pin_set_bit 0, 0
    jmp can_l_done
can_l_hi:
    pin_set_bit 0, 1
can_l_done:
    add_dl 60
    mov r0, osr
    shr r0, r3                 ; OSR >>= 1 (uses r3[3:0] == 1)
    mov osr, r0
    ret
