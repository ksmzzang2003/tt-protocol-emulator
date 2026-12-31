; ITU-T E1 HDB3 Bipolar Line-Code TX (Positive/Negative Rail Pair)
; Pin 0: +V rail, Pin 1: -V rail. Encodes AMI with B00V/000V zero-suppression.
.lane 2
.clock_hz 60000000

    pin_set 0x00 [7]
    movl r2, 0                 ; last mark polarity (0 -> +, 1 -> -)
    movl r3, 0                 ; consecutive zeros count
e1_next:
    btx_ne e1_go
    pin_set 0x00
    halt
e1_go:
    pull
    movl r1, 8
e1_bl:
    shift_peek r0, 1
    andi r0, 1
    bnz e1_one
    addi r3, 1
    mov r0, r3
    subi r0, 4
    bz e1_viol
    pin_set 0x00 [7]
    jmp e1_adv
e1_viol:
    movl r3, 0
    mov r0, r2
    andi r0, 1
    bnz e1_vn
    pin_set 0x01 [7]           ; repeat + polarity (violation)
    jmp e1_adv
e1_vn:
    pin_set 0x02 [7]
    jmp e1_adv
e1_one:
    movl r3, 0
    xori r2, 1
    mov r0, r2
    andi r0, 1
    bnz e1_pos
    .timing_begin e1_hdb3_pulse exact=8
    pin_set 0x02 [7]
    .timing_end e1_hdb3_pulse
    jmp e1_adv
e1_pos:
    pin_set 0x01 [7]
e1_adv:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, e1_bl
    jmp e1_next
