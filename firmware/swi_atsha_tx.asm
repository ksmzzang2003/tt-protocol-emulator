; Microchip ATSHA204A Single-Wire Crypto Auth TX — Open-Drain Pulse Encoding
; Pin 0: SWI (strictly open-drain). Zero = 2 short low pulses, One = 1 short low.
.lane 3
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1 [11]
sa_n:
    btx_ne sa_g
    pin_set_bit 0, 1
    halt
sa_g:
    pull
    movl r1, 8
sa_b:
    shift_peek r0, 0
    andi r0, 1
    bnz sa_1
    ; Zero: low 8c, high 8c, low 8c, high 24c
    .timing_begin atsha_pulse exact=8
    pin_set_bit 0, 0 [7]
    .timing_end atsha_pulse
    pin_set_bit 0, 1 [7]
    pin_set_bit 0, 0 [7]
    pin_set_bit 0, 1 [23]
    jmp sa_a
sa_1:
    ; One: low 8c, high 40c
    pin_set_bit 0, 0 [7]
    pin_set_bit 0, 1 [19]
    nop              [19]
sa_a:
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, sa_b
    jmp sa_n
