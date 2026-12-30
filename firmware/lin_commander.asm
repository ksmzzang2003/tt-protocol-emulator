; LIN 2.x Commander — 13-bit Break + Sync (0x55) + PID + Payload + Classic Checksum
; Pin 0: LIN bus (open-drain; scaled cleanly to 60 cyc/bit @ 60 MHz = 1 Mbaud equivalent)
; TX FIFO: [pid] [data0] ... (computes inverted sum-mod-255 checksum)
.lane 0
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1 [15]
    ; 13-bit Break (13 * 30 = 390 cyc) + 1-bit delimiter
    movl r1, 13
lin_brk:
    .timing_begin lin_break_bit exact=30
    pin_set_bit 0, 0 [28]      ; 29 cyc
    djnz r1, lin_brk           ; 1 cyc -> 30 cyc/bit exact!
    .timing_end lin_break_bit
    pin_set_bit 0, 1 [29]      ; break delimiter

    ; Sync byte 0x55
    movl r0, 0x55
    movl r3, 0                 ; checksum accumulator
    call lin_tx_byte
    ; PID byte
    pull_rd r0
    call lin_tx_byte
lin_data_loop:
    btx_ne lin_have_data
    jmp lin_send_chk
lin_have_data:
    pull_rd r0
    add r3, r0
    movl r2, 0xFF
    and r3, r2
    call lin_tx_byte
    jmp lin_data_loop
lin_send_chk:
    mov r0, r3
    xori r0, 0xFF
    call lin_tx_byte
    pin_set_bit 0, 1
    halt

lin_tx_byte:
    mov osr, r0
    .timing_begin lin_bit exact=60
    pin_set_bit 0, 0 [29]      ; 30 cyc start
    nop              [29]      ; 30 cyc -> 60 cyc exact
    .timing_end lin_bit
    movl r1, 8
lin_bl:
    shift_peek r0, 0
    andi r0, 1
    bnz lin_b1
    pin_set_bit 0, 0 [29]
    nop              [22]
    jmp lin_bnext
lin_b1:
    pin_set_bit 0, 1 [29]
    nop              [22]
lin_bnext:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, lin_bl
    pin_set_bit 0, 1 [29]
    nop              [29]
    ret
