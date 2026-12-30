; SAE J2716 SENT Sensor Frame TX — Calibration(56t) + Status + 6 Nibbles + Inline CRC-4
; Pin 0: SENT single-wire output (tick = 10 cycles @ 60 MHz; 5t low sync + variable high)
; TX FIFO: [status_nibble] [n0..n5] (7 bytes, low 4 bits each)
.lane 2
.clock_hz 60000000

    pin_set 1 [7]
    ; SENT CRC-4: poly = x^4 + x^3 + 1 (0x09? reflected/MSB 0x1D -> 4b poly 0x0D? J2716 is poly=0x0D, seed=5)
    movl r0, 0x0D
    crc_poly_lo r0
    movl r0, 0x05
    crc_seed_lo r0
    crc_cfg 4, 0

    ; Calibration / Sync pulse: 56 ticks (5t low = 50c, 51t high = 510c -> 560c exact)
    pin_set 0 [29]
    nop       [19]             ; 50 cyc low
    movl r1, 17
sent_cal_hi:
    .timing_begin sent_cal_seg exact=30
    pin_set 1 [28]             ; 29 cyc
    djnz r1, sent_cal_hi       ; 1 cyc -> 30 cyc exact!
    .timing_end sent_cal_seg

    ; Status nibble (NOT included in CRC-4)
    pull_rd r3
    call sent_tx_nibble

    ; 6 data nibbles (included in CRC-4 MSB-first)
    movl r2, 6
sent_data_loop:
    pull_rd r3
    mov r0, r3
    andi r0, 0x0F
    add r0, r0
    add r0, r0
    add r0, r0
    add r0, r0                 ; align nibble into OSR[7:4]
    mov osr, r0
    movl r1, 4
sent_crc_bits:
    shift_peek r0, 1
    crc_step r0
    mov r0, osr
    add r0, r0
    mov osr, r0
    djnz r1, sent_crc_bits
    call sent_tx_nibble
    djnz r2, sent_data_loop

    ; CRC-4 nibble
    crc_rd_lo r3
    call sent_tx_nibble
    pin_set 1
    halt

; Emit 1 SENT nibble in r3[3:0]: 5t low (50c), then (12 + val)t high (scaled 10c/tick)
sent_tx_nibble:
    pin_set 0 [29]
    nop       [19]             ; 50 cyc low
    mov r0, r3
    andi r0, 0x0F
    addi r0, 12                ; total ticks = 12 + nibble
    mov r1, r0
sent_nib_hi:
    pin_set 1 [8]              ; 9 cyc + 1c djnz = 10 cyc/tick
    djnz r1, sent_nib_hi
    ret
