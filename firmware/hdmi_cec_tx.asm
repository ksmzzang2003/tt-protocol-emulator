; HDMI-CEC Open-Drain Single-Wire Block TX — Start Bit + 8 Data + EOM + ACK
; Pin 0: CEC (strictly open-drain; scaled 100c/bit, 160c start @ 60 MHz).
; TX FIFO: [header_byte] [eom (0/1)]
.lane 1
.clock_hz 60000000

    cfg_od 0x01
    pin_set_bit 0, 1 [15]
    ; Start bit: low 120c, release 40c
    pin_set_bit 0, 0 [29]
    nop              [29]
    nop              [29]
    nop              [29]
    pin_set_bit 0, 1 [29]
    nop              [9]

    ; 8 data bits MSB-first (bit0: low 60c + high 40c; bit1: low 25c + high 75c)
    pull
    movl r1, 8
cec_bl:
    shift_peek r0, 1
    andi r0, 1
    bnz cec_one
    pin_set_bit 0, 0 [29]
    nop              [29]
    pin_set_bit 0, 1 [29]
    nop              [9]
    jmp cec_adv
cec_one:
    .timing_begin cec_t1_low exact=25
    pin_set_bit 0, 0 [24]
    .timing_end cec_t1_low
    pin_set_bit 0, 1 [29]
    nop              [29]
    nop              [14]
cec_adv:
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, cec_bl

    ; EOM bit from TX FIFO
    pull_rd r0
    andi r0, 1
    bnz cec_eom1
    pin_set_bit 0, 0 [29]
    nop              [29]
    pin_set_bit 0, 1 [29]
    nop              [9]
    jmp cec_ack
cec_eom1:
    pin_set_bit 0, 0 [24]
    pin_set_bit 0, 1 [29]
    nop              [29]
    nop              [14]
cec_ack:
    ; ACK slot: initiator drives 1 (recessive release)
    pin_set_bit 0, 0 [24]
    pin_set_bit 0, 1 [31]
    halt
