; IEC 62386 DALI Forward Frame TX — Manchester Bi-Phase (Start + Addr + Data + Stop)
; Pin 0: DALI TX (idle high). Half-bit = 25 cyc @ 60 MHz (50 cyc/bit exact).
; TX FIFO: [addr] [cmd]
.lane 3
.clock_hz 60000000

    pin_set 1 [15]
    ; Start bit = logical 1 (LOW 25c -> HIGH 25c)
    .timing_begin dali_half exact=25
    pin_set 0 [24]             ; 25 cyc exact
    .timing_end dali_half
    pin_set 1 [24]

    movl r3, 2
dali_byte:
    pull
    movl r1, 8
dali_bl:
    shift_peek r0, 1
    andi r0, 1
    bnz dali_one
    ; Logical 0: HIGH then LOW
    pin_set 1 [24]
    pin_set 0 [24]
    jmp dali_adv
dali_one:
    ; Logical 1: LOW then HIGH
    pin_set 0 [24]
    pin_set 1 [24]
dali_adv:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, dali_bl
    djnz r3, dali_byte

    ; Stop condition: 2 full bits idle HIGH
    pin_set 1 [31]
    nop       [31]
    pin_set 1
    halt
