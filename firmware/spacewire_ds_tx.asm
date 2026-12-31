; SpaceWire (ECSS-E-ST-50-12C) Data-Strobe (DS) Link TX
; Pin 0: DATA, Pin 1: STROBE (toggles iff DATA did NOT change!).
; r2[0]=prev_data, r2[1]=prev_strobe, r3=working OSR copy.
.lane 1
.clock_hz 60000000

    pin_set 0x00 [7]
    movl r2, 0
spw_n:
    btx_ne spw_g
    halt
spw_g:
    pull
    mov r3, osr
    movl r1, 8
spw_b:
    mov r0, r3
    andi r0, 1                 ; cur_data in r0[0]
    xor r0, r2                 ; r0[0] = cur_data ^ prev_data
    andi r0, 1
    bnz spw_dchg               ; if changed, keep strobe
    xori r2, 2                 ; unchanged -> toggle strobe bit (r2[1])
spw_dchg:
    ; Replace r2[0] with cur_data
    mov r0, r2
    andi r0, 2                 ; keep strobe bit
    mov r2, r0
    mov r0, r3
    andi r0, 1
    or r2, r0                  ; r2[1:0] = {strobe, cur_data}
    ; Drive exact {strobe, data} onto pins [1:0]
    mov r0, r2
    andi r0, 3
    bz spw_00
    subi r0, 1
    bz spw_01
    subi r0, 1
    bz spw_10
    pin_set 0x03 [5]
    jmp spw_adv
spw_00:
    .timing_begin spacewire_ds_bit exact=6
    pin_set 0x00 [5]
    .timing_end spacewire_ds_bit
    jmp spw_adv
spw_01:
    pin_set 0x01 [5]
    jmp spw_adv
spw_10:
    pin_set 0x02 [5]
spw_adv:
    movl r0, 1
    shr r3, r0
    djnz r1, spw_b
    jmp spw_n
