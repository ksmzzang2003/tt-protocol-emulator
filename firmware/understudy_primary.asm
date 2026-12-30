; Chronos Understudy — Primary Transmitter (Open-Drain UART-style 8N1 + XOR checksum)
; Pin 0: shared open-drain wire (0 = pull low, 1 = release hi-Z)
; Designed to pair with understudy_shadow.asm: if primary is halted mid-frame, shadow
; takes over and seamlessly completes the message + valid XOR checksum!
; TX FIFO: [b0] [b1] (emits b0, b1, then b0^b1)
.lane 0
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1 [15]
    pull_rd r2                 ; byte 0
    pull_rd r3                 ; byte 1
    mov osr, r2
    call up_tx_osr
    mov osr, r3
    call up_tx_osr
    mov r0, r2
    xor r0, r3
    mov osr, r0
    call up_tx_osr
    pin_set_bit 0, 1
    halt

up_tx_osr:
    ; Start bit = dominant 0 (32 cyc exact)
    .timing_begin understudy_bit exact=32
    pin_set_bit 0, 0 [15]
    nop              [15]
    .timing_end understudy_bit
    movl r1, 8
up_bloop:
    shift_peek r0, 1           ; 1c MSB-first: 0-glitch open-drain drive!
    andi r0, 1                 ; 1c
    bnz up_b1                  ; 1c
    pin_set_bit 0, 0 [23]      ; 24c
    jmp up_bnext               ; 1c -> 25c
up_b1:
    pin_set_bit 0, 1 [24]      ; 25c
up_bnext:
    mov r0, osr                ; 1c
    add r0, r0                 ; 1c
    mov osr, r0                ; 1c
    djnz r1, up_bloop          ; 1c -> 32c/bit exact!
    pin_set_bit 0, 1 [31]
    ret
