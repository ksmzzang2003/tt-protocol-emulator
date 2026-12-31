; ISO 9141-2 K-Line OBD-II Diagnostic Open-Drain TX — 8N1 (30c/bit exact)
; Pin 0: K-Line (strictly open-drain via cfg_od 0x01 + shift_peek).
.lane 2
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1 [15]
kl_n:
    btx_ne kl_g
    pin_set_bit 0, 1
    halt
kl_g:
    pull
    mov r3, osr
    ; Start bit low (30c exact)
    .timing_begin iso9141_bit exact=30
    pin_set_bit 0, 0 [29]
    .timing_end iso9141_bit
    movl r1, 8
kl_b:
    mov r0, r3
    andi r0, 1
    bnz kl_1
    pin_set_bit 0, 0 [29]
    jmp kl_a
kl_1:
    pin_set_bit 0, 1 [29]
kl_a:
    movl r2, 1
    shr r3, r2
    djnz r1, kl_b
    pin_set_bit 0, 1 [29]
    jmp kl_n
