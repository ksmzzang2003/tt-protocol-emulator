; Dallas/Maxim 1-Wire Master — Strictly Open-Drain!
; Pin 0: DQ (strictly open-drain: 0 = pull low, 1 = release hi-Z)
; Features: Reset pulse + Presence Detect (trap 0x11 if no device), Write 0x33 Read ROM,
;           Read 4 ROM bytes + inline Maxim CRC-8 (poly=0x31, seed=0), push bytes + CRC status.
; Note: Scaled cleanly for fast cycle-accurate verification (1 slot = 60 cyc @ 60 MHz = 1 us unit).
.lane 0
.clock_hz 60000000

    cfg_od 0x01                ; pin 0 (DQ) strictly open-drain!
    pin_set_bit 0, 1           ; idle released

    ; Initialize Maxim 1-Wire CRC-8 (reflected 0x8C -> rev8 = 0x31, seed = 0x00)
    movl r0, 0x31
    crc_poly_lo r0
    movl r0, 0x00
    crc_seed_lo r0
    crc_cfg 8, 0

    ; --- Reset pulse (pull low 180 cyc) + release + sample Presence ---
    pin_set_bit 0, 0 [29]
    nop [29]
    nop [29]
    nop [29]
    nop [29]
    nop [29]
    pin_set_bit 0, 1 [19]      ; release DQ, wait 20 cyc for presence pulse
    pin_get r0, 0              ; slave pulls DQ LOW (0) if present!
    nop [29]
    movl r1, 1
    and r0, r1
    bnz ow_no_presence

    ; --- Write command byte 0x33 (Read ROM) LSB-first (60 cyc/slot) ---
    osr_imm 0x33
    movl r1, 8
ow_wr_loop:
    shift_peek r0, 0
    movl r2, 1
    and r0, r2
    bnz ow_wr_one
    ; Write 0 slot: low 50 cyc, release 10 cyc
    pin_set_bit 0, 0 [29]
    nop              [19]
    pin_set_bit 0, 1 [9]
    jmp ow_wr_next
ow_wr_one:
    ; Write 1 slot: low 6 cyc, release 54 cyc
    pin_set_bit 0, 0 [5]
    pin_set_bit 0, 1 [29]
    nop              [23]
ow_wr_next:
    ; Advance OSR LSB-first via ALU
    mov r0, osr
    movl r2, 1
    shr r0, r2
    mov osr, r0
    djnz r1, ow_wr_loop

    ; --- Read 4 ROM bytes + 1 CRC-8 byte LSB-first (inline Maxim CRC-8!) ---
    movl r3, 5
ow_rd_byte:
    clr_isr
    movl r1, 8
ow_rd_bit:
    .timing_begin onewire_slot exact=60
    pin_set_bit 0, 0 [3]       ; 4 cyc: master initiates read slot
    pin_set_bit 0, 1 [11]      ; 12 cyc: release DQ, settle
    shift_in_crc 0, 0 [14]     ; 15 cyc: sample DQ + step inline Maxim CRC-8!
    nop [28]                   ; 29 cyc -> 60 cyc/slot exact!
    .timing_end onewire_slot
    djnz r1, ow_rd_bit
    push
    djnz r3, ow_rd_byte

    ; Check CRC-8 residue (0x00 if valid!)
    crc_rd_lo r0
    andi r0, 0xFF
    bnz ow_crc_bad
    movl r0, 0x01
    push_rs r0
    halt

ow_crc_bad:
    movl r0, 0x00
    push_rs r0
    halt

ow_no_presence:
    trap 0x11
