; Chronos Understudy — Silent Shadow Failover Engine (Open-Drain!)
; Pin 0: shared open-drain wire (observes primary; takes over seamlessly on evt 0x01!)
; TX FIFO preloaded with same [b0] [b1] so shadow knows what primary owed on death.
.lane 1
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1
    pull_rd r2                 ; backup byte 0
    pull_rd r3                 ; backup byte 1
    wait_evt 0x01
    mov osr, r2
    call us_tx_osr
    mov osr, r3
    call us_tx_osr
    mov r0, r2
    xor r0, r3
    mov osr, r0
    call us_tx_osr
    pin_set_bit 0, 1
    halt

us_tx_osr:
    .timing_begin understudy_shadow_bit exact=32
    pin_set_bit 0, 0 [15]
    nop              [15]
    .timing_end understudy_shadow_bit
    movl r1, 8
us_bloop:
    shift_peek r0, 1           ; 1c
    andi r0, 1                 ; 1c
    bnz us_b1                  ; 1c
    pin_set_bit 0, 0 [23]      ; 24c
    jmp us_bnext               ; 1c -> 25c
us_b1:
    pin_set_bit 0, 1 [24]      ; 25c
us_bnext:
    mov r0, osr                ; 1c
    add r0, r0                 ; 1c
    mov osr, r0                ; 1c
    djnz r1, us_bloop          ; 1c -> 32c/bit exact!
    pin_set_bit 0, 1 [31]
    ret
