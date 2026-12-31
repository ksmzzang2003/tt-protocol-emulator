; FlexRay Automotive Dual-Channel Frame TX — TSS + BSS + 8-bit Payload
; Pin 0: BP, Pin 1: BM (complementary differential pair). 16c/bit @ 60 MHz.
.lane 2
.clock_hz 60000000

    pin_set 0x00 [7]
    ; Transmission Start Sequence (TSS): dominant low 40c
    pin_set 0x02 [19]
    nop          [19]
fr_n:
    btx_ne fr_g
    pin_set 0x00 [15]          ; idle
    halt
fr_g:
    pull
    ; Byte Start Sequence (BSS): 1 then 0
    pin_set 0x01 [7]
    pin_set 0x02 [7]
    movl r1, 8
fr_b:
    shift_peek r0, 0
    andi r0, 1
    bnz fr_hi
    .timing_begin flexray_bit exact=16
    pin_set 0x02 [15]
    .timing_end flexray_bit
    jmp fr_a
fr_hi:
    pin_set 0x01 [15]
fr_a:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, fr_b
    jmp fr_n
