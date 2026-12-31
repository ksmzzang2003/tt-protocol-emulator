; HART FSK Bell-202 Modulator TX — Mark (1200 Hz) / Space (2200 Hz) Carrier
; Pin 0: FSK carrier output. Scaled @ 60 MHz: mark=16c half, space=9c half.
.lane 1
.clock_hz 60000000

    pin_set 0 [7]
hf_next:
    btx_ne hf_go
    pin_set 0
    halt
hf_go:
    pull
    movl r1, 8
hf_bit:
    shift_peek r0, 0
    andi r0, 1
    bnz hf_mark
    ; Space (bit 0): 2 faster cycles (9c half)
    movl r3, 2
hf_sp:
    pin_set 1 [8]
    pin_set 0 [8]
    djnz r3, hf_sp
    jmp hf_adv
hf_mark:
    ; Mark (bit 1): 1 slower cycle (16c half)
    .timing_begin hart_fsk_half exact=16
    pin_set 1 [15]
    .timing_end hart_fsk_half
    pin_set 0 [15]
hf_adv:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, hf_bit
    jmp hf_next
