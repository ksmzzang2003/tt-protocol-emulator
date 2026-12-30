; IEEE 802.5 Differential Manchester (Token Ring) TX — Transition-Based Clock Encoding
; Pin 0: Differential output (10 cyc/half-bit @ 60 MHz, 20 cyc/bit exact!).
; Rules: Always transitions at bit boundary; logical 0 transitions mid-bit, 1 stays steady.
.lane 1
.clock_hz 60000000

    pin_set 0 [7]
    movl r2, 0
dm_next:
    btx_ne dm_have
    pin_set 0
    halt
dm_have:
    pull
    movl r1, 8
dm_bl:
    xori r2, 1                 ; always transition at bit start
    call dm_half
    shift_peek r0, 1           ; MSB-first
    andi r0, 1
    bnz dm_no_mid
    xori r2, 1                 ; 0 = mid-bit transition
dm_no_mid:
    call dm_half
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, dm_bl
    jmp dm_next

dm_half:
    mov r0, r2
    andi r0, 1
    bnz dm_hi
    .timing_begin diff_manch_half exact=10
    pin_set 0 [9]
    .timing_end diff_manch_half
    ret
dm_hi:
    pin_set 1 [9]
    ret
