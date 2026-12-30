; Qi Wireless Power ASK/BMC Packet TX — 11-Bit Preamble + Payload + XOR Checksum
; Pin 0: Coil modulation (BMC: 15 cyc/half-cell @ 60 MHz, 30 cyc/bit exact!).
; TX FIFO: [header] [data]
.lane 2
.clock_hz 60000000

    pin_set 0 [7]
    movl r2, 0                 ; BMC phase state
    ; 11-bit preamble of 1s (alternating every half-cell)
    movl r1, 11
qi_pre:
    xori r2, 1
    call qi_half
    xori r2, 1
    call qi_half
    djnz r1, qi_pre

    pull_rd r3                 ; header
    mov r0, r3
    call qi_tx_byte
    pull_rd r0                 ; data
    xor r3, r0                 ; XOR checksum
    call qi_tx_byte
    mov r0, r3
    call qi_tx_byte
    pin_set 0
    halt

qi_tx_byte:
    mov osr, r0
    movl r1, 8
qi_bl:
    xori r2, 1                 ; always toggle at bit boundary
    call qi_half
    shift_peek r0, 1           ; MSB-first (avoids extra shift-amount reg!)
    andi r0, 1
    bz qi_no_mid
    xori r2, 1                 ; toggle mid-bit for 1
qi_no_mid:
    call qi_half
    mov r0, osr
    add r0, r0                 ; OSR <<= 1 cleanly without touching r2/r3
    mov osr, r0
    djnz r1, qi_bl
    ret

qi_half:
    mov r0, r2
    andi r0, 1
    bnz qi_hi
    .timing_begin qi_bmc_half exact=15
    pin_set 0 [14]
    .timing_end qi_bmc_half
    ret
qi_hi:
    pin_set 1 [14]
    ret
