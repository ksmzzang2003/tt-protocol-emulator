; DS1/T1 Alternate Mark Inversion (AMI) Bipolar TX
; Pin 0: +V rail, Pin 1: -V rail. Alternating +1/-1 on every mark bit, 0 on space.
.lane 3
.clock_hz 60000000

    pin_set 0x00 [7]
    movl r2, 0
t1_n:
    btx_ne t1_g
    pin_set 0x00
    halt
t1_g:
    pull
    movl r1, 8
t1_b:
    shift_peek r0, 1
    andi r0, 1
    bnz t1_m
    pin_set 0x00 [9]
    jmp t1_a
t1_m:
    xori r2, 1
    mov r0, r2
    andi r0, 1
    bnz t1_p
    .timing_begin t1_ami_pulse exact=10
    pin_set 0x02 [4]
    pin_set 0x00 [4]
    .timing_end t1_ami_pulse
    jmp t1_a
t1_p:
    pin_set 0x01 [4]
    pin_set 0x00 [4]
t1_a:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, t1_b
    jmp t1_n
